//
//  ChatMessageCursor.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

enum ChatMessageCursor {
    case latest
    case after(Int)
    case before(Int)
}
