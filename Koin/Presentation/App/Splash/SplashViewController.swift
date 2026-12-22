//
//  SplashViewController.swift
//  koin
//
//  Created by 홍기정 on 12/23/26.
//

import Combine
import Lottie
import SnapKit
import UIKit

@MainActor
protocol SplashViewControllerCoordinator: AnyObject {
    func splashDidFinish(
        needsForceUpdate: Bool,
        needsForceModifyUser: Bool
    )
}

final class SplashViewController: UIViewController, LottieAnimationManageable {
    // MARK: - Properties
    private let viewModel: SplashViewModel
    private weak var coordinator: SplashViewControllerCoordinator?
    private let inputSubject = PassthroughSubject<SplashViewModel.Input, Never>()
    private var subscriptions = Set<AnyCancellable>()

    // MARK: - UI Components
    let lottieAnimationView = LottieAnimationView().then {
        $0.animation = LottieAnimation.named("floatingLogo")
        $0.loopMode = .loop
        $0.contentMode = .scaleAspectFit
    }

    // MARK: - Initializer
    init(
        viewModel: SplashViewModel,
        coordinator: SplashViewControllerCoordinator
    ) {
        self.viewModel = viewModel
        self.coordinator = coordinator
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        clearLottieAnimation()
    }

    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        configureView()
        setupLottie()
        bind()
        inputSubject.send(.viewDidLoad)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        startLottieAnimation()
    }

    // MARK: - Bind
    private func bind() {
        viewModel.transform(with: inputSubject.eraseToAnyPublisher())
            .receive(on: DispatchQueue.main)
            .sink { [weak self] output in
                switch output {
                case let .finished(needsForceUpdate, needsForceModifyUser):
                    self?.coordinator?.splashDidFinish(
                        needsForceUpdate: needsForceUpdate,
                        needsForceModifyUser: needsForceModifyUser
                    )
                }
            }
            .store(in: &subscriptions)
    }
}

extension SplashViewController {
    private func setUpLayOuts() {
        view.addSubview(lottieAnimationView)
    }

    private func setUpConstraints() {
        lottieAnimationView.snp.makeConstraints {
            $0.centerX.equalToSuperview()
            $0.centerY.equalToSuperview().offset(-8.76)
            $0.size.equalTo(142.3)
        }
    }

    private func configureView() {
        setUpLayOuts()
        setUpConstraints()
        view.backgroundColor = .appColor(.neutral0)
    }
}
