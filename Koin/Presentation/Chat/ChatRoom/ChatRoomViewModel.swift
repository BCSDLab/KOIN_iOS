//
//  ChatRoomViewModel.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Combine
import ExyteChat
import Foundation
import Kingfisher
import Observation
import UIKit

@Observable @MainActor
final class ChatRoomViewModel: SwiftUIViewModelProtocol {
    enum Input {
        case start
        case stop
        case sendText(String)
        case sendImage(Data)
        case blockUser
        case loadOlder
        case didShowToast
    }

    // MARK: - State

    private(set) var displayedMessages: [ExyteChat.Message] = []
    private(set) var room: ChatRoom?
    private(set) var hasMoreOlder = true
    private(set) var isLoading = false
    private(set) var isLoadFailed = false
    private(set) var toastMessage: String?
    private(set) var closeMessage: String?
    var canSend: Bool {
        room?.canSend != false
    }
    var roomId: String? { room?.roomId }

    // MARK: - Properties

    private let session: ChatSession
    private let uploadFileUseCase: UploadFileUseCase
    private let lostItemBlockUserUseCase: LostItemBlockUserUseCase
    private let logAnalyticsEventUseCase: LogAnalyticsEventUseCase
    private var messages: [ChatMessage] = []
    private var pendingImages: [ChatPendingImage] = []
    private var profileIndexByUserId: [Int: Int] = [:]
    private var unchangedOlderLoadCount = 0
    private var isRetrying = false
    private var subscriptions = Set<AnyCancellable>()

    // MARK: - Initializer

    init(
        session: ChatSession,
        uploadFileUseCase: UploadFileUseCase,
        lostItemBlockUserUseCase: LostItemBlockUserUseCase,
        logAnalyticsEventUseCase: LogAnalyticsEventUseCase
    ) {
        self.session = session
        self.uploadFileUseCase = uploadFileUseCase
        self.lostItemBlockUserUseCase = lostItemBlockUserUseCase
        self.logAnalyticsEventUseCase = logAnalyticsEventUseCase
        bindSession()
    }

    // MARK: - Public

    func execute(_ input: Input) {
        switch input {
        case .start: session.start()
        case .stop: session.stop()
        case .sendText(let text): sendText(text)
        case .sendImage(let data): sendImage(data)
        case .blockUser: blockUser()
        case .loadOlder: loadOlder()
        case .didShowToast: toastMessage = nil
        }
    }

    func retry() async {
        isRetrying = true
        session.start()
        _ = await session.statePublisher.values.first { $0 != .opening }
        isRetrying = false
    }
}

extension ChatRoomViewModel {

    // MARK: - Older Messages

    private func loadOlder() {
        Task { [weak self] in
            guard let self else {
                return
            }
            let previousMessages = messages
            try? await session.loadOlder()
            guard messages == previousMessages else {
                return
            }
            // 목록이 그대로면 exyte가 로딩 표시를 끄지 않아, 첫 메시지 redraw 값을 바꿔 강제로 갱신
            unchangedOlderLoadCount += 1
            updateDisplayedMessages()
        }
    }
}

extension ChatRoomViewModel {

    // MARK: - Session

    private func bindSession() {
        session.messagesPublisher
            .sink { [weak self] messages in
                guard let self,
                      self.messages != messages else {
                    return
                }
                self.messages = messages
                updateDisplayedMessages()
            }
            .store(in: &subscriptions)
        session.roomPublisher
            .sink { [weak self] room in
                guard let self,
                      self.room != room else {
                    return
                }
                self.room = room
                updateDisplayedMessages()
            }
            .store(in: &subscriptions)
        session.statePublisher
            .sink { [weak self] state in
                guard let self else {
                    return
                }
                switch state {
                case .opening:
                    isLoading = !isRetrying
                case .ready:
                    isLoading = false
                    isLoadFailed = false
                case .roomLoadFailed:
                    isLoading = false
                    isLoadFailed = true
                    toastMessage = "채팅방을 불러오지 못했습니다."
                case .messagesLoadFailed:
                    isLoading = false
                    isLoadFailed = true
                    toastMessage = "메시지를 불러오지 못했습니다."
                case .unavailable:
                    isLoading = false
                    closeMessage = "채팅방을 이용할 수 없습니다."
                case .connectionFailed:
                    toastMessage = "서버 연결에 실패했습니다."
                }
            }
            .store(in: &subscriptions)
        session.hasMoreOlderPublisher
            .sink { [weak self] in
                self?.hasMoreOlder = $0
            }
            .store(in: &subscriptions)
    }
}

extension ChatRoomViewModel {

    // MARK: - Send

    private func sendText(_ text: String) {
        let content = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty,
              canSend else {
            return
        }
        if room?.domainType == .callVan {
            logAnalyticsEventUseCase.execute(
                label: EventParameter.EventLabel.CallVan.callvanChatCallvanChatMessageSendClick,
                value: "메시지 전송"
            )
        }
        Task { [weak self] in
            guard let self else {
                return
            }
            do {
                try await session.send(content: content, isImage: false)
            } catch is CancellationError {
            } catch {
                toastMessage = "메시지 전송에 실패했습니다."
            }
        }
    }

    private func sendImage(_ data: Data) {
        guard let room,
              room.canSend,
              let image = UIImage(data: data) else {
            return
        }
        // 업로드 도메인
        let domain: UploadDomain
        switch room.domainType {
        case .lostItem: domain = .lostItem
        case .callVan: domain = .callVanChat
        case .teamRecruitment: domain = .recruit
        }
        // 전송 중 표시
        let pending = ChatPendingImage(id: "pending-\(UUID())", image: image, date: Date())
        pendingImages.append(pending)
        updateDisplayedMessages()

        Task { [weak self] in
            guard let self else {
                return
            }
            defer {
                pendingImages.removeAll { $0.id == pending.id }
                updateDisplayedMessages()
            }
            // 이미지 업로드
            let url: String
            do {
                let response = try await uploadFileUseCase.execute(files: [data], domain: domain).firstValue()
                guard let firstURL = response.fileUrls.first,
                      !firstURL.isEmpty else {
                    throw ErrorResponse.unexpectedInternalError
                }
                url = firstURL
                ImageCache.default.memoryStorage.store(value: image, forKey: url)
            } catch is CancellationError {
                return
            } catch {
                toastMessage = "이미지 업로드에 실패했습니다."
                return
            }
            // 메시지 전송
            do {
                try await session.send(content: url, isImage: true)
            } catch is CancellationError {
            } catch {
                toastMessage = "메시지 전송에 실패했습니다."
            }
        }
    }
}

extension ChatRoomViewModel {

    // MARK: - Block

    private func blockUser() {
        guard let room,
              room.domainType == .lostItem,
              let articleId = room.contextId,
              let chatRoomId = room.chatRoomId else {
            return
        }
        Task { [weak self] in
            guard let self else {
                return
            }
            do {
                try await lostItemBlockUserUseCase.execute(
                    articleId: articleId,
                    chatRoomId: chatRoomId
                ).firstValue()
                closeMessage = "사용자가 차단되었습니다."
            } catch {
                toastMessage = "사용자 차단에 실패했습니다."
            }
        }
    }
}

extension ChatRoomViewModel {

    // MARK: - Display

    private func updateDisplayedMessages() {
        guard let room else {
            return
        }
        displayedMessages = messages.toExyteMessages(
            room: room,
            myUserId: session.myUserId,
            unchangedOlderLoadCount: unchangedOlderLoadCount,
            profileIndexByUserId: &profileIndexByUserId
        ) + pendingImages.map {
            $0.toExyteMessage(myUserId: session.myUserId)
        }
    }
}
