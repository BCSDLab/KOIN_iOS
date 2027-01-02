//
//  HomeCoordinator.swift
//  koin
//
//  Created by 홍기정 on 12/29/26.
//

import UIKit

@MainActor
final class HomeCoordinator: Coordinator {
    // MARK: - Properties
    private let navigationController: UINavigationController
    private(set) weak var appCoordinator: AppCoordinator?
    private let factory: HomeFactory & NoticeFactory = DIContainer.shared

    // MARK: - Initializer
    init(
        navigationController: UINavigationController,
        appCoordinator: AppCoordinator
    ) {
        self.navigationController = navigationController
        self.appCoordinator = appCoordinator
    }

    // MARK: - Start
    func start(
        showsBanner: Bool,
        checksLaunchRequirements: Bool
    ) {
        let noticeListViewController = factory.makeNoticeListViewController()
        let homeTabBarController = factory.makeHomeTabBarController(
            coordinator: self,
            noticeListViewController: noticeListViewController,
            showsBanner: showsBanner,
            checksLaunchRequirements: checksLaunchRequirements
        )
        navigationController.setViewControllers([homeTabBarController], animated: false)
        navigationController.setNavigationBarHidden(false, animated: false)
    }
}

// MARK: - HomeTabBarControllerCoordinator
extension HomeCoordinator: HomeTabBarControllerCoordinator {
    func showNotification() {
        let viewController = factory.makeNotificationViewController(coordinator: self)
        navigationController.pushViewController(viewController, animated: true)
    }
}

// MARK: - HomeHostingControllerCoordinator, CategoryHostingControllerCoordinator, NotificationViewControllerCoordinator
extension HomeCoordinator: HomeHostingControllerCoordinator, CategoryHostingControllerCoordinator, NotificationViewControllerCoordinator {
    func showDining() {
        appCoordinator?.show(.dining(.dining))
    }

    func presentForceUpdate() {
        appCoordinator?.presentForceUpdate()
    }

    func presentForceModifyUser() {
        appCoordinator?.presentForceModifyUser()
    }
}

// MARK: - ProfileHostingControllerCoordinator
extension HomeCoordinator: ProfileHostingControllerCoordinator {
    func showSetting() {
        appCoordinator?.show(.setting(.settings))
    }
}
