//
//  ChatMessage+Exyte.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import ExyteChat
import Foundation
import UIKit

struct ChatPendingImage {
    let id: String
    let image: UIImage
    let date: Date
}

enum ChatMessageCustomKey: String {
    case time
    case unreadCount
    case isLeftUser
    case profileImage
    case pendingImage
}

extension Array where Element == ChatMessage {
    func toExyteMessages(
        room: ChatRoom?,
        myUserId: Int?,
        olderLoadCount: Int,
        profileIndexByUserId: inout [Int: Int]
    ) -> [ExyteChat.Message] {
        let formatter = chatTimeFormatter()
        return enumerated().map { index, message in
            let isMine = message.userId.map { $0 == myUserId } ?? false

            let profileImage = profileImage(
                for: message,
                room: room,
                profileIndexByUserId: &profileIndexByUserId
            )

            // 읽음 수
            let unreadCount = room?.supportsReadReceipts == true ? Swift.max(message.unreadCount, 0) : 0

            // customData
            var customData: [String: any Sendable] = [
                ChatMessageCustomKey.time.rawValue: formatter.string(from: message.date),
                ChatMessageCustomKey.isLeftUser.rawValue: message.isLeftUser,
                ChatMessageCustomKey.profileImage.rawValue: profileImage.rawValue
            ]
            if unreadCount > 0 {
                customData[ChatMessageCustomKey.unreadCount.rawValue] = String(unreadCount)
            }
            // exyte 메시지 생성
            let user = User(
                id: message.userId.map(String.init) ?? "nickname-\(message.nickname ?? "")",
                name: message.nickname ?? "",
                avatarURL: nil,
                isCurrentUser: isMine
            )
            let attachments: [Attachment]
            if message.isImage,
               let url = URL(string: message.content),
               url.scheme != nil {
                attachments = [Attachment(
                    id: String(message.id),
                    thumbnail: url,
                    full: url,
                    type: .image
                )]
            } else {
                attachments = []
            }
            var result = ExyteChat.Message(
                id: String(message.id),
                user: user,
                createdAt: message.date,
                text: message.isImage ? "" : message.content,
                attachments: attachments,
                customData: customData
            )
            result.triggerRedraw = redrawKey(
                unreadCount: unreadCount,
                olderLoadCount: index == 0 ? olderLoadCount : 0,
                isLeftUser: message.isLeftUser
            )
            return result
        }
    }
}

extension ChatPendingImage {
    func toExyteMessage(myUserId: Int?) -> ExyteChat.Message {
        let user = User(
            id: myUserId.map(String.init) ?? id,
            name: "",
            avatarURL: nil,
            isCurrentUser: true
        )
        return ExyteChat.Message(
            id: id,
            user: user,
            status: .sending,
            createdAt: date,
            customData: [
                ChatMessageCustomKey.time.rawValue: chatTimeFormatter().string(from: date),
                ChatMessageCustomKey.pendingImage.rawValue: image
            ]
        )
    }
}

private func profileImage(
    for message: ChatMessage,
    room: ChatRoom?,
    profileIndexByUserId: inout [Int: Int]
) -> ImageAsset {
    let profiles: [ImageAsset] = [.callVanProfile0,
                                  .callVanProfile1,
                                  .callVanProfile2,
                                  .callVanProfile3,
                                  .callVanProfile4,
                                  .callVanProfile5,
                                  .callVanProfile6,
                                  .callVanProfile7]
    guard let room,
          room.domainType != .lostItem,
          let userId = message.userId else {
        return profiles[0]
    }
    let profileIndex = profileIndexByUserId[userId] ?? Swift.min(profileIndexByUserId.count, profiles.count - 1)
    profileIndexByUserId[userId] = profileIndex
    return profiles[profileIndex]
}

private func chatTimeFormatter() -> DateFormatter {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "ko_KR")
    formatter.timeZone = .current
    formatter.dateFormat = "HH:mm"
    return formatter
}

private func redrawKey(unreadCount: Int, olderLoadCount: Int, isLeftUser: Bool) -> UUID? {
    let count = Swift.min(Swift.max(unreadCount, 0), 0xFFFFFFFF)
    return UUID(uuidString: String(
        format: "%08X-%04X-0000-0000-%012X",
        count, olderLoadCount & 0xFFFF, isLeftUser ? 1 : 0
    ))
}
