//
//  ChatMessageDto.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

struct ChatMessageDto: Decodable {
    let messageId: String?
    let userId: Int?
    let userNickname: String?
    let content: String?
    let timestamp: String?
    let isImage: Bool?
    let unreadCount: Int?
    let isLeftUser: Bool?

    enum CodingKeys: String, CodingKey {
        case messageId = "message_id"
        case userId = "user_id"
        case userNickname = "user_nickname"
        case content
        case timestamp
        case isImage = "is_image"
        case unreadCount = "unread_count"
        case isLeftUser = "is_left_user"
    }

    private static let timestampFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "Asia/Seoul")
        formatter.calendar = Calendar(identifier: .gregorian)
        return formatter
    }()

    static func parseTimestamp(_ timestamp: String) -> Date? {
        let seconds = timestamp.prefix(while: { $0 != "." })
        return timestampFormatter.date(from: String(seconds))
    }

    func toDomain() throws -> ChatMessage? {
        // 시간 파싱
        let date: Date?
        if let timestamp {
            guard let parsedDate = Self.parseTimestamp(timestamp) else {
                throw ErrorResponse.unexpectedInternalError
            }
            date = parsedDate
        } else {
            date = nil
        }
        // 도메인 변환
        guard let messageId,
              let id = Int(messageId),
              let content,
              let date else {
            return nil
        }
        return ChatMessage(
            id: id,
            userId: userId,
            nickname: userNickname,
            content: content,
            date: date,
            isImage: isImage ?? false,
            unreadCount: unreadCount ?? 0,
            isLeftUser: isLeftUser ?? false
        )
    }
}
