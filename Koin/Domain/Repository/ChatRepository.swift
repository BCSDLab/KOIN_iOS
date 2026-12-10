//
//  ChatRepository.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

protocol ChatRepository {
    func fetchChatRoomList(domainType: ChatDomainType?) async throws -> [ChatRoom]
    func fetchChatRoom(roomId: String) async throws -> ChatRoom
    func fetchChatMessages(roomId: String, cursor: ChatMessageCursor, limit: Int) async throws -> [ChatMessage]
    func postChatMessage(roomId: String, content: String, isImage: Bool) async throws -> ChatMessage
    func readChatMessage(roomId: String, messageId: Int) async throws -> Void
}
