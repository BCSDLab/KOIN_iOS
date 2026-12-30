//
//  DiningCoordinator.swift
//  koin
//
//  Created by 홍기정 on 12/29/26.
//

import UIKit

@MainActor
final class DiningCoordinator: Coordinator {
    enum Route {
        case dining
    }

    // MARK: - Properties
    private let navigationController: UINavigationController
    private(set) weak var appCoordinator: AppCoordinator?
    private let factory: DiningFactory = DIContainer.shared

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
        case .dining:
            let viewController = factory.makeDiningViewController(coordinator: self)
            navigationController.pushViewController(viewController, animated: true)
        }
    }
}

// MARK: - DiningHostingControllerCoordinator
extension DiningCoordinator: DiningHostingControllerCoordinator {
    func showCoopShop() {
        let viewController = factory.makeCoopShopViewController()
        navigationController.pushViewController(viewController, animated: true)
    }

    func showNotiBottomSheet(
        initialValue: DiningNoti,
        onSoldOutSwitchToggled: @escaping (Bool) -> Void,
        onImageUploadSwitchToggled: @escaping (Bool) -> Void
    ) {
        let contentView = DiningNotiBottomSheetContentView(
            onSoldOutSwitchToggled: onSoldOutSwitchToggled,
            onImageUploadSwitchToggled: onImageUploadSwitchToggled,
            onNotiButtonTapped: showNotiSetting,
            initialValue: initialValue
        )
        navigationController.topViewController?.presentBottomSheet(contentView, configuration: .init(cornerRadius: 16))
    }

    func showReportModal(contentView: DiningReportModalView) {
        let viewController = KoinModalViewController(configuration: .init(
            appearance: .new,
            content: .custom(customView: contentView),
            button: .none,
            layout: .init(
                width: 340,
                contentTopPadding: 16,
                contentHorizontalPadding: 20,
                contentBottomPadding: 16
            )
        ))
        navigationController.present(viewController, animated: true)
    }

    func dismissReportModal() {
        navigationController.dismiss(animated: true)
    }

    func showZoomedImage(url: String) {
        let viewController = ZoomedImageViewController()
        viewController.setImage(url: url)
        navigationController.present(viewController, animated: true)
    }

    private func showNotiSetting() {
        appCoordinator?.show(.setting(.noti))
    }
}
