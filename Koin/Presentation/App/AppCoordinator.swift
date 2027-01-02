//
//  AppCoordinator.swift
//  koin
//
//  Created by 홍기정 on 12/23/26.
//

import Combine
import UIKit
import UniformTypeIdentifiers

enum AppDestination {
    case dining(DiningCoordinator.Route)
    case setting(SettingCoordinator.Route)
}

@MainActor
final class AppCoordinator: NSObject {
    // MARK: - Properties
    let navigationController: UINavigationController
    let factory: AppFactory & NoticeFactory & LostItemFactory = DIContainer.shared
    private lazy var homeCoordinator = HomeCoordinator(
        navigationController: navigationController,
        appCoordinator: self
    )
    private lazy var diningCoordinator = DiningCoordinator(
        navigationController: navigationController,
        appCoordinator: self
    )
    private lazy var settingCoordinator = SettingCoordinator(
        navigationController: navigationController,
        appCoordinator: self
    )
    private var subscriptions = Set<AnyCancellable>()
    private var cameraCompletion: ((UIImage?) -> Void)?
    private var isLaunching = true
    // Coordinator 전환 중: 딥링크·푸시는 아직 SceneDelegate가 화면을 직접 만든다. 앱 실행이 끝날 때까지 보관했다가 실행하고, 마지막 단계에서 DeepLinkParser로 바꾼다.
    private var pendingDeepLink: (() -> Void)?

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

    // MARK: - Destination
    func show(_ destination: AppDestination) {
        switch destination {
        case .dining(let route):
            diningCoordinator.start(route)
        case .setting(let route):
            settingCoordinator.start(route)
        }
    }

    // MARK: - DeepLink
    func handleDeepLink(_ deepLink: @escaping () -> Void) {
        if isLaunching {
            pendingDeepLink = deepLink
            return
        }
        deepLink()
    }

    // MARK: - Navigation
    func pop() {
        navigationController.popViewController(animated: true)
    }

    func dismissModal() {
        navigationController.dismiss(animated: true)
    }

    // MARK: - Image
    func showZoomedImage(url: String) {
        let viewController = ZoomedImageViewController()
        viewController.setImage(url: url)
        navigationController.present(viewController, animated: true)
    }

    // MARK: - Notice
    func showManageNoticeKeyword() {
        let viewController = factory.makeManageNoticeKeywordViewController()
        navigationController.pushViewController(viewController, animated: true)
    }

    // MARK: - LostItem
    func showLostItemKeyword() {
        let viewController = factory.makeLostItemKeywordViewController()
        navigationController.pushViewController(viewController, animated: true)
    }

    // MARK: - Camera
    func takePhoto(completion: @escaping (UIImage?) -> Void) {
        cameraCompletion = completion
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraDevice = .rear
        picker.mediaTypes = [UTType.image.identifier]
        picker.delegate = self
        topPresenter.present(picker, animated: true)
    }

    // MARK: - Launch Requirements
    func presentForceUpdate() {
        let viewController = factory.makeForceUpdateViewController()
        navigationController.present(viewController, animated: true)
    }

    func presentForceModifyUser() {
        guard navigationController.presentedViewController == nil else { return }

        let viewController = factory.makeForceModifyUserViewController(coordinator: self)
        UserDefaults.standard.set(true, forKey: "forceModal")
        navigationController.present(viewController, animated: true)
    }

    // MARK: - Server Error
    private func presentErrorViewController() {
        let presenter = topPresenter
        guard !(presenter is ErrorViewController),
              !(presenter is ForceUpdateViewController),
              !presenter.isBeingDismissed else { return }

        let errorViewController = factory.makeErrorViewController(coordinator: self)
        presenter.present(errorViewController, animated: true)
    }
}

// MARK: - ErrorViewControllerCoordinator
extension AppCoordinator: ErrorViewControllerCoordinator {
    func showHome() {
        if let sheet = navigationController.children.last(where: { $0 is KoinBottomSheetController }) as? KoinBottomSheetController,
           sheet.isActive {
            sheet.dismiss { [weak self] in
                self?.showHome()
            }
            return
        }

        isLaunching = false
        pendingDeepLink = nil
        homeCoordinator.start(
            showsBanner: false,
            checksLaunchRequirements: true
        )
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
            pendingDeepLink = nil
            presentForceUpdate()
            return
        }

        let showsForceModifyUser = needsForceModifyUser && !UserDefaults.standard.bool(forKey: "forceModal")
        let showsBanner = !showsForceModifyUser && pendingDeepLink == nil
        UIView.transition(
            with: navigationController.view,
            duration: 0.3,
            options: .transitionCrossDissolve,
            animations: {
                UIView.performWithoutAnimation {
                    self.homeCoordinator.start(
                        showsBanner: showsBanner,
                        checksLaunchRequirements: false
                    )
                    self.navigationController.view.layoutIfNeeded()
                }
            }
        ) { [weak self] _ in
            guard let self else { return }
            isLaunching = false
            let deepLink = pendingDeepLink
            pendingDeepLink = nil
            if showsForceModifyUser {
                presentForceModifyUser()
            }
            deepLink?()
        }
    }
}

// MARK: - ForceModifyUserViewControllerCoordinator
extension AppCoordinator: ForceModifyUserViewControllerCoordinator {
    func showChangeMyProfile() {
        navigationController.dismiss(animated: true) { [weak self] in
            self?.show(.setting(.changeMyProfile(.student)))
        }
    }
}

// MARK: - UIImagePickerControllerDelegate
extension AppCoordinator: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) {
        finishCamera(picker, image: info[.originalImage] as? UIImage)
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        finishCamera(picker, image: nil)
    }

    private func finishCamera(_ picker: UIImagePickerController, image: UIImage?) {
        picker.dismiss(animated: true)
        let completion = cameraCompletion
        cameraCompletion = nil
        completion?(image)
    }
}
