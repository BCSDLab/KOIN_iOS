//
//  ChatMessageStore.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

struct ChatMessageStore {

    // MARK: - Properties

    private(set) var messages: [ChatMessage] = []
    private var messagesById: [Int: ChatMessage] = [:]
    private(set) var fetchedLatestId: Int?

    var oldestId: Int? { messages.first?.id }

    // MARK: - Updates

    mutating func insert(_ message: ChatMessage) -> Bool {
        guard messagesById[message.id] == nil else {
            return false
        }
        messagesById[message.id] = message
        let index = messages.firstIndex { message.id < $0.id } ?? messages.endIndex
        messages.insert(message, at: index)
        return true
    }

    mutating func upsert(_ page: [ChatMessage]) {
        for message in page {
            messagesById[message.id] = message
        }
        if let lastId = page.last?.id,
           fetchedLatestId.map({ $0 < lastId }) ?? true {
            fetchedLatestId = lastId
        }
        sortMessages()
    }
}

extension ChatMessageStore {

    // MARK: - Sorting

    private mutating func sortMessages() {
        messages = messagesById.values.sorted { $0.id < $1.id }
    }
}
