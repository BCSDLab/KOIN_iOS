//
//  ChatSession.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Combine
import Foundation

@MainActor
final class ChatSession {

    // MARK: - Configuration

    private static let pageSize = 200

    // MARK: - Publishers

    let messagesPublisher = CurrentValueSubject<[ChatMessage], Never>([])
    let roomPublisher = CurrentValueSubject<ChatRoom?, Never>(nil)
    let statePublisher = CurrentValueSubject<ChatSessionState, Never>(.opening)
    let hasMoreOlderPublisher = CurrentValueSubject<Bool, Never>(true)

    // MARK: - Properties

    private(set) var myUserId: Int?

    private let source: ChatRoomSource
    private let fetchChatRoomListUseCase: FetchChatRoomListUseCase
    private let fetchChatRoomUseCase: FetchChatRoomUseCase
    private let fetchChatMessagesUseCase: FetchChatMessagesUseCase
    private let postChatMessageUseCase: PostChatMessageUseCase
    private let readChatMessageUseCase: ReadChatMessageUseCase
    private let fetchUserDataUseCase: FetchUserDataUseCase
    private let fetchRecruitDirectChatDataUseCase: FetchRecruitDirectChatDataUseCase
    private let webSocketManager = WebSocketManager.shared

    private var store = ChatMessageStore()
    private var subscriptions = Set<AnyCancellable>()

    // MARK: - State

    private var activeRoomId: String?
    private var isStarted = false
    private var hasBeenReady = false
    private var needsResync = false
    private var needsRoomRefresh = false
    private var isLoadingOlder = false
    private var readMessageId: Int?
    private var didRetryAfterRejected = false

    // MARK: - Tasks

    private var startTask: Task<Void, Never>?
    private var resyncTask: Task<Void, Never>?
    private var roomRefreshTask: Task<Void, Never>?
    private var readTask: Task<Void, Never>?
    private var rejectedTask: Task<Void, Never>?

    // MARK: - Initializer

    init(
        source: ChatRoomSource,
        fetchChatRoomListUseCase: FetchChatRoomListUseCase,
        fetchChatRoomUseCase: FetchChatRoomUseCase,
        fetchChatMessagesUseCase: FetchChatMessagesUseCase,
        postChatMessageUseCase: PostChatMessageUseCase,
        readChatMessageUseCase: ReadChatMessageUseCase,
        fetchUserDataUseCase: FetchUserDataUseCase,
        fetchRecruitDirectChatDataUseCase: FetchRecruitDirectChatDataUseCase
    ) {
        self.source = source
        self.fetchChatRoomListUseCase = fetchChatRoomListUseCase
        self.fetchChatRoomUseCase = fetchChatRoomUseCase
        self.fetchChatMessagesUseCase = fetchChatMessagesUseCase
        self.postChatMessageUseCase = postChatMessageUseCase
        self.readChatMessageUseCase = readChatMessageUseCase
        self.fetchUserDataUseCase = fetchUserDataUseCase
        self.fetchRecruitDirectChatDataUseCase = fetchRecruitDirectChatDataUseCase
    }

    // MARK: - Lifecycle

    func start() {
        guard !isStarted else {
            return
        }
        isStarted = true
        startTask = Task { [weak self] in
            guard let self,
                  !Task.isCancelled else {
                return
            }
            var failedState = ChatSessionState.roomLoadFailed
            do {
                // 방·내 id 확인
                let room: ChatRoom
                if hasBeenReady,
                   let cachedRoom = roomPublisher.value {
                    room = cachedRoom
                } else {
                    room = try await resolveRoom()
                    guard !Task.isCancelled else {
                        return
                    }
                }
                if myUserId == nil {
                    let id = try await resolveMyUserId()
                    guard !Task.isCancelled else {
                        return
                    }
                    myUserId = id
                }
                // 메시지 동기화
                failedState = .messagesLoadFailed
                if hasBeenReady {
                    try? await synchronizeMessages(roomId: room.roomId)
                } else {
                    try await synchronizeMessages(roomId: room.roomId)
                }
                guard !Task.isCancelled else {
                    return
                }
                // 소켓 연결·준비 완료
                roomPublisher.send(room)
                activeRoomId = room.roomId
                sendRead()
                connectWebSocket(roomId: room.roomId)
                hasBeenReady = true
                startTask = nil
                statePublisher.send(.ready)
            } catch {
                guard !Task.isCancelled else {
                    return
                }
                stop()
                let errorResponse = error as? ErrorResponse
                let isUnavailable = errorResponse?.code == "FORBIDDEN_BLOCKED_USER"
                    || errorResponse?.statusCode == 409
                statePublisher.send(isUnavailable ? .unavailable : failedState)
            }
        }
        // 화면 상태 표시
        if !hasBeenReady {
            statePublisher.send(.opening)
        } else if statePublisher.value == .connectionFailed {
            statePublisher.send(.ready)
        }
    }

    func stop() {
        guard isStarted else {
            return
        }
        isStarted = false
        // 소켓 해제
        subscriptions.removeAll()
        webSocketManager.disconnect()
        // 모든 Task 종료
        [startTask,
         resyncTask,
         roomRefreshTask,
         readTask,
         rejectedTask].forEach {
            $0?.cancel()
        }
        startTask = nil
        resyncTask = nil
        roomRefreshTask = nil
        readTask = nil
        rejectedTask = nil
        // 상태 초기화
        needsResync = false
        needsRoomRefresh = false
        didRetryAfterRejected = false
        activeRoomId = nil
    }

    // MARK: - Messages

    func loadOlder() async throws {
        guard !isLoadingOlder,
              hasMoreOlderPublisher.value,
              let roomId = roomPublisher.value?.roomId,
              let before = store.oldestId else {
            return
        }
        isLoadingOlder = true
        defer { isLoadingOlder = false }
        // 이전 페이지 조회
        let page: [ChatMessage]
        do {
            page = try await fetchChatMessagesUseCase.execute(
                roomId: roomId,
                cursor: .before(before),
                limit: Self.pageSize
            )
        } catch {
            try Task.checkCancellation()
            throw error
        }
        try Task.checkCancellation()
        // 저장소 반영
        guard store.oldestId == before else {
            return
        }
        store.upsert(page)
        if page.count < Self.pageSize {
            hasMoreOlderPublisher.send(false)
        } else if let oldestId = store.oldestId,
                  oldestId >= before {
            hasMoreOlderPublisher.send(false)
        }
        publishMessages()
    }

    func send(content: String, isImage: Bool) async throws {
        guard let roomId = roomPublisher.value?.roomId else {
            throw ErrorResponse.unexpectedInternalError
        }
        let message: ChatMessage
        do {
            message = try await postChatMessageUseCase.execute(
                roomId: roomId,
                content: content,
                isImage: isImage
            )
        } catch {
            try Task.checkCancellation()
            throw error
        }
        try Task.checkCancellation()
        if store.insert(message) { publishMessages() }
    }
}

extension ChatSession {

    // MARK: - Room

    private func resolveRoom() async throws -> ChatRoom {
        let domain: ChatDomainType
        let contextId: Int
        let chatRoomId: Int?
        let roomType: ChatRoomType
        // 검색 조건 결정
        switch source {
        case .room(let roomId):
            return try await fetchChatRoomUseCase.execute(roomId: roomId)
        case .lostItem(let articleId, let id):
            (domain, contextId, chatRoomId, roomType) = (.lostItem, articleId, id, .direct)
        case .callVan(let postId):
            (domain, contextId, chatRoomId, roomType) = (.callVan, postId, nil, .group)
        case .recruitTeam(let recruitmentId, let id):
            (domain, contextId, chatRoomId, roomType) = (.teamRecruitment, recruitmentId, id, .group)
        case .recruitDirect(let recruitmentId, let applicationId):
            let chatData = try await fetchRecruitDirectChatDataUseCase.execute(
                recruitmentId: recruitmentId,
                applicationId: applicationId
            )
            try Task.checkCancellation()
            (domain, contextId, chatRoomId, roomType) = (.teamRecruitment, recruitmentId, chatData.chatRoomId, .direct)
        }
        // 목록에서 방 찾기
        let rooms = try await fetchChatRoomListUseCase.execute(domainType: domain)
        try Task.checkCancellation()
        let matches = rooms.filter {
            $0.contextId == contextId
                && $0.roomType == roomType
                && (chatRoomId == nil || $0.chatRoomId == chatRoomId)
        }
        guard matches.count == 1,
              let match = matches.first else {
            throw ErrorResponse.unexpectedInternalError
        }
        // 방 상세 조회
        return try await fetchChatRoomUseCase.execute(roomId: match.roomId)
    }

    private func resolveMyUserId() async throws -> Int {
        var users = fetchUserDataUseCase.execute().values.makeAsyncIterator()
        let user = try await users.next()
        try Task.checkCancellation()
        guard let id = user?.id,
              id > 0 else {
            throw ErrorResponse.unexpectedInternalError
        }
        return id
    }

    // MARK: - WebSocket

    private func connectWebSocket(roomId: String) {
        webSocketManager.statePublisher
            .dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in self?.handleConnectionState(state) }
            .store(in: &subscriptions)
        webSocketManager.messagePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] body in self?.handleMessage(body) }
            .store(in: &subscriptions)
        webSocketManager.connect(roomId: roomId)
    }

    private func handleConnectionState(_ state: WebSocketManager.State) {
        guard isStarted else {
            return
        }
        switch state {
        case .connected:
            didRetryAfterRejected = false
            requestResync()
            requestRoomRefresh()
        case .rejected:
            handleRejection()
        default:
            break
        }
    }

    private func handleRejection() {
        guard rejectedTask == nil,
              let roomId = activeRoomId else {
            return
        }
        // 연속 거절이면 종료
        guard !didRetryAfterRejected else {
            stop()
            statePublisher.send(.connectionFailed)
            return
        }
        // 방 상세 재조회 후 재연결
        didRetryAfterRejected = true
        rejectedTask = Task { [weak self] in
            guard let self,
                  !Task.isCancelled else {
                return
            }
            do {
                let room = try await fetchChatRoomUseCase.execute(roomId: roomId)
                guard !Task.isCancelled else {
                    return
                }
                roomPublisher.send(room)
                rejectedTask = nil
                webSocketManager.connect(roomId: roomId)
            } catch {
                guard !Task.isCancelled else {
                    return
                }
                stop()
                statePublisher.send(.connectionFailed)
            }
        }
    }

    private func handleMessage(_ body: Data) {
        guard isStarted,
              let activeRoomId,
              let event = try? JSONDecoder().decode(ChatEventDto.self, from: body),
              event.roomId == activeRoomId else {
            return
        }
        switch event.type {
        case "MESSAGE_CREATED":
            guard let dto = event.message,
                  let message = try? dto.toDomain(),
                  store.insert(message) else {
                return
            }
            publishMessages()
        case "ROOM_CHANGED":
            requestResync()
            requestRoomRefresh()
        default:
            break
        }
    }

    // MARK: - Synchronization

    private func requestResync() {
        guard isStarted,
              let roomId = activeRoomId else {
            return
        }
        // 진행 중이면 대기 표시
        if resyncTask != nil {
            needsResync = true
            return
        }
        // 동기화 실행
        resyncTask = Task { [weak self] in
            guard let self,
                  !Task.isCancelled else {
                return
            }
            do {
                try await synchronizeMessages(roomId: roomId)
                guard !Task.isCancelled else {
                    return
                }
            } catch {
                guard !Task.isCancelled else {
                    return
                }
            }
            // 대기분 재실행
            resyncTask = nil
            if needsResync {
                needsResync = false
                requestResync()
            }
        }
    }

    private func synchronizeMessages(roomId: String) async throws {
        // 최신 페이지 조회
        let page = try await fetchChatMessagesUseCase.execute(
            roomId: roomId,
            cursor: .latest,
            limit: Self.pageSize
        )
        try Task.checkCancellation()
        // 빈틈 채우기
        if var cursor = store.fetchedLatestId,
           let firstId = page.first?.id {
            while cursor < firstId {
                let gap = try await fetchChatMessagesUseCase.execute(
                    roomId: roomId,
                    cursor: .after(cursor),
                    limit: Self.pageSize
                )
                try Task.checkCancellation()
                store.upsert(gap)
                guard gap.count == Self.pageSize,
                      let lastId = gap.last?.id else {
                    break
                }
                cursor = lastId
            }
        }
        // 저장소 반영
        store.upsert(page)
        if page.count < Self.pageSize {
            hasMoreOlderPublisher.send(false)
        }
        publishMessages()
    }

    private func requestRoomRefresh() {
        guard isStarted,
              let roomId = activeRoomId else {
            return
        }
        // 진행 중이면 대기 표시
        if roomRefreshTask != nil {
            needsRoomRefresh = true
            return
        }
        // 방 상세 조회
        roomRefreshTask = Task { [weak self] in
            guard let self,
                  !Task.isCancelled else {
                return
            }
            do {
                let room = try await fetchChatRoomUseCase.execute(roomId: roomId)
                guard !Task.isCancelled else {
                    return
                }
                roomPublisher.send(room)
            } catch {
                guard !Task.isCancelled else {
                    return
                }
            }
            // 대기분 재실행
            roomRefreshTask = nil
            if needsRoomRefresh {
                needsRoomRefresh = false
                requestRoomRefresh()
            }
        }
    }

    private func publishMessages() {
        messagesPublisher.send(store.messages)
        sendRead()
    }

    // MARK: - Read

    private func sendRead() {
        guard readTask == nil,
              let roomId = activeRoomId,
              roomPublisher.value?.supportsReadReceipts == true,
              let messageId = store.messages.last?.id,
              readMessageId.map({ $0 < messageId }) ?? true else {
            return
        }
        readTask = Task { [weak self] in
            guard let self,
                  !Task.isCancelled else {
                return
            }
            do {
                try await readChatMessageUseCase.execute(
                    roomId: roomId,
                    messageId: messageId
                )
                guard !Task.isCancelled else {
                    return
                }
                readMessageId = messageId
                readTask = nil
                sendRead()
            } catch {
                guard !Task.isCancelled else {
                    return
                }
                readTask = nil
            }
        }
    }
}
