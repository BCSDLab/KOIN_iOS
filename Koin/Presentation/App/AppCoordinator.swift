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
    let factory: AppFactory & HomeFactory = DIContainer.shared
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
        navigationController.setViewControllers([factory.makeHomeTabBarController()], animated: false)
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
        navigationController.setViewControllers([factory.makeHomeTabBarController()], animated: false)
        navigationController.dismiss(animated: true)
    }
}
