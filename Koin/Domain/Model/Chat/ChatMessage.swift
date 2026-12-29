//
//  ChatMessage.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

struct ChatMessage: Equatable {
    let id: Int
    let userId: Int?
    let nickname: String?
    let content: String
    let date: Date
    let isImage: Bool
    let unreadCount: Int
    let isLeftUser: Bool
}
