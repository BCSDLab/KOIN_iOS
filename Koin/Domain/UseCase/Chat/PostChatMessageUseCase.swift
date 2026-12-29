//
//  PostChatMessageUseCase.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

protocol PostChatMessageUseCase {
    func execute(roomId: String, content: String, isImage: Bool) async throws -> ChatMessage
}

final class DefaultPostChatMessageUseCase: PostChatMessageUseCase {
    private let repository: ChatRepository

    init(repository: ChatRepository) {
        self.repository = repository
    }

    func execute(roomId: String, content: String, isImage: Bool) async throws -> ChatMessage {
        try await repository.postChatMessage(roomId: roomId, content: content, isImage: isImage)
    }
}
