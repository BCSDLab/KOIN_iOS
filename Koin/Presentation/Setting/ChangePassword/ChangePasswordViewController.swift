//
//  ChangePasswordViewController.swift
//  koin
//
//  Created by 김나훈 on 9/5/24.
//

import Combine
import UIKit

@MainActor
protocol ChangePasswordViewControllerCoordinator: AnyObject {
    func pop()
}

final class ChangePasswordViewController: UIViewController {
    
    // MARK: - Properties
    
    // Coordinator 전환 중: 로그인 경로의 탭바에서 들어온 설정 화면은 아직 coordinator 없이 비밀번호 변경 화면을 만든다. 로그인 단계에서 coordinator가 없을 때의 직접 이동 코드와 함께 제거한다.
    private weak var coordinator: ChangePasswordViewControllerCoordinator?
    private let viewModel: ChangePasswordViewModel
    private let inputSubject: PassthroughSubject<ChangePasswordViewModel.Input, Never> = .init()
    private var subscriptions: Set<AnyCancellable> = []
    
    // MARK: - UI Components
    
    private let progressTitleLabel = UILabel().then {
        $0.text = "1. 계정 인증"
        $0.font = UIFont.appFont(.pretendardMedium, size: 16)
        $0.textColor = UIColor.appColor(.new500)
    }
    
    private let progressStepLabel = UILabel().then {
        $0.text = "1 / 2"
        $0.font = UIFont.appFont(.pretendardMedium, size: 16)
        $0.textColor = UIColor.appColor(.new500)
    }
    
    private let progressView = UIProgressView().then {
        $0.trackTintColor = UIColor.appColor(.neutral300)
        $0.progressTintColor = UIColor.appColor(.new500)
        $0.layer.cornerRadius = 4
        $0.clipsToBounds = true
        $0.progress = 0.5
        $0.translatesAutoresizingMaskIntoConstraints = false
           NSLayoutConstraint.activate([
               $0.heightAnchor.constraint(equalToConstant: 3)
           ])
    }
    
    private let completeButton = UIButton().then { button in
        button.setTitle("다음", for: .normal)
        button.backgroundColor = UIColor.appColor(.neutral300)
        button.setTitleColor(UIColor.appColor(.neutral600), for: .normal)
        button.titleLabel?.font = UIFont.appFont(.pretendardMedium, size: 15)
        button.layer.cornerRadius = 8
    }
    
    private let scrollView = UIScrollView().then {
        $0.isPagingEnabled = true
        $0.isScrollEnabled = false
        $0.bounces = false
        $0.showsHorizontalScrollIndicator = false
        $0.showsVerticalScrollIndicator = false
        $0.contentInsetAdjustmentBehavior = .never
    }
    
    private let stackView = UIStackView().then {
        $0.axis = .horizontal
        $0.alignment = .fill
        $0.distribution = .fill
        $0.spacing = 0
    }
    
    private let certificationPageView = UIScrollView().then {
        $0.keyboardDismissMode = .interactive
    }
    
    private let changePasswordPageView = UIScrollView().then {
        $0.keyboardDismissMode = .interactive
    }
    
    private let certificationView = CertificationView(frame: .zero).then { view in
    }
    
    private lazy var changePasswordView = ChangePasswordView(frame: .zero, viewModel: viewModel)
    
    // MARK: - Initialization
    
    init(
        viewModel: ChangePasswordViewModel,
        coordinator: ChangePasswordViewControllerCoordinator? = nil
    ) {
        self.viewModel = viewModel
        self.coordinator = coordinator
        super.init(nibName: nil, bundle: nil)
        navigationItem.title = "비밀번호 변경"
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Life Cycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        bind()
        configureView()
        inputSubject.send(.fetchUserData)
        hideKeyboardWhenTappedAround()
        completeButton.addTarget(self, action: #selector(completeButtonTapped), for: .touchUpInside)
        certificationView.passwordTextField.delegate = self
        changePasswordView.passwordCheckTextField.delegate = self
        changePasswordView.passwordTextField.delegate = self
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        configureNavigationBar(style: .empty)
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if viewModel.currentStep == 1 {
            certificationView.passwordTextField.becomeFirstResponder()
        }
    }
    
    
    // MARK: - Bind
    
    private func bind() {
        let outputSubject = viewModel.transform(with: inputSubject.eraseToAnyPublisher())
        
        outputSubject.receive(on: DispatchQueue.main).sink { [weak self] output in
            switch output {
            case let .showToast(message, success, dismiss):
                self?.showToastMessage(config: .init(
                    intent: success ? .neutral : .negative,
                    variant: .standard,
                    message: message,
                    bottomInset: 68
                ))
                if dismiss {
                    self?.popViewController()
                }
            case let .showEmail(email):
                self?.certificationView.fillEmailText(text: email)
            case .passNextStep:
                self?.passNextStep()
            case let .showErrorMessage(message):
                self?.showErrorMessage(message: message)
            case let .updateButtonEnable(isEnable):
                self?.changeButtonEnable(isEnable: isEnable)
            }
        }.store(in: &subscriptions)
        
        certificationView.passwordEmptyCheckPublisher.sink { [weak self] isEmpty in
            self?.changeButtonEnable(isEnable: !isEmpty)
        }.store(in: &subscriptions)
    }
    
    override func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        completeButtonTapped()
        return false
    }
}

extension ChangePasswordViewController {
    
    private func changeButtonEnable(isEnable: Bool) {
        completeButton.backgroundColor = isEnable ? UIColor.appColor(.new500) : UIColor.appColor(.neutral300)
        completeButton.setTitleColor(isEnable ? UIColor.appColor(.neutral0) : UIColor.appColor(.neutral600), for: .normal)
        completeButton.isEnabled = isEnable ? true : false
    }
    
    private func showErrorMessage(message: String) {
        if viewModel.currentStep == 1 {
            certificationView.showErrorMessage(message: message)
        }
    }
    
    private func passNextStep() {
        progressTitleLabel.text = "2. 비밀번호 변경"
        progressStepLabel.text = "2 / 2"
        progressView.progress = 1.0
        completeButton.setTitle("완료", for: .normal)
        completeButton.backgroundColor = UIColor.appColor(.neutral300)
        completeButton.setTitleColor(UIColor.appColor(.neutral600), for: .normal)
        completeButton.isEnabled = false
        view.layoutIfNeeded()
        scrollView.setContentOffset(
            CGPoint(x: scrollView.bounds.width, y: 0),
            animated: true
        )
        changePasswordView.passwordTextField.becomeFirstResponder()
    }
    
    private func popViewController() {
        if let coordinator {
            coordinator.pop()
            return
        }
        navigationController?.popViewController(animated: true)
    }
    
    @objc private func completeButtonTapped() {
        switch viewModel.currentStep {
        case 1: inputSubject.send(.checkPassword(certificationView.getPasswordText()))
        default: inputSubject.send(.changePassword(changePasswordView.getPasswordText()))
        }
    }
    
}

extension ChangePasswordViewController {
    
    private func setUpLayOuts() {
        certificationPageView.addSubview(certificationView)
        changePasswordPageView.addSubview(changePasswordView)
        [certificationPageView, changePasswordPageView].forEach {
            stackView.addArrangedSubview($0)
        }
        scrollView.addSubview(stackView)
        [progressTitleLabel, progressStepLabel, progressView, scrollView, completeButton].forEach {
            view.addSubview($0)
        }
    }
    
    private func setUpConstraints() {
        progressTitleLabel.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top).offset(25)
            make.leading.equalTo(view.snp.leading).offset(24)
        }
        progressStepLabel.snp.makeConstraints { make in
            make.top.equalTo(progressTitleLabel.snp.top)
            make.trailing.equalTo(view.snp.trailing).offset(-24)
        }
        progressView.snp.makeConstraints { make in
            make.top.equalTo(progressTitleLabel.snp.bottom).offset(10)
            make.leading.equalTo(progressTitleLabel.snp.leading)
            make.trailing.equalTo(progressStepLabel.snp.trailing)
            make.height.equalTo(3)
        }
        scrollView.snp.makeConstraints { make in
            make.top.equalTo(progressView.snp.bottom).offset(28)
            make.leading.trailing.equalToSuperview()
            make.bottom.equalTo(completeButton.snp.top)
        }
        stackView.snp.makeConstraints { make in
            make.edges.equalTo(scrollView.contentLayoutGuide)
            make.height.equalTo(scrollView.frameLayoutGuide)
        }
        [certificationPageView, changePasswordPageView].forEach {
            $0.snp.makeConstraints { make in
                make.width.equalTo(scrollView.frameLayoutGuide)
            }
        }
        certificationView.snp.makeConstraints { make in
            make.top.bottom.equalTo(certificationPageView.contentLayoutGuide)
            make.leading.trailing.equalTo(certificationPageView.contentLayoutGuide).inset(24)
            make.width.equalTo(certificationPageView.frameLayoutGuide).offset(-48)
            make.height.equalTo(200)
        }
        changePasswordView.snp.makeConstraints { make in
            make.top.bottom.equalTo(changePasswordPageView.contentLayoutGuide)
            make.leading.trailing.equalTo(changePasswordPageView.contentLayoutGuide).inset(24)
            make.width.equalTo(changePasswordPageView.frameLayoutGuide).offset(-48)
            make.height.equalTo(300)
        }
        completeButton.snp.makeConstraints { make in
            make.bottom.equalTo(view.keyboardLayoutGuide.snp.top).offset(-10)
            make.leading.trailing.equalToSuperview().inset(24)
            make.height.equalTo(48)
        }
    }
    
    private func configureView() {
        setUpLayOuts()
        setUpConstraints()
        self.view.backgroundColor = .systemBackground
    }
}
