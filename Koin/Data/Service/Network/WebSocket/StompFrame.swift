//
//  StompFrame.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Foundation

struct StompFrame {

    // MARK: - Properties

    let command: Command
    let body: Data
}

extension StompFrame {

    // MARK: - Command

    enum Command: String {
        case connect = "CONNECT"
        case connected = "CONNECTED"
        case subscribe = "SUBSCRIBE"
        case disconnect = "DISCONNECT"
        case message = "MESSAGE"
        case error = "ERROR"
    }

    private enum ParseError: Error {
        case invalidFrame
    }

    // MARK: - Outbound frames

    static func connect(accessToken: String, heartbeatMilliseconds: Int) -> String {
        encode(.connect, headers: [
            ("accept-version", "1.2"),
            ("heart-beat", "\(heartbeatMilliseconds),\(heartbeatMilliseconds)"),
            ("Authorization", "Bearer \(accessToken)")
        ])
    }

    static func subscribe(destination: String) -> String {
        encode(.subscribe, headers: [
            ("id", "0"),
            ("destination", destination)
        ])
    }

    static func disconnect() -> String {
        encode(.disconnect, headers: [])
    }

    static func heartbeat() -> String {
        "\n"
    }

    // MARK: - Inbound frames

    static func parse(_ text: String) throws -> StompFrame? {
        // 명령 파싱
        let frame = text.drop { $0.isNewline }
        guard !frame.isEmpty else {
            return nil
        }

        guard let commandEnd = frame.firstIndex(where: \.isNewline),
              let headersEnd = frame.range(of: "\n\n") else {
            throw ParseError.invalidFrame
        }
        guard let command = Command(rawValue: String(frame[..<commandEnd])) else {
            return nil
        }

        // 본문 추출
        let body = frame[headersEnd.upperBound...].prefix { $0 != "\0" }
        return StompFrame(command: command, body: Data(body.utf8))
    }

    // MARK: - Encoding

    private static func encode(_ command: Command, headers: [(String, String)]) -> String {
        let lines = headers.map { "\($0):\($1)" }
        return ([command.rawValue] + lines).joined(separator: "\n") + "\n\n\u{0}"
    }
}
