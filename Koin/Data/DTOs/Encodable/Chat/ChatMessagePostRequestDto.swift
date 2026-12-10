//
//  ChatMessagePostRequestDto.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

struct ChatMessagePostRequestDto: Encodable {
    let content: String
    let isImage: Bool

    enum CodingKeys: String, CodingKey {
        case content
        case isImage = "is_image"
    }
}
