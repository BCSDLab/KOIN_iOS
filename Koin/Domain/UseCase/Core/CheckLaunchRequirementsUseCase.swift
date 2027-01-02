//
//  CheckLaunchRequirementsUseCase.swift
//  koin
//
//  Created by 홍기정 on 1/2/27.
//

import Combine
import Foundation

enum LaunchRequirement {
    case forceUpdate
    case forceModifyUser
}

protocol CheckLaunchRequirementsUseCase {
    func execute() -> AnyPublisher<LaunchRequirement?, Never>
}

final class DefaultCheckLaunchRequirementsUseCase: CheckLaunchRequirementsUseCase {
    private let checkVersionUseCase: CheckVersionUseCase
    private let checkNeedsModifyUserUseCase: CheckNeedsModifyUserUseCase

    init(
        checkVersionUseCase: CheckVersionUseCase,
        checkNeedsModifyUserUseCase: CheckNeedsModifyUserUseCase
    ) {
        self.checkVersionUseCase = checkVersionUseCase
        self.checkNeedsModifyUserUseCase = checkNeedsModifyUserUseCase
    }

    // 버전 확인·사용자 정보 확인이 실패해도(5xx 제외) 앱 사용을 막지 않고 정상 흐름으로 진행한다.
    // 5xx는 서버 오류 화면이 뜨고, 그 화면에서 홈으로 가면 Splash 없이 홈이 이 확인을 다시 한다.
    func execute() -> AnyPublisher<LaunchRequirement?, Never> {
        checkVersionUseCase.execute()
            .map { $0.needsUpdate }
            .replaceError(with: false)
            .replaceEmpty(with: false)
            .flatMap { needsForceUpdate -> AnyPublisher<LaunchRequirement?, Never> in
                guard !needsForceUpdate else {
                    return Just(.forceUpdate).eraseToAnyPublisher()
                }
                return self.checkNeedsModifyUser()
            }
            .eraseToAnyPublisher()
    }

    private func checkNeedsModifyUser() -> AnyPublisher<LaunchRequirement?, Never> {
        guard !UserDefaults.standard.bool(forKey: "forceModal") else {
            return Just(nil).eraseToAnyPublisher()
        }

        return checkNeedsModifyUserUseCase.execute()
            .map { needsModifyUser -> LaunchRequirement? in
                needsModifyUser ? .forceModifyUser : nil
            }
            .replaceError(with: nil)
            .replaceEmpty(with: nil)
            .eraseToAnyPublisher()
    }
}
