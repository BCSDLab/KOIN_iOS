//
//  ReadChatMessageUseCase.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

protocol ReadChatMessageUseCase {
    func execute(roomId: String, messageId: Int) async throws -> Void
}

final class DefaultReadChatMessageUseCase: ReadChatMessageUseCase {
    private let repository: ChatRepository

    init(repository: ChatRepository) {
        self.repository = repository
    }

    func execute(roomId: String, messageId: Int) async throws -> Void {
        try await repository.readChatMessage(roomId: roomId, messageId: messageId)
    }
}
