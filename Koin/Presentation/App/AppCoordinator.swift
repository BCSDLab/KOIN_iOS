//
//  AppCoordinator.swift
//  koin
//
//  Created by 홍기정 on 12/23/26.
//

import Combine
import UIKit

@MainActor
final class AppCoordinator: NSObject {
    // MARK: - Properties
    let navigationController: UINavigationController
    let factory: AppFactory & HomeFactory & NoticeFactory & SettingFactory = DIContainer.shared
    private var subscriptions = Set<AnyCancellable>()

    private var topPresenter: UIViewController {
        var presenter: UIViewController = navigationController
        while let presented = presenter.presentedViewController {
            presenter = presented
        }
        return presenter
    }

    // MARK: - Initializer
    init(navigationController: UINavigationController) {
        self.navigationController = navigationController
        super.init()

        NotificationCenter.default.publisher(for: NSNotification.Name("ServerError"))
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.presentErrorViewController()
            }
            .store(in: &subscriptions)
    }

    // MARK: - Start
    func start() {
        let splash = factory.makeSplashViewController(coordinator: self)
        navigationController.setViewControllers([splash], animated: false)
    }

    // MARK: - Server Error
    private func presentErrorViewController() {
        let presenter = topPresenter
        guard !(presenter is ErrorViewController),
              !(presenter is ForceUpdateViewController),
              presenter.viewIfLoaded?.window != nil,
              !presenter.isBeingDismissed else { return }

        let errorViewController = factory.makeErrorViewController(coordinator: self)
        presenter.present(errorViewController, animated: true)
    }
}

// MARK: - ErrorViewControllerCoordinator
extension AppCoordinator: ErrorViewControllerCoordinator {
    func showHome() {
        let noticeListViewController = factory.makeNoticeListViewController()
        let homeTabBarController = factory.makeHomeTabBarController(noticeListViewController: noticeListViewController)
        navigationController.setViewControllers([homeTabBarController], animated: false)
        navigationController.setNavigationBarHidden(false, animated: false)
        navigationController.dismiss(animated: true)
    }
}

// MARK: - SplashViewControllerCoordinator
extension AppCoordinator: SplashViewControllerCoordinator {
    func splashDidFinish(
        needsForceUpdate: Bool,
        needsForceModifyUser: Bool
    ) {
        guard !(topPresenter is ErrorViewController) else { return }

        if needsForceUpdate {
            let forceUpdate = factory.makeForceUpdateViewController()
            navigationController.present(forceUpdate, animated: true)
            return
        }

        let noticeListViewController = factory.makeNoticeListViewController()
        let homeTabBarController = factory.makeHomeTabBarController(noticeListViewController: noticeListViewController)
        UIView.transition(
            with: navigationController.view,
            duration: 0.3,
            options: .transitionCrossDissolve,
            animations: {
                UIView.performWithoutAnimation {
                    self.navigationController.setViewControllers([homeTabBarController], animated: false)
                    self.navigationController.setNavigationBarHidden(false, animated: false)
                    self.navigationController.view.layoutIfNeeded()
                }
            }
        ) { [weak self] _ in
            if needsForceModifyUser {
                self?.presentForceModifyUser()
            }
        }
    }

    private func presentForceModifyUser() {
        guard navigationController.presentedViewController == nil,
              !UserDefaults.standard.bool(forKey: "forceModal") else { return }

        let viewController = factory.makeForceModifyUserViewController(coordinator: self)
        UserDefaults.standard.set(true, forKey: "forceModal")
        navigationController.present(viewController, animated: true)
    }
}

// MARK: - ForceModifyUserViewControllerCoordinator
extension AppCoordinator: ForceModifyUserViewControllerCoordinator {
    func showChangeMyProfile() {
        navigationController.dismiss(animated: true) { [weak self] in
            guard let self else { return }
            let viewController = factory.makeChangeMyProfileViewController()
            navigationController.pushViewController(viewController, animated: true)
        }
    }
}
