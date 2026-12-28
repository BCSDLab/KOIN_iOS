//
//  CheckNeedsModifyUserUseCase.swift
//  koin
//
//  Created by 홍기정 on 12/28/26.
//

import Combine

protocol CheckNeedsModifyUserUseCase {
    func execute() -> AnyPublisher<Bool, ErrorResponse>
}

final class DefaultCheckNeedsModifyUserUseCase: CheckNeedsModifyUserUseCase {
    private let userRepository: UserRepository

    init(userRepository: UserRepository) {
        self.userRepository = userRepository
    }

    func execute() -> AnyPublisher<Bool, ErrorResponse> {
        userRepository.fetchUserData()
            .map { userData in
                UserDataManager.shared.setUserData(userData: userData)
                guard userData.userType == "STUDENT" else { return false }
                return userData.name == nil ||
                    userData.phoneNumber == nil ||
                    userData.gender == nil ||
                    userData.major == nil ||
                    userData.studentNumber == nil
            }
            .eraseToAnyPublisher()
    }
}
