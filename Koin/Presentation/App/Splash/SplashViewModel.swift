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
    private let fetchUserDataUseCase: FetchUserDataUseCase
    private let outputSubject = PassthroughSubject<Output, Never>()
    private var subscriptions = Set<AnyCancellable>()

    // MARK: - Initializer
    init(
        checkVersionUseCase: CheckVersionUseCase,
        fetchUserDataUseCase: FetchUserDataUseCase
    ) {
        self.checkVersionUseCase = checkVersionUseCase
        self.fetchUserDataUseCase = fetchUserDataUseCase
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
        Publishers.Zip3(checkVersion(), checkForceModifyUser(), waitMinimumDisplayTime())
            .sink { [weak self] needsForceUpdate, needsForceModifyUser, _ in
                self?.outputSubject.send(.finished(
                    needsForceUpdate: needsForceUpdate,
                    needsForceModifyUser: needsForceModifyUser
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

        return fetchUserDataUseCase.execute()
            .receive(on: DispatchQueue.main)
            .map { userData in
                UserDataManager.shared.setUserData(userData: userData)
                guard userData.userType == "STUDENT" else { return false }
                return userData.name == nil ||
                    userData.phoneNumber == nil ||
                    userData.gender == nil ||
                    userData.major == nil ||
                    userData.studentNumber == nil
            }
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
