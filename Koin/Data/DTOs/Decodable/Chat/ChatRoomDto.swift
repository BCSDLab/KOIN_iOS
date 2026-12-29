//
//  ChatRoomDto.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

struct ChatRoomDto: Decodable {
    let roomId: String?
    let domainType: String?
    let contextId: Int?
    let chatRoomId: Int?
    let roomType: String?
    let canSend: Bool?
    let supportsReadReceipts: Bool?
    let roomName: String?
    let imageUrl: String?
    let memberCount: Int?
    let maxMemberCount: Int?
    let counterpartId: Int?
    let counterpartNickname: String?
    let counterpartProfileImage: String?
    let unreadMessageCount: Int?
    let lastMessageId: String?
    let lastMessageIsImage: Bool?
    let lastMessageContent: String?
    let lastMessageAt: String?

    enum CodingKeys: String, CodingKey {
        case roomId = "room_id"
        case domainType = "domain_type"
        case contextId = "context_id"
        case chatRoomId = "chat_room_id"
        case roomType = "room_type"
        case canSend = "can_send"
        case supportsReadReceipts = "supports_read_receipts"
        case roomName = "room_name"
        case imageUrl = "image_url"
        case memberCount = "member_count"
        case maxMemberCount = "max_member_count"
        case counterpartId = "counterpart_id"
        case counterpartNickname = "counterpart_nickname"
        case counterpartProfileImage = "counterpart_profile_image"
        case unreadMessageCount = "unread_message_count"
        case lastMessageId = "last_message_id"
        case lastMessageIsImage = "last_message_is_image"
        case lastMessageContent = "last_message_content"
        case lastMessageAt = "last_message_at"
    }

    func toDomain() -> ChatRoom? {
        guard let roomId,
              let domainType = domainType.flatMap(ChatDomainType.init(rawValue:)),
              let roomType = roomType.flatMap(ChatRoomType.init(rawValue:)) else {
            return nil
        }
        return ChatRoom(
            roomId: roomId,
            domainType: domainType,
            contextId: contextId,
            chatRoomId: chatRoomId,
            roomType: roomType,
            canSend: canSend ?? false,
            supportsReadReceipts: supportsReadReceipts ?? false,
            roomName: roomName ?? "",
            imageUrl: imageUrl,
            memberCount: memberCount,
            maxMemberCount: maxMemberCount,
            counterpartId: counterpartId,
            counterpartNickname: counterpartNickname,
            counterpartProfileImage: counterpartProfileImage,
            unreadMessageCount: unreadMessageCount ?? 0,
            lastMessageId: lastMessageId.flatMap { Int($0) },
            lastMessageIsImage: lastMessageIsImage ?? false,
            lastMessageContent: lastMessageContent,
            lastMessageAt: lastMessageAt.flatMap { ChatMessageDto.parseTimestamp($0) }
        )
    }
}
