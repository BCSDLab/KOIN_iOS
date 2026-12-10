//
//  FetchChatMessagesUseCase.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

protocol FetchChatMessagesUseCase {
    func execute(roomId: String, cursor: ChatMessageCursor, limit: Int) async throws -> [ChatMessage]
}

final class DefaultFetchChatMessagesUseCase: FetchChatMessagesUseCase {
    private let repository: ChatRepository

    init(repository: ChatRepository) {
        self.repository = repository
    }

    func execute(roomId: String, cursor: ChatMessageCursor, limit: Int) async throws -> [ChatMessage] {
        try await repository.fetchChatMessages(roomId: roomId, cursor: cursor, limit: limit)
    }
}
