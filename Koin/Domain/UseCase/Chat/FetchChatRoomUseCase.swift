//
//  FetchChatRoomUseCase.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

protocol FetchChatRoomUseCase {
    func execute(roomId: String) async throws -> ChatRoom
}

final class DefaultFetchChatRoomUseCase: FetchChatRoomUseCase {
    private let repository: ChatRepository

    init(repository: ChatRepository) {
        self.repository = repository
    }

    func execute(roomId: String) async throws -> ChatRoom {
        try await repository.fetchChatRoom(roomId: roomId)
    }
}
