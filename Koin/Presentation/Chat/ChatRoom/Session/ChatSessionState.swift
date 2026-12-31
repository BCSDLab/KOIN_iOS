//
//  ChatSessionState.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

enum ChatSessionState {
    case opening
    case ready
    case roomLoadFailed
    case messagesLoadFailed
    case unavailable
    case connectionFailed
}
