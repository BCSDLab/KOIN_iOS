//
//  ChatReadRequestDto.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

struct ChatReadRequestDto: Encodable {
    let messageId: String

    enum CodingKeys: String, CodingKey {
        case messageId = "message_id"
    }
}
