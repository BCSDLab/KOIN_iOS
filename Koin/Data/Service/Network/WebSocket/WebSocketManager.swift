//
//  WebSocketManager.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Combine
import Foundation

final class WebSocketManager: NSObject {
    static let shared = WebSocketManager()

    enum State: Equatable {
        case idle
        case connecting
        case connected
        case reconnecting(attempt: Int)
        case rejected
    }

    // MARK: - Configuration

    private static let heartbeatInterval = 10
    private static let connectTimeout = 10
    private static let receiveTimeout = 25
    private static let maximumRetryDelay = 5
    private static let disconnectTimeout = 1
    private static let socketURL = URL(string: Bundle.main.baseUrl.replacingOccurrences(of: "https://", with: "wss://") + "/ws-stomp")

    // MARK: - Publishers

    let statePublisher = CurrentValueSubject<State, Never>(.idle)
    let messagePublisher = PassthroughSubject<Data, Never>()

    // MARK: - Properties

    private let queue = DispatchQueue(label: "in.koreatech.koin.websocket")
    private lazy var session = URLSession(
        configuration: .ephemeral,
        delegate: self,
        delegateQueue: nil
    )
    private var task: URLSessionWebSocketTask?
    private var destination: String?
    private var retryAttempt = 0
    private var retryDelay = 1

    // MARK: - Timers

    private var retryTimer: DispatchSourceTimer?
    private var heartbeatTimer: DispatchSourceTimer?
    private var deadlineTimer: DispatchSourceTimer?

    // MARK: - Initializer

    private override init() {}

    // MARK: - Connection

    func connect(roomId: String) {
        queue.async {
            guard self.destination == nil else {
                return
            }
            self.destination = "/topic/chatrooms/\(roomId)"
            self.statePublisher.send(.connecting)
            self.openSocket()
        }
    }

    func disconnect() {
        queue.async {
            // 상태 초기화
            let task = self.task
            self.stopSocket()
            self.resetRetry()
            self.destination = nil
            self.statePublisher.send(.idle)

            // DISCONNECT 전송 후 종료
            guard let task else {
                return
            }
            task.send(.string(StompFrame.disconnect())) { [weak task] _ in
                task?.cancel(with: .normalClosure, reason: nil)
            }
            self.queue.asyncAfter(deadline: .now() + .seconds(Self.disconnectTimeout)) {
                task.cancel(with: .normalClosure, reason: nil)
            }
        }
    }
}

extension WebSocketManager {

    // MARK: - Socket lifecycle

    private func openSocket() {
        guard let url = Self.socketURL,
              let token = KeychainWorker.shared.read(key: .access),
              !token.isEmpty else {
            rejectConnection()
            return
        }

        let task = session.webSocketTask(with: url)
        self.task = task
        task.resume()
        receive(from: task)
        send(
            StompFrame.connect(accessToken: token, heartbeatMilliseconds: Self.heartbeatInterval * 1_000),
            over: task
        )
        scheduleDeadline(for: task, after: Self.connectTimeout)
    }

    private func stopSocket() {
        task = nil
        heartbeatTimer?.cancel()
        heartbeatTimer = nil
        deadlineTimer?.cancel()
        deadlineTimer = nil
    }

    private func socketEnded(
        _ task: URLSessionWebSocketTask,
        closeCode: URLSessionWebSocketTask.CloseCode
    ) {
        guard self.task === task else {
            return
        }
        if closeCode == .policyViolation || task.closeCode == .policyViolation {
            rejectConnection()
            return
        }

        stopSocket()
        task.cancel(with: .goingAway, reason: nil)
        scheduleRetry()
    }

    private func rejectConnection() {
        let task = self.task
        stopSocket()
        resetRetry()
        destination = nil
        task?.cancel(with: .goingAway, reason: nil)
        statePublisher.send(.rejected)
    }

    // MARK: - Socket traffic

    private func send(_ text: String, over task: URLSessionWebSocketTask) {
        task.send(.string(text)) { [weak task] error in
            guard error != nil,
                  let task,
                  task.closeCode == .policyViolation else {
                return
            }
            self.queue.async { self.socketEnded(task, closeCode: .policyViolation) }
        }
    }

    private func receive(from task: URLSessionWebSocketTask) {
        task.receive { [weak task] result in
            guard let task else {
                return
            }
            self.queue.async {
                guard self.task === task else {
                    return
                }
                switch result {
                case .success(let message):
                    self.didReceive(message, from: task)
                    if self.task === task {
                        self.receive(from: task)
                    }
                case .failure:
                    if task.closeCode == .policyViolation {
                        self.socketEnded(task, closeCode: .policyViolation)
                    }
                }
            }
        }
    }

    private func didReceive(_ message: URLSessionWebSocketTask.Message, from task: URLSessionWebSocketTask) {
        if statePublisher.value == .connected {
            scheduleDeadline(for: task, after: Self.receiveTimeout)
        }
        guard case .string(let text) = message else {
            return
        }

        do {
            guard let frame = try StompFrame.parse(text) else {
                return
            }
            handle(frame, from: task)
        } catch {
            socketEnded(task, closeCode: task.closeCode)
        }
    }

    private func handle(_ frame: StompFrame, from task: URLSessionWebSocketTask) {
        switch frame.command {
        case .connected where statePublisher.value != .connected:
            resetRetry()
            if let destination {
                send(StompFrame.subscribe(destination: destination), over: task)
            }
            statePublisher.send(.connected)
            scheduleDeadline(for: task, after: Self.receiveTimeout)
            startHeartbeat(for: task)
        case .message where statePublisher.value == .connected:
            messagePublisher.send(frame.body)
        case .error:
            rejectConnection()
        default:
            break
        }
    }

    // MARK: - Retries

    private func scheduleRetry() {
        // 재시도 상태 알림
        retryAttempt += 1
        statePublisher.send(.reconnecting(attempt: retryAttempt))

        // 재연결 타이머 예약
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + .seconds(retryDelay))
        retryDelay = min(retryDelay * 2, Self.maximumRetryDelay)
        timer.setEventHandler {
            guard self.destination != nil,
                  self.task == nil else {
                return
            }
            self.retryTimer?.cancel()
            self.retryTimer = nil
            self.openSocket()
        }
        retryTimer = timer
        timer.activate()
    }

    private func resetRetry() {
        retryTimer?.cancel()
        retryTimer = nil
        retryAttempt = 0
        retryDelay = 1
    }

    // MARK: - Heartbeat and deadlines

    private func startHeartbeat(for task: URLSessionWebSocketTask) {
        let interval = DispatchTimeInterval.seconds(Self.heartbeatInterval)
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + interval, repeating: interval)
        timer.setEventHandler { [weak task] in
            guard let task,
                  self.task === task else {
                return
            }
            self.send(StompFrame.heartbeat(), over: task)
        }
        heartbeatTimer = timer
        timer.activate()
    }

    private func scheduleDeadline(for task: URLSessionWebSocketTask, after seconds: Int) {
        deadlineTimer?.cancel()
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + .seconds(seconds))
        timer.setEventHandler { [weak task] in
            guard let task else {
                return
            }
            self.socketEnded(task, closeCode: task.closeCode)
        }
        deadlineTimer = timer
        timer.activate()
    }
}

extension WebSocketManager: URLSessionWebSocketDelegate {

    // MARK: - URLSession delegate

    func urlSession(
        _ session: URLSession,
        webSocketTask: URLSessionWebSocketTask,
        didCloseWith closeCode: URLSessionWebSocketTask.CloseCode,
        reason: Data?
    ) {
        guard closeCode == .policyViolation else {
            return
        }
        queue.async { self.socketEnded(webSocketTask, closeCode: closeCode) }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let task = task as? URLSessionWebSocketTask else {
            return
        }
        queue.async { self.socketEnded(task, closeCode: task.closeCode) }
    }
}
