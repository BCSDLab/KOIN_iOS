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
}

extension DIContainer: AppFactory {
    func makeErrorViewController(coordinator: ErrorViewControllerCoordinator) -> UIViewController {
        let viewController = ErrorViewController(coordinator: coordinator)
        viewController.modalPresentationStyle = .fullScreen
        return viewController
    }
}
