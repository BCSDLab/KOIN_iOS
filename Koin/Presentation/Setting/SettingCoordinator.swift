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
            let viewController = factory.makeSettingsViewController(coordinator: self)
            navigationController.pushViewController(viewController, animated: true)
        case .changeMyProfile(let userType):
            let viewController = factory.makeChangeMyProfileViewController(
                userType: userType,
                coordinator: self
            )
            navigationController.pushViewController(viewController, animated: true)
        case .noti:
            let viewController = factory.makeNotiViewController(coordinator: self)
            navigationController.pushViewController(viewController, animated: true)
        }
    }
}

// MARK: - SettingsViewControllerCoordinator
extension SettingCoordinator: SettingsViewControllerCoordinator {
    func showChangeMyProfile(userType: ChangeMyProfileViewController.UserType) {
        start(.changeMyProfile(userType))
    }

    func showChangePassword() {
        let viewController = factory.makeChangePasswordViewController(coordinator: self)
        navigationController.pushViewController(viewController, animated: true)
    }

    func showNotiSetting() {
        start(.noti)
    }

    func showPolicy(policyType: PolicyType) {
        let viewController = factory.makePolicyViewController(policyType: policyType)
        navigationController.pushViewController(viewController, animated: true)
    }
}

// MARK: - ChangeMyProfileViewControllerCoordinator, ChangePasswordViewControllerCoordinator, NotiViewControllerCoordinator
extension SettingCoordinator: ChangeMyProfileViewControllerCoordinator, ChangePasswordViewControllerCoordinator, NotiViewControllerCoordinator {
    func showRevokeModal(onRevokeButtonTapped: @escaping () -> Void) {
        let viewController = RevokeModalViewController(onRevokeButtonTapped: onRevokeButtonTapped)
        navigationController.present(viewController, animated: true)
    }

    func showManageNoticeKeyword() {
        appCoordinator?.showManageNoticeKeyword()
    }

    func showLostItemKeyword() {
        appCoordinator?.showLostItemKeyword()
    }
}
