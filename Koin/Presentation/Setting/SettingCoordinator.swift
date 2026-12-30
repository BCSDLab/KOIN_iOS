//
//  SettingCoordinator.swift
//  koin
//
//  Created by 홍기정 on 12/31/26.
//

import UIKit

@MainActor
final class SettingCoordinator: Coordinator {
    enum Route {
        case settings
        case changeMyProfile(ChangeMyProfileViewController.UserType)
        case noti
    }

    // MARK: - Properties
    private let navigationController: UINavigationController
    private(set) weak var appCoordinator: AppCoordinator?
    private let factory: SettingFactory = DIContainer.shared

    // MARK: - Initializer
    init(
        navigationController: UINavigationController,
        appCoordinator: AppCoordinator
    ) {
        self.navigationController = navigationController
        self.appCoordinator = appCoordinator
    }

    // MARK: - Start
    func start(_ route: Route) {
        switch route {
        case .settings:
            let viewController = factory.makeSettingsViewController()
            navigationController.pushViewController(viewController, animated: true)
        case .changeMyProfile(let userType):
            let viewController = factory.makeChangeMyProfileViewController(userType: userType)
            navigationController.pushViewController(viewController, animated: true)
        case .noti:
            let viewController = factory.makeNotiViewController()
            navigationController.pushViewController(viewController, animated: true)
        }
    }
}
