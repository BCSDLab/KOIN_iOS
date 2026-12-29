//
//  ChatMessagesRequestDto.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

struct ChatMessagesRequestDto: Encodable {
    let afterMessageId: String?
    let beforeMessageId: String?
    let limit: Int

    enum CodingKeys: String, CodingKey {
        case afterMessageId = "after_message_id"
        case beforeMessageId = "before_message_id"
        case limit
    }
}
