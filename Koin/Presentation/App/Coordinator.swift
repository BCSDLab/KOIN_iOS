//
//  Coordinator.swift
//  koin
//
//  Created by 홍기정 on 12/29/26.
//

import UIKit

@MainActor
protocol Coordinator: AnyObject {
    var appCoordinator: AppCoordinator? { get }
}

extension Coordinator {
    func takePhoto(completion: @escaping (UIImage?) -> Void) {
        appCoordinator?.takePhoto(completion: completion)
    }

    func pop() {
        appCoordinator?.pop()
    }

    func dismissModal() {
        appCoordinator?.dismissModal()
    }

    func showZoomedImage(url: String) {
        appCoordinator?.showZoomedImage(url: url)
    }
}
