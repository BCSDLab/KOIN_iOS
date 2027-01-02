//
//  DIContainer+Home.swift
//  koin
//
//  Created by 홍기정 on 12/17/25.
//

import UIKit

@MainActor
protocol HomeFactory {
    func makeHomeTabBarController(
        coordinator: HomeTabBarControllerCoordinator & HomeHostingControllerCoordinator & CategoryHostingControllerCoordinator & ProfileHostingControllerCoordinator,
        noticeListViewController: UIViewController,
        showsBanner: Bool,
        checksLaunchRequirements: Bool
    ) -> HomeTabBarController
    func makeNotificationViewController(coordinator: NotificationViewControllerCoordinator) -> UIViewController
}

@MainActor
extension DIContainer: HomeFactory {
    func makeHomeTabBarController(
        coordinator: HomeTabBarControllerCoordinator & HomeHostingControllerCoordinator & CategoryHostingControllerCoordinator & ProfileHostingControllerCoordinator,
        noticeListViewController: UIViewController,
        showsBanner: Bool,
        checksLaunchRequirements: Bool
    ) -> HomeTabBarController {
        let homeViewController = makeHomeHostingController(
            coordinator: coordinator,
            showsBanner: showsBanner,
            checksLaunchRequirements: checksLaunchRequirements
        )
        let categoryViewController = makeCategoryHostingController(coordinator: coordinator)
        let profileViewController = makeProfileHostingController(coordinator: coordinator)

        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let checkHasUnreadNotificationHistoryUseCase = DefaultCheckHasUnreadNotificationHistoryUseCase(repository: DefaultNotificationHistoryRepository(service: DefaultNotificationHistoryService()))
        let viewModel = HomeTabBarViewModel(
            logAnalyticsEventUseCase: logAnalyticsEventUseCase,
            checkHasUnreadNotificationHistoryUseCase: checkHasUnreadNotificationHistoryUseCase
        )

        return HomeTabBarController(
            items: [
                .init(viewController: homeViewController, tab: .home),
                .init(viewController: categoryViewController, tab: .category),
                .init(viewController: noticeListViewController, tab: .notice),
                .init(viewController: profileViewController, tab: .profile)
            ],
            viewModel: viewModel,
            coordinator: coordinator
        )
    }

    func makeNotificationViewController(coordinator: NotificationViewControllerCoordinator) -> UIViewController {
        let notificatioHistoryRepository = DefaultNotificationHistoryRepository(service: DefaultNotificationHistoryService())
        let fetchNotificationHistoryUseCase = DefaultFetchNotificationHistoryUseCase(notificationHistoryRepository: notificatioHistoryRepository)
        let deleteNotificationHistoryUseCase = DefaultDeleteNotificationHistoryUseCase(repository: notificatioHistoryRepository)
        let updateNotificationHistoryUseCase = DefaultUpdateNotificationHistoryUseCase(repository: notificatioHistoryRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = NotificationViewModel(
            fetchNotificationHistoryUseCase: fetchNotificationHistoryUseCase,
            deleteNotificationHistoryUseCase: deleteNotificationHistoryUseCase,
            updateNotificationHistoryUseCase: updateNotificationHistoryUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase
        )
        return NotificationViewController(
            viewModel: viewModel,
            coordinator: coordinator
        )
    }
}

@MainActor
extension DIContainer {
    private func makeHomeHostingController(
        coordinator: HomeHostingControllerCoordinator,
        showsBanner: Bool,
        checksLaunchRequirements: Bool
    ) -> UIViewController {
        let callVanRepository = DefaultCallVanRepository(service: DefaultCallVanService())
        let shopRepository = DefaultShopRepository(service: DefaultShopService())
        let coreRepository = DefaultCoreRepository(service: DefaultCoreService())
        let userRepository = DefaultUserRepository(service: DefaultUserService())
        let notiRepository = DefaultNotiRepository(service: DefaultNotiService())
        let diningRepository = DefaultDiningRepository(
            diningService: DefaultDiningService(),
            shareService: KakaoShareService()
        )
        let homeRepository = DefaultHomeRepository(service: DefaultHomeService())

        let fetchHomeHeaderUseCase = DefaultFetchHomeHeaderUseCase(
            homeRepository: homeRepository,
            userRepository: userRepository
        )
        let fetchHomeDiningListUseCase = DefaultFetchHomeDiningListUseCase(
            fetchDiningListUseCase: DefaultFetchDiningListUseCase(diningRepository: diningRepository),
            fetchCoopShopListUseCase: DefaultFetchCoopShopListUseCase(diningRepository: diningRepository),
            dateProvider: DefaultDateProvider()
        )
        let fetchCountsUseCase = DefaultFetchHomeCountsUseCase(
            shopRepository: shopRepository,
            callvanRepository: callVanRepository
        )
        let SendDeviceTokenIfNeededUseCase = DefaultSendDeviceTokenIfNeededUseCase(
            userRepository: userRepository,
            notiRepository: notiRepository
        )
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let checkVersionUseCase = DefaultCheckVersionUseCase(coreRepository: coreRepository)
        let checkNeedsModifyUserUseCase = DefaultCheckNeedsModifyUserUseCase(userRepository: userRepository)
        let checkLaunchRequirementsUseCase = DefaultCheckLaunchRequirementsUseCase(
            checkVersionUseCase: checkVersionUseCase,
            checkNeedsModifyUserUseCase: checkNeedsModifyUserUseCase
        )

        let viewModel = HomeViewModel(
            fetchHomeHeaderUseCase: fetchHomeHeaderUseCase,
            fetchHomeDiningListUseCase: fetchHomeDiningListUseCase,
            fetchCountsUseCase: fetchCountsUseCase,
            checkLoginUseCase: DefaultCheckLoginUseCase(userRepository: userRepository),
            sendDeviceTokenIfNeededUseCase: SendDeviceTokenIfNeededUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase,
            fetchBannerUseCase: DefaultFetchBannerUseCase(coreRepository: coreRepository),
            checkLaunchRequirementsUseCase: checkLaunchRequirementsUseCase,
            showsBanner: showsBanner,
            checksLaunchRequirements: checksLaunchRequirements
        )
        let homeView = HomeView(viewModel: viewModel)
        return HomeHostingController(
            rootView: homeView,
            coordinator: coordinator
        )
    }

    private func makeCategoryHostingController(coordinator: CategoryHostingControllerCoordinator) -> UIViewController {
        let checkLoginUseCase = DefaultCheckLoginUseCase(userRepository: DefaultUserRepository(service: DefaultUserService()))
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let categoryRootView = CategoryView(
            viewModel: CategoryViewModel(
                checkLoginUseCase: checkLoginUseCase,
                logAnalyticsEventUseCase: logAnalyticsEventUseCase))
        return CategoryHostingController(
            rootView: categoryRootView,
            coordinator: coordinator
        )
    }

    private func makeProfileHostingController(coordinator: ProfileHostingControllerCoordinator) -> UIViewController {
        let timeTableRepository = DefaultTimetableRepository(service: DefaultTimetableService())
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let deleteDeviceTokenUseCase = DefaultDeleteDeviceTokenUseCase(repository: DefaultNotiRepository(service: DefaultNotiService()))
        let fetchUserDataUseCase = DefaultFetchUserDataUseCase(userRepository: DefaultUserRepository(service: DefaultUserService()))
        let fetchMainFrameUseCase = DefaultFetchMainFrameUseCase(
            fetchFramesUseCase: DefaultFetchFramesUseCase(timetableRepository: timeTableRepository),
            fetchFrameUseCase: DefaultFetchFrameUseCase(timetableRepository: timeTableRepository),
            fetchLectureUseCase: DefaultFetchLectureUseCase(timetableRepository: timeTableRepository)
        )
        let profileViewModel = ProfileViewModel(
            logAnalyticsEventUseCase: logAnalyticsEventUseCase,
            deleteDeviceTokenUseCase: deleteDeviceTokenUseCase,
            fetchUserDataUseCase: fetchUserDataUseCase,
            fetchMainFrameUseCase: fetchMainFrameUseCase
        )
        let profileView = ProfileView(viewModel: profileViewModel)
        return ProfileHostingController(
            rootView: profileView,
            coordinator: coordinator
        )
    }
}
