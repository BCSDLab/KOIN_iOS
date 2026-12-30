//
//  DIContainer+Setting.swift
//  koin
//
//  Created by 홍기정 on 12/17/25.
//

import UIKit

@MainActor
protocol SettingFactory {
    func makeSettingsViewController(coordinator: SettingsViewControllerCoordinator) -> UIViewController
    func makeChangeMyProfileViewController(
        userType: ChangeMyProfileViewController.UserType,
        coordinator: ChangeMyProfileViewControllerCoordinator
    ) -> UIViewController
    func makeChangePasswordViewController(coordinator: ChangePasswordViewControllerCoordinator) -> UIViewController
    func makeNotiViewController(coordinator: NotiViewControllerCoordinator) -> UIViewController
    func makePolicyViewController(policyType: PolicyType) -> UIViewController
}

extension DIContainer: SettingFactory {
    func makeSettingsViewController(coordinator: SettingsViewControllerCoordinator) -> UIViewController {
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = SettingsViewModel(logAnalyticsEventUseCase: logAnalyticsEventUseCase)
        return SettingsViewController(
            viewModel: viewModel,
            coordinator: coordinator
        )
    }

    func makeChangeMyProfileViewController(
        userType: ChangeMyProfileViewController.UserType,
        coordinator: ChangeMyProfileViewControllerCoordinator
    ) -> UIViewController {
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
            userType: userType,
            coordinator: coordinator
        )
    }

    func makeChangePasswordViewController(coordinator: ChangePasswordViewControllerCoordinator) -> UIViewController {
        let userRepository = DefaultUserRepository(service: DefaultUserService())
        let fetchUserDataUseCase = DefaultFetchUserDataUseCase(userRepository: userRepository)
        let checkPasswordUseCase = DefaultCheckPasswordUseCase(userRepository: userRepository)
        let modifyUseCase = DefaultModifyUseCase(userRepository: userRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = ChangePasswordViewModel(
            fetchUserDataUseCase: fetchUserDataUseCase,
            checkPasswordUseCase: checkPasswordUseCase,
            modifyUseCase: modifyUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase
        )
        return ChangePasswordViewController(
            viewModel: viewModel,
            coordinator: coordinator
        )
    }

    func makeNotiViewController(coordinator: NotiViewControllerCoordinator) -> UIViewController {
        let notiRepository = DefaultNotiRepository(service: DefaultNotiService())
        let changeNotiUseCase = DefaultChangeNotiUseCase(notiRepository: notiRepository)
        let changeNotiDetailUseCase = DefaultChangeNotiDetailUseCase(notiRepository: notiRepository)
        let fetchNotiListUseCase = DefaultFetchNotiListUseCase(notiRepository: notiRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = NotiViewModel(
            changeNotiUseCase: changeNotiUseCase,
            changeNotiDetailUseCase: changeNotiDetailUseCase,
            fetchNotiListUseCase: fetchNotiListUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase
        )
        return NotiViewController(
            viewModel: viewModel,
            coordinator: coordinator
        )
    }

    func makePolicyViewController(policyType: PolicyType) -> UIViewController {
        return PolicyViewController(policyType: policyType)
    }
}
