//
//  ChatAPI.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation
import Alamofire

enum ChatAPI {
    case fetchChatRoomList(ChatDomainType?)
    case fetchChatRoom(roomId: String)
    case fetchChatMessages(roomId: String, ChatMessagesRequestDto)
    case postChatMessage(roomId: String, ChatMessagePostRequestDto)
    case readChatMessage(roomId: String, ChatReadRequestDto)
}

extension ChatAPI: Router, URLRequestConvertible {
    var baseURL: String { Bundle.main.baseUrl }

    var path: String {
        switch self {
        case .fetchChatRoomList: return "/chatrooms"
        case .fetchChatRoom(let roomId): return "/chatrooms/\(roomId)"
        case .fetchChatMessages(let roomId, _), .postChatMessage(let roomId, _):
            return "/chatrooms/\(roomId)/messages"
        case .readChatMessage(let roomId, _): return "/chatrooms/\(roomId)/read"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .fetchChatRoomList, .fetchChatRoom, .fetchChatMessages: return .get
        case .postChatMessage, .readChatMessage: return .post
        }
    }

    var headers: [String: String] {
        switch self {
        case .fetchChatRoomList, .fetchChatRoom, .fetchChatMessages: return [:]
        case .postChatMessage, .readChatMessage: return ["Content-Type": "application/json"]
        }
    }

    var parameters: Any? {
        switch self {
        case .fetchChatRoomList(let domainType):
            guard let domainType else {
                return nil
            }
            return ["domain_type": domainType.rawValue]
        case .fetchChatRoom: return nil
        case .fetchChatMessages(_, let request): return try? request.toDictionary()
        case .postChatMessage(_, let request): return try? request.toDictionary()
        case .readChatMessage(_, let request): return try? request.toDictionary()
        }
    }

    var encoding: ParameterEncoding? {
        switch self {
        case .fetchChatRoomList, .fetchChatMessages: return URLEncoding(arrayEncoding: .noBrackets)
        case .fetchChatRoom: return nil
        case .postChatMessage, .readChatMessage: return JSONEncoding.default
        }
    }
}
