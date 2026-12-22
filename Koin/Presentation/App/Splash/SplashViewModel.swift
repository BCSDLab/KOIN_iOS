//
//  SplashViewModel.swift
//  koin
//
//  Created by 홍기정 on 12/23/26.
//

import Combine

final class SplashViewModel: ViewModelProtocol {
    // MARK: - Input
    enum Input {
        case viewDidLoad
    }

    // MARK: - Output
    enum Output {
        case finished(needsForceUpdate: Bool)
    }

    // MARK: - Properties
    private let checkVersionUseCase: CheckVersionUseCase
    private let outputSubject = PassthroughSubject<Output, Never>()
    private var subscriptions = Set<AnyCancellable>()

    // MARK: - Initializer
    init(checkVersionUseCase: CheckVersionUseCase) {
        self.checkVersionUseCase = checkVersionUseCase
    }

    // MARK: - Bind
    func transform(with input: AnyPublisher<Input, Never>) -> AnyPublisher<Output, Never> {
        input.sink { [weak self] input in
            switch input {
            case .viewDidLoad:
                self?.checkVersion()
            }
        }.store(in: &subscriptions)
        return outputSubject.eraseToAnyPublisher()
    }

    // MARK: - Launch Checks
    private func checkVersion() {
        checkVersionUseCase.execute()
            .map { Output.finished(needsForceUpdate: $0.0) }
            .catch { _ in
                // 버전 확인 실패(네트워크 오류 등)는 실행을 막지 않고 진행한다.
                Just(Output.finished(needsForceUpdate: false))
            }
            .zip(waitMinimumDisplayTime())
            .map { output, _ in output }
            .sink { [weak self] output in
                self?.outputSubject.send(output)
            }
            .store(in: &subscriptions)
    }

    private func waitMinimumDisplayTime() -> AnyPublisher<Void, Never> {
        Just(())
            .delay(for: .seconds(1), scheduler: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
}
