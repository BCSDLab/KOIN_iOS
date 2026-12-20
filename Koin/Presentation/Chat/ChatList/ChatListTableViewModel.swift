//
//  ChatListTableViewModel.swift
//  koin
//
//  Created by 김나훈 on 2/18/25.
//

import Combine
import Foundation

final class ChatListTableViewModel: ViewModelProtocol {
    
    // MARK: - Input
    
    enum Input {
        case fetchChatRooms
        case logEvent(EventLabelType, Any)
    }
    
    // MARK: - Output
    
    enum Output {
        case showChatRoom
    }
    
    // MARK: - Properties
    private let outputSubject = PassthroughSubject<Output, Never>()
    private var subscriptions: Set<AnyCancellable> = []
    private var fetchTask: Task<Void, Never>?
    private(set) var chatList: [ChatRoom] = [] {
        didSet {
            outputSubject.send(.showChatRoom)
        }
    }
    private let fetchChatRoomListUseCase: FetchChatRoomListUseCase
    private let logAnalyticsEventUseCase: LogAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
    
    // MARK: - Initialization
    
    init(fetchChatRoomListUseCase: FetchChatRoomListUseCase) {
        self.fetchChatRoomListUseCase = fetchChatRoomListUseCase
    }

    deinit {
        fetchTask?.cancel()
    }
    
    func transform(with input: AnyPublisher<Input, Never>) -> AnyPublisher<Output, Never> {
        input.sink { [weak self] input in
            switch input {
            case .fetchChatRooms:
                self?.fetchChatRooms()
            case let .logEvent(label, value):
                self?.makeLogAnalyticsEvent(label: label, value: value)
            }
        }.store(in: &subscriptions)
        return outputSubject.eraseToAnyPublisher()
    }
    
}

extension ChatListTableViewModel {

    private func fetchChatRooms() {
        guard fetchTask == nil else {
            return
        }
        let useCase = fetchChatRoomListUseCase
        fetchTask = Task { @MainActor [weak self] in
            defer { self?.fetchTask = nil }
            do {
                let rooms = try await useCase.execute(domainType: nil)
                guard !Task.isCancelled else {
                    return
                }
                self?.chatList = rooms
            } catch {
                self?.outputSubject.send(.showChatRoom)
            }
        }
    }

    private func makeLogAnalyticsEvent(label: EventLabelType, value: Any) {
        logAnalyticsEventUseCase.execute(label: label, value: value)
    }
}
