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
            showSettings()
        case .changeMyProfile(let userType):
            showChangeMyProfile(userType: userType)
        case .noti:
            showNotiSetting()
        }
    }

    // MARK: - Settings
    private func showSettings() {
        let viewController = factory.makeSettingsViewController(coordinator: self)
        navigationController.pushViewController(viewController, animated: true)
    }
}

// MARK: - SettingsViewControllerCoordinator
extension SettingCoordinator: SettingsViewControllerCoordinator {
    func showChangeMyProfile(userType: ChangeMyProfileViewController.UserType) {
        let viewController = factory.makeChangeMyProfileViewController(
            userType: userType,
            coordinator: self
        )
        navigationController.pushViewController(viewController, animated: true)
    }

    func showChangePassword() {
        let viewController = factory.makeChangePasswordViewController(coordinator: self)
        navigationController.pushViewController(viewController, animated: true)
    }

    func showNotiSetting() {
        let viewController = factory.makeNotiViewController(coordinator: self)
        navigationController.pushViewController(viewController, animated: true)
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
