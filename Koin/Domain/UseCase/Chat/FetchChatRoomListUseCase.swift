//
//  FetchChatRoomListUseCase.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

protocol FetchChatRoomListUseCase {
    func execute(domainType: ChatDomainType?) async throws -> [ChatRoom]
}

final class DefaultFetchChatRoomListUseCase: FetchChatRoomListUseCase {
    private let repository: ChatRepository

    init(repository: ChatRepository) {
        self.repository = repository
    }

    func execute(domainType: ChatDomainType?) async throws -> [ChatRoom] {
        try await repository.fetchChatRoomList(domainType: domainType)
    }
}
