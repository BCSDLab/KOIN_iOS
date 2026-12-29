//
//  DefaultChatRepository.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

final class DefaultChatRepository: ChatRepository {
    private let service: ChatService

    init(service: ChatService) {
        self.service = service
    }

    func fetchChatRoomList(domainType: ChatDomainType?) async throws -> [ChatRoom] {
        return try await service.fetchChatRoomList(domainType: domainType).compactMap {
            $0.toDomain()
        }
    }

    func fetchChatRoom(roomId: String) async throws -> ChatRoom {
        guard let room = try await service.fetchChatRoom(roomId: roomId).toDomain() else {
            throw ErrorResponse.unexpectedInternalError
        }
        return room
    }

    func fetchChatMessages(
        roomId: String,
        cursor: ChatMessageCursor,
        limit: Int
    ) async throws -> [ChatMessage] {
        let afterMessageId: String?
        let beforeMessageId: String?
        switch cursor {
        case .latest:
            (afterMessageId, beforeMessageId) = (nil, nil)
        case .after(let id):
            (afterMessageId, beforeMessageId) = (String(id), nil)
        case .before(let id):
            (afterMessageId, beforeMessageId) = (nil, String(id))
        }
        let request = ChatMessagesRequestDto(
            afterMessageId: afterMessageId,
            beforeMessageId: beforeMessageId,
            limit: limit
        )
        return try await service.fetchChatMessages(
            roomId: roomId,
            request: request
        ).compactMap {
            try $0.toDomain()
        }
    }

    func postChatMessage(
        roomId: String,
        content: String,
        isImage: Bool
    ) async throws -> ChatMessage {
        let request = ChatMessagePostRequestDto(
            content: content,
            isImage: isImage
        )
        guard let message = try await service.postChatMessage(
            roomId: roomId,
            request: request
        ).toDomain() else {
            throw ErrorResponse.unexpectedInternalError
        }
        return message
    }

    func readChatMessage(roomId: String, messageId: Int) async throws -> Void {
        let request = ChatReadRequestDto(messageId: String(messageId))
        try await service.readChatMessage(roomId: roomId, request: request)
    }
}
