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
        case finished(launchRequirement: LaunchRequirement?)
    }

    // MARK: - Properties
    private let checkLaunchRequirementsUseCase: CheckLaunchRequirementsUseCase
    private let outputSubject = PassthroughSubject<Output, Never>()
    private var subscriptions = Set<AnyCancellable>()

    // MARK: - Initializer
    init(checkLaunchRequirementsUseCase: CheckLaunchRequirementsUseCase) {
        self.checkLaunchRequirementsUseCase = checkLaunchRequirementsUseCase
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
        checkLaunchRequirementsUseCase.execute()
            .zip(waitMinimumDisplayTime())
            .sink { [weak self] launchRequirement, _ in
                self?.outputSubject.send(.finished(launchRequirement: launchRequirement))
            }
            .store(in: &subscriptions)
    }

    private func waitMinimumDisplayTime() -> AnyPublisher<Void, Never> {
        Just(())
            .delay(for: .seconds(1), scheduler: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
}
