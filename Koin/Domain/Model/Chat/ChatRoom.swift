//
//  ChatRoom.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

enum ChatDomainType: String {
    case lostItem = "LOST_ITEM"
    case callVan = "CALLVAN"
    case teamRecruitment = "TEAM_RECRUITMENT"
}

enum ChatRoomType: String {
    case direct = "DIRECT"
    case group = "GROUP"
}

struct ChatRoom: Equatable {
    let roomId: String
    let domainType: ChatDomainType
    let contextId: Int?
    let chatRoomId: Int?
    let roomType: ChatRoomType
    let canSend: Bool
    let supportsReadReceipts: Bool
    let roomName: String
    let imageUrl: String?
    let memberCount: Int?
    let maxMemberCount: Int?
    let counterpartId: Int?
    let counterpartNickname: String?
    let counterpartProfileImage: String?
    let unreadMessageCount: Int
    let lastMessageId: Int?
    let lastMessageIsImage: Bool
    let lastMessageContent: String?
    let lastMessageAt: Date?
}
