//
//  SplashViewModel.swift
//  koin
//
//  Created by 홍기정 on 12/23/26.
//

import Combine
import Foundation

final class SplashViewModel: ViewModelProtocol {
    // MARK: - Input
    enum Input {
        case viewDidLoad
    }

    // MARK: - Output
    enum Output {
        case finished(needsForceUpdate: Bool, needsForceModifyUser: Bool)
    }

    // MARK: - Properties
    private let checkVersionUseCase: CheckVersionUseCase
    private let checkNeedsModifyUserUseCase: CheckNeedsModifyUserUseCase
    private let outputSubject = PassthroughSubject<Output, Never>()
    private var subscriptions = Set<AnyCancellable>()

    // MARK: - Initializer
    init(
        checkVersionUseCase: CheckVersionUseCase,
        checkNeedsModifyUserUseCase: CheckNeedsModifyUserUseCase
    ) {
        self.checkVersionUseCase = checkVersionUseCase
        self.checkNeedsModifyUserUseCase = checkNeedsModifyUserUseCase
    }

    // MARK: - Bind
    func transform(with input: AnyPublisher<Input, Never>) -> AnyPublisher<Output, Never> {
        input.sink { [weak self] input in
            switch input {
            case .viewDidLoad:
                self?.checkLaunchRequirements()
            }
        }.store(in: &subscriptions)
        return outputSubject.eraseToAnyPublisher()
    }

    // MARK: - Launch Checks
    private func checkLaunchRequirements() {
        checkVersion()
            .flatMap { [weak self] needsForceUpdate -> AnyPublisher<(needsForceUpdate: Bool, needsForceModifyUser: Bool), Never> in
                guard let self, !needsForceUpdate else {
                    return Just((needsForceUpdate, false)).eraseToAnyPublisher()
                }
                return checkForceModifyUser()
                    .map { (false, $0) }
                    .eraseToAnyPublisher()
            }
            .zip(waitMinimumDisplayTime())
            .sink { [weak self] result, _ in
                self?.outputSubject.send(.finished(
                    needsForceUpdate: result.needsForceUpdate,
                    needsForceModifyUser: result.needsForceModifyUser
                ))
            }
            .store(in: &subscriptions)
    }

    private func checkVersion() -> AnyPublisher<Bool, Never> {
        checkVersionUseCase.execute()
            .map { $0.needsUpdate }
            .catch { _ in
                // 버전 확인 실패(네트워크 오류 등)는 실행을 막지 않고 진행한다.
                Just(false)
            }
            .replaceEmpty(with: false)
            .eraseToAnyPublisher()
    }

    private func checkForceModifyUser() -> AnyPublisher<Bool, Never> {
        guard !UserDefaults.standard.bool(forKey: "forceModal") else {
            return Just(false).eraseToAnyPublisher()
        }

        return checkNeedsModifyUserUseCase.execute()
            .replaceError(with: false)
            .replaceEmpty(with: false)
            .eraseToAnyPublisher()
    }

    private func waitMinimumDisplayTime() -> AnyPublisher<Void, Never> {
        Just(())
            .delay(for: .seconds(1), scheduler: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
}
