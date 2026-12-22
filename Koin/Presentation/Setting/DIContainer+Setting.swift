//
//  DIContainer+Setting.swift
//  koin
//
//  Created by 홍기정 on 12/17/25.
//

import UIKit

@MainActor
protocol SettingFactory {
    func makeChangeMyProfileViewController() -> UIViewController
}

extension DIContainer: SettingFactory {
    func makeChangeMyProfileViewController() -> UIViewController {
        let analyticsService = GA4AnalyticsService()
        let analyticsRepository = GA4AnalyticsRepository(service: analyticsService)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: analyticsRepository)
        let userService = DefaultUserService()
        let userRepository = DefaultUserRepository(service: userService)
        let timetableService = DefaultTimetableService()
        let timetableRepository = DefaultTimetableRepository(service: timetableService)
        let modifyUseCase = DefaultModifyUseCase(userRepository: userRepository)
        let fetchDeptListUseCase = DefaultFetchDeptListUseCase(timetableRepository: timetableRepository)
        let fetchUserDataUseCase = DefaultFetchUserDataUseCase(userRepository: userRepository)
        let checkDuplicatedNicknameUseCase = DefaultCheckDuplicatedNicknameUseCase(userRepository: userRepository)
        let viewModel = ChangeMyProfileViewModel(
            modifyUseCase: modifyUseCase,
            fetchDeptListUseCase: fetchDeptListUseCase,
            fetchUserDataUseCase: fetchUserDataUseCase,
            checkDuplicatedNicknameUseCase: checkDuplicatedNicknameUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase
        )
        return ChangeMyProfileViewController(
            viewModel: viewModel,
            userType: .student
        )
    }
}
