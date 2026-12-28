//
//  HomeCoordinator.swift
//  koin
//
//  Created by 홍기정 on 12/29/26.
//

import UIKit

@MainActor
final class HomeCoordinator {
    // MARK: - Properties
    private let navigationController: UINavigationController
    private let factory: HomeFactory & NoticeFactory = DIContainer.shared

    // MARK: - Initializer
    init(navigationController: UINavigationController) {
        self.navigationController = navigationController
    }

    // MARK: - Start
    func start(showsBanner: Bool) {
        let noticeListViewController = factory.makeNoticeListViewController()
        let homeTabBarController = factory.makeHomeTabBarController(
            coordinator: self,
            noticeListViewController: noticeListViewController,
            showsBanner: showsBanner
        )
        navigationController.setViewControllers([homeTabBarController], animated: false)
        navigationController.setNavigationBarHidden(false, animated: false)
    }
}

// MARK: - HomeTabBarControllerCoordinator
extension HomeCoordinator: HomeTabBarControllerCoordinator {
    func showNotification() {
        let viewController = factory.makeNotificationViewController()
        navigationController.pushViewController(viewController, animated: true)
    }
}
