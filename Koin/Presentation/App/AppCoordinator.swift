//
//  AppCoordinator.swift
//  koin
//
//  Created by 홍기정 on 12/23/26.
//

import UIKit

@MainActor
final class AppCoordinator: NSObject {
    // MARK: - Properties
    private let navigationController: UINavigationController
    private let factory: HomeFactory = DIContainer.shared

    // MARK: - Initializer
    init(navigationController: UINavigationController) {
        self.navigationController = navigationController
    }

    // MARK: - Start
    func start() {
        setHome()
    }

    func resetToHome() {
        setHome()
    }

    private func setHome() {
        navigationController.setViewControllers([factory.makeHomeTabBarController()], animated: false)
    }
}
