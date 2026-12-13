//
//  ChatEventDto.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

struct ChatEventDto: Decodable {
    let type: String?
    let roomId: String?
    let message: ChatMessageDto?

    enum CodingKeys: String, CodingKey {
        case type
        case roomId = "room_id"
        case message
    }
}
