//
//  DIContainer+App.swift
//  koin
//
//  Created by 홍기정 on 12/23/26.
//

import UIKit

@MainActor
protocol AppFactory {
    func makeErrorViewController(coordinator: ErrorViewControllerCoordinator) -> UIViewController
    func makeSplashViewController(coordinator: SplashViewControllerCoordinator) -> UIViewController
    func makeForceUpdateViewController() -> UIViewController
    func makeForceModifyUserViewController(coordinator: ForceModifyUserViewControllerCoordinator) -> UIViewController
}

extension DIContainer: AppFactory {
    func makeErrorViewController(coordinator: ErrorViewControllerCoordinator) -> UIViewController {
        let viewController = ErrorViewController(coordinator: coordinator)
        viewController.modalPresentationStyle = .fullScreen
        return viewController
    }

    func makeSplashViewController(coordinator: SplashViewControllerCoordinator) -> UIViewController {
        let coreService = DefaultCoreService()
        let coreRepository = DefaultCoreRepository(service: coreService)
        let checkVersionUseCase = DefaultCheckVersionUseCase(coreRepository: coreRepository)
        let userService = DefaultUserService()
        let userRepository = DefaultUserRepository(service: userService)
        let fetchUserDataUseCase = DefaultFetchUserDataUseCase(userRepository: userRepository)
        let viewModel = SplashViewModel(
            checkVersionUseCase: checkVersionUseCase,
            fetchUserDataUseCase: fetchUserDataUseCase
        )
        return SplashViewController(
            viewModel: viewModel,
            coordinator: coordinator
        )
    }

    func makeForceUpdateViewController() -> UIViewController {
        let analyticsService = GA4AnalyticsService()
        let analyticsRepository = GA4AnalyticsRepository(service: analyticsService)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: analyticsRepository)
        let coreService = DefaultCoreService()
        let coreRepository = DefaultCoreRepository(service: coreService)
        let checkVersionUseCase = DefaultCheckVersionUseCase(coreRepository: coreRepository)
        let viewModel = ForceUpdateViewModel(
            logAnalyticsEventUseCase: logAnalyticsEventUseCase,
            checkVersionUseCase: checkVersionUseCase
        )
        let viewController = ForceUpdateViewController(viewModel: viewModel)
        viewController.modalPresentationStyle = .fullScreen
        return viewController
    }

    func makeForceModifyUserViewController(coordinator: ForceModifyUserViewControllerCoordinator) -> UIViewController {
        let viewController = ForceModifyUserViewController(coordinator: coordinator)
        viewController.modalPresentationStyle = .fullScreen
        return viewController
    }
}
