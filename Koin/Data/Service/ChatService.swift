//
//  ChatService.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

protocol ChatService {
    func fetchChatRoomList(domainType: ChatDomainType?) async throws -> [ChatRoomDto]
    func fetchChatRoom(roomId: String) async throws -> ChatRoomDto
    func fetchChatMessages(roomId: String, request: ChatMessagesRequestDto) async throws -> [ChatMessageDto]
    func postChatMessage(roomId: String, request: ChatMessagePostRequestDto) async throws -> ChatMessageDto
    func readChatMessage(roomId: String, request: ChatReadRequestDto) async throws -> Void
}

final class DefaultChatService: ChatService {
    private let networkService = NetworkService.shared

    func fetchChatRoomList(domainType: ChatDomainType?) async throws -> [ChatRoomDto] {
        try await networkService.requestWithResponse(api: ChatAPI.fetchChatRoomList(domainType))
    }

    func fetchChatRoom(roomId: String) async throws -> ChatRoomDto {
        try await networkService.requestWithResponse(api: ChatAPI.fetchChatRoom(roomId: roomId))
    }

    func fetchChatMessages(roomId: String, request: ChatMessagesRequestDto) async throws -> [ChatMessageDto] {
        try await networkService.requestWithResponse(api: ChatAPI.fetchChatMessages(roomId: roomId, request))
    }

    func postChatMessage(roomId: String, request: ChatMessagePostRequestDto) async throws -> ChatMessageDto {
        try await networkService.requestWithResponse(api: ChatAPI.postChatMessage(roomId: roomId, request))
    }

    func readChatMessage(roomId: String, request: ChatReadRequestDto) async throws -> Void {
        try await networkService.request(api: ChatAPI.readChatMessage(roomId: roomId, request))
    }
}
