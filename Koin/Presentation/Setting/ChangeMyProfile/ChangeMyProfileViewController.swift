//
//  ChangeMyProfileViewController.swift
//  koin
//
//  Created by 김나훈 on 9/6/24.
//

import Combine
import UIKit

@MainActor
protocol ChangeMyProfileViewControllerCoordinator: AnyObject {
    func showRevokeModal(onRevokeButtonTapped: @escaping () -> Void)
    func pop()
}

final class ChangeMyProfileViewController: UIViewController {
    
    enum UserType {
        case student
        case general
    }
    
    // Coordinator 전환 중: 로그인 경로(탭바의 설정 화면, 로그인 화면, 필수 정보 안내 화면)에서는 아직 coordinator 없이 만들어진다. 로그인 단계에서 coordinator가 없을 때의 직접 이동 코드와 함께 제거한다.
    private weak var coordinator: ChangeMyProfileViewControllerCoordinator?
    private let viewModel: ChangeMyProfileViewModel
    private let inputSubject: PassthroughSubject<ChangeMyProfileViewModel.Input, Never> = .init()
    private var subscriptions: Set<AnyCancellable> = []
    private var timer: AnyCancellable?
    private let verificationTimer = VerificationTimer()
    private var sendPolicy = VerificationSendPolicy()
    private var isVerifyingCode = false
    private var sendRequestedAt: Date?
    private var rejectedPhoneNumber: String?
    private let userType: UserType
    
    // MARK: - UI Components
    
    private let scrollView = UIScrollView().then { scrollView in
    }
    
    private lazy var deptButton = RecruitDropdownTriggerButton(placeholder: "선택된 전공이 없습니다.").then {
        $0.isHidden = userType == .general
        $0.layer.applySketchShadow(color: .appColor(.neutral800), alpha: 0.06, x: 0, y: 1, blur: 9, spread: 0)
    }
    
    private lazy var deptDropdownContentView = RecruitProfilePostDepartmentDropdownView { [weak self] department in
        self?.selectDept(department)
    }
    
    private let primaryInfoLabel = InsetLabel(top: 0, left: 24, bottom: 0, right: 0).then {
        $0.text = "기본정보"
        $0.backgroundColor = UIColor.appColor(.neutral50)
        $0.font = UIFont.appFont(.pretendardMedium, size: 14)
        $0.textColor = UIColor.appColor(.neutral600)
    }
    
    private let idTitleLabel = UILabel().then {
        $0.text = "아이디"
    }
    
    private let idTextField = DefaultTextField(placeholder: "", placeholderColor: UIColor.appColor(.neutral400), font: UIFont.appFont(.pretendardRegular, size: 14)).then {
        $0.isUserInteractionEnabled = false
        $0.keyboardType = .alphabet
    }
    
    private let nameTitleLabel = UILabel().then {
        $0.text = "이름"
    }
    
    private let nameTextField = DefaultTextField(placeholder: "", placeholderColor: UIColor.appColor(.neutral400), font: UIFont.appFont(.pretendardRegular, size: 14))
    
    private let nicknameTitleLabel = UILabel().then {
        $0.text = "닉네임(선택)"
    }
    
    private let nicknameTextField = DefaultTextField(placeholder: "", placeholderColor: UIColor.appColor(.neutral400), font: UIFont.appFont(.pretendardRegular, size: 14))
    
    private let nicknameStateView = StateView().then {
        $0.isHidden = true
    }
    
    private let nicknameCheckButton = StateButton(title: "중복 확인").then {
        $0.setState(state: .unusable)
    }
    
    private let phoneTitleLabel = UILabel().then {
        $0.text = "휴대전화"
    }
    
    private let phoneTextField = DefaultTextField(placeholder: "", placeholderColor: UIColor.appColor(.neutral400), font: UIFont.appFont(.pretendardRegular, size: 14)).then {
        $0.keyboardType = .numberPad
    }
    
    private let sendButton = StateButton(title: "인증번호 발송").then {
        $0.setState(state: .unusable)
    }
    
    private let phoneStateView = StateView().then {
        $0.isHidden = true
    }
    
    private let certNumberTextField = DefaultTextField(placeholder: "인증번호를 입력해주세요.", placeholderColor: UIColor.appColor(.neutral400), font: UIFont.appFont(.pretendardRegular, size: 14)).then {
        $0.isHidden = true
        $0.keyboardType = .numberPad
    }
    
    private let remainTimeLabel = UILabel().then {
        $0.isHidden = true
    }
    
    private let certNumberCheckButton = StateButton(title: "인증번호 확인").then {
        $0.setState(state: .unusable)
        $0.isHidden = true
    }

    private let certNumberLoadingIndicator = UIActivityIndicatorView(style: .medium).then {
        $0.color = .white
        $0.hidesWhenStopped = true
    }
    
    private let helpLabel = UILabel().then {
        $0.text = "인증번호 발송이 안 되시나요?"
        $0.isHidden = true
    }
    
    private let inquryButton = UIButton().then {
        $0.setTitle("문의하기", for: .normal)
        $0.isHidden = true
    }
    
    private let certNumberStateView = StateView().then {
        $0.isHidden = true
    }
    
    private let emailTitleLabel = UILabel().then {
        $0.text = "이메일"
    }
    
    private let emailTextField = DefaultTextField(placeholder: "", placeholderColor: UIColor.appColor(.neutral400), font: UIFont.appFont(.pretendardRegular, size: 14)).then {
        $0.keyboardType = .alphabet
    }
    
    private lazy var emailTextLabel = UILabel().then {
        $0.text = "@koreatech.ac.kr"
        $0.isHidden = userType == .general ? true : false
    }
    
    private lazy var studentInfoLabel = InsetLabel(top: 0, left: 24, bottom: 0, right: 0).then {
        $0.text = "학생정보"
        $0.backgroundColor = UIColor.appColor(.neutral50)
        $0.font = UIFont.appFont(.pretendardMedium, size: 14)
        $0.textColor = UIColor.appColor(.neutral600)
        $0.isHidden = userType == .general ? true : false
    }
    
    private lazy var studentNumberTitleLabel = UILabel().then {
        $0.text = "학번"
        $0.isHidden = userType == .general ? true : false
    }
    
    private lazy var studentNumberTextField = DefaultTextField(placeholder: "", placeholderColor: UIColor.appColor(.neutral400), font: UIFont.appFont(.pretendardRegular, size: 14)).then {
        $0.isHidden = userType == .general ? true : false
        $0.keyboardType = .numberPad
    }
    
    private lazy var majorTitleLabel = UILabel().then {
        $0.text = "전공"
        $0.isHidden = userType == .general ? true : false
    }
    
    private let genderTitleLabel = UILabel().then {
        $0.text = "성별"
    }
    
    private let maleButton: UIButton = {
        let button = UIButton()
        var config = UIButton.Configuration.plain()
        config.baseBackgroundColor = .systemBackground
        config.imagePadding = 4
        config.imagePlacement = .trailing
        config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 0)
        config.baseForegroundColor = UIColor.appColor(.neutral600)
        button.configuration = config
        button.contentHorizontalAlignment = .leading
        button.configurationUpdateHandler = { button in
            var updatedConfig = button.configuration ?? UIButton.Configuration.plain()
            let isSelected = button.isSelected
            updatedConfig.image = isSelected
            ? UIImage.appImage(asset: .circleCheckedPrimary500)?.withTintColor(.appColor(.new500))
            : UIImage.appImage(asset: .circlePrimary500)?.withTintColor(.appColor(.new500))
            var text = AttributedString("남성")
            text.font = UIFont.appFont(.pretendardRegular, size: 12)
            updatedConfig.attributedTitle = text
            button.configuration = updatedConfig
        }
        return button
    }()
    
    private let femaleButton: UIButton = {
        let button = UIButton()
        var config = UIButton.Configuration.plain()
        config.baseBackgroundColor = .systemBackground
        config.imagePadding = 4
        config.imagePlacement = .trailing
        config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 0)
        config.baseForegroundColor = UIColor.appColor(.neutral600)
        button.configuration = config
        button.contentHorizontalAlignment = .leading
        button.configurationUpdateHandler = { button in
            var updatedConfig = button.configuration ?? UIButton.Configuration.plain()
            let isSelected = button.isSelected
            updatedConfig.image = isSelected
            ? UIImage.appImage(asset: .circleCheckedPrimary500)?.withTintColor(.appColor(.new500))
            : UIImage.appImage(asset: .circlePrimary500)?.withTintColor(.appColor(.new500))
            var text = AttributedString("여성")
            text.font = UIFont.appFont(.pretendardRegular, size: 12)
            updatedConfig.attributedTitle = text
            button.configuration = updatedConfig
        }
        return button
    }()
    
    private let saveButton = StateButton(font: UIFont.appFont(.pretendardMedium, size: 15)).then {
        $0.setTitle("저장", for: .normal)
        $0.setState(state: .unusable)
        $0.layer.cornerRadius = 8
    }
    
    // MARK: - Initialization
    
    init(
        viewModel: ChangeMyProfileViewModel,
        userType: UserType,
        coordinator: ChangeMyProfileViewControllerCoordinator? = nil
    ) {
        self.viewModel = viewModel
        self.userType = userType
        self.coordinator = coordinator
        super.init(nibName: nil, bundle: nil)
        navigationItem.title = "내 프로필"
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
        viewModel.fetchUserData()
        viewModel.fetchDeptList()
        sendButton.addTarget(self, action: #selector(sendButtonTapped), for: .touchUpInside)
        deptButton.addTarget(self, action: #selector(deptButtonTapped), for: .touchUpInside)
        saveButton.addTarget(self, action: #selector(saveButtonTapped), for: .touchUpInside)
        maleButton.addTarget(self, action: #selector(genderButtonTapped), for: .touchUpInside)
        femaleButton.addTarget(self, action: #selector(genderButtonTapped), for: .touchUpInside)
        nicknameCheckButton.addTarget(self, action: #selector(nicknameCheckButtonTapped), for: .touchUpInside)
        inquryButton.addTarget(self, action: #selector(inquryButtonTapped), for: .touchUpInside)
        certNumberCheckButton.addTarget(self, action: #selector(certNumberCheckButtonTapped), for: .touchUpInside)
        
        nicknameTextField.addTarget(self, action: #selector(nicknameTextFieldDidChange(textField:)), for: .editingChanged)
        phoneTextField.addTarget(self, action: #selector(phoneNumberTextFieldDidChange(textField:)), for: .editingChanged)
        certNumberTextField.addTarget(self, action: #selector(certNumberTextFieldDidChange), for: .editingChanged)
        nameTextField.addTarget(self, action: #selector(nameTextFieldDidChange), for: .editingChanged)
        emailTextField.addTarget(self, action: #selector(emailTextFieldDidChange), for: .editingChanged)
        studentNumberTextField.addTarget(self, action: #selector(studentNumberTextFieldDidChange), for: .editingChanged)
        hideKeyboardWhenTappedAround()
        [nameTextField, nicknameTextField, phoneTextField, studentNumberTextField].forEach {
            $0.delegate = self
        }
        setupNavigationBar()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        configureNavigationBar(style: .empty)
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        setUpTextFieldUnderline()
    }
    private func setupNavigationBar() {
        let button = UIButton()
        button.setTitle("회원탈퇴", for: .normal)
        button.setTitleColor(UIColor.appColor(.neutral800), for: .normal)
        button.titleLabel?.font = UIFont.appFont(.pretendardMedium, size: 12)
        button.addTarget(self, action: #selector(revokeButtonTapped), for: .touchUpInside)
        let barButtonItem = UIBarButtonItem(customView: button)
        navigationItem.rightBarButtonItem = barButtonItem
    }
    // MARK: - Bind
    
    private func bind() {
        viewModel.nicknameMessagePublisher.receive(on: DispatchQueue.main).sink { [weak self] response in
            self?.nicknameStateView.isHidden = false
            self?.nicknameStateView.setState(state: response.1 ? .success : .warning, message: response.0)
        }.store(in: &subscriptions)
        
        viewModel.phoneNumberMessagePublisher.receive(on: DispatchQueue.main).sink { [weak self] response in
            guard let self = self else { return }
            let certificationError = CertificationError(message: response.0)
            if certificationError.blocksResend {
                sendPolicy.blockByDailyLimit()
            }
            phoneStateView.isHidden = false
            phoneStateView.setState(state: certificationError.blocksResend ? .dangerous : .warning, message: response.0)
            unlockSendVerification()
        }.store(in: &subscriptions)

        viewModel.checkDuplicatedPhoneNumberFailurePublisher.receive(on: DispatchQueue.main).sink { [weak self] response in
            guard let self = self else { return }
            if CertificationError.rejectsPhoneNumber(statusCode: response.0) {
                rejectedPhoneNumber = phoneTextField.text
            }
            phoneStateView.isHidden = false
            phoneStateView.setState(state: .warning, message: response.1)
            unlockSendVerification()
        }.store(in: &subscriptions)

        viewModel.sendVerificationCodeSuccessPublisher.receive(on: DispatchQueue.main).sink { [weak self] response in
            self?.handleSendVerificationCodeSuccess(response: response)
        }.store(in: &subscriptions)
        
        viewModel.certNumberMessagePublisher.receive(on: DispatchQueue.main).sink { [weak self] response in
            guard let self = self, isVerifyingCode else { return }
            updateVerifyingState(false)
            certNumberStateView.isHidden = false
            certNumberStateView.setState(state: response.1 ? .success : .warning, message: response.0)
            if response.1 {
                timer?.cancel()
                timer = nil
                remainTimeLabel.isHidden = true
                view.endEditing(true)
                certNumberTextField.isUserInteractionEnabled = false
                certNumberCheckButton.setState(state: .unusable)
            }
        }.store(in: &subscriptions)

        viewModel.checkVerificationCodeFailurePublisher.receive(on: DispatchQueue.main).sink { [weak self] response in
            guard let self = self, isVerifyingCode else { return }
            handleCheckVerificationCodeFailure(statusCode: response.0, message: response.1)
        }.store(in: &subscriptions)
        
        viewModel.$isFormValid.receive(on: DispatchQueue.main).dropFirst().sink { [weak self] isValid in
            self?.saveButton.setState(state: isValid ? .usable : .unusable)
            if isValid {
                self?.saveButton.setTitle("저장", for: .normal)
            }
        }.store(in: &subscriptions)
        
        let outputSubject = viewModel.transform(with: inputSubject.eraseToAnyPublisher())
        outputSubject.receive(on: DispatchQueue.main).sink { [weak self] output in
            guard let strongSelf = self else { return }
            switch output {
            case let .showToast(message, success, request):
                switch request {
                case .nickname: break
                case .save:
                    if success {
                        self?.popViewController()
                        self?.inputSubject.send(.logEvent(EventParameter.EventLabel.Account.editProfileProfileEditConfirmClick, "정보수정 완료"))
                    }
                    else {
                        self?.inputSubject.send(.logEvent(EventParameter.EventLabel.Account.editProfileProfileEditConfirmClick, "정보수정 실패"))
                    }
                }
                self?.showToast(message: message, success: true)
            case let .showToastMessage(message, success):
                self?.showToast(message: message, success: success)
                self?.popViewController()
            case let .showProfile(profile):
                self?.showProfile(profile)
            case let .showDeptDropDownList(deptList):
                strongSelf.deptDropdownContentView.configure(departments: deptList)
            }
        }.store(in: &subscriptions)
        
    }
    private func startTimer() {
        guard let sentAt = sendPolicy.lastSentAt else { return }

        timer?.cancel()
        remainTimeLabel.text = verificationTimer.formattedRemainingTime(at: Date(), sentAt: sentAt)

        timer = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] now in
                guard let self = self else { return }
                if !self.verificationTimer.isExpired(at: now, sentAt: sentAt) {
                    self.remainTimeLabel.text = self.verificationTimer.formattedRemainingTime(at: now, sentAt: sentAt)
                } else {
                    self.endVerificationSession()
                    self.certNumberStateView.setState(state: .warning, message: "유효시간이 지났습니다. 인증번호를 재발송 해주세요.")
                    self.certNumberStateView.isHidden = false
                }
            }
    }

    private func handleSendVerificationCodeSuccess(response: SendVerificationCodeDto) {
        sendPolicy.markSent(at: sendRequestedAt ?? Date())
        startTimer()

        phoneStateView.isHidden = false
        phoneStateView.setVerificationSentState(remainingCount: response.remainingCount, totalCount: response.totalCount)
        certNumberStateView.isHidden = true
        certNumberTextField.text = ""
        [certNumberTextField, remainTimeLabel, helpLabel, inquryButton, certNumberCheckButton].forEach {
            $0.isHidden = false
        }
        updateVerificationInputState()
        emailTitleLabel.snp.remakeConstraints { [weak self] make in
            guard let self = self else { return }
            make.top.equalTo(helpLabel.snp.bottom).offset(32)
            make.leading.equalTo(view.snp.leading).offset(24)
        }
    }

    private func handleCheckVerificationCodeFailure(statusCode: Int?, message: String) {
        sendPolicy.recordVerifyFailure(statusCode: statusCode)

        updateVerifyingState(false)

        if !sendPolicy.hasRemainingVerifyAttempts {
            endVerificationSession()
        }

        certNumberStateView.isHidden = false
        certNumberStateView.setState(state: .warning, message: sendPolicy.verifyFailureMessage(statusCode: statusCode, serverMessage: message))
    }

    private func updateSendButtonState() {
        let phoneNumber = phoneTextField.text ?? ""
        let canSend = phoneNumber != viewModel.userData?.phoneNumber
            && phoneNumber != rejectedPhoneNumber
            && PhoneNumberInput.isComplete(phoneNumber)
            && sendPolicy.canSend(at: Date())
        sendButton.setState(state: canSend ? .usable : .unusable)
    }

    private func unlockSendVerification() {
        phoneTextField.isUserInteractionEnabled = true
        updateSendButtonState()
    }

    private func updateVerificationInputState() {
        let canVerify = sendPolicy.canVerify(at: Date())

        if !canVerify {
            certNumberTextField.resignFirstResponder()
        }
        certNumberTextField.isUserInteractionEnabled = canVerify
        let isReady = canVerify && !isVerifyingCode && VerificationCodeInput.isReadyToConfirm(certNumberTextField.text ?? "")
        certNumberCheckButton.setState(state: isReady ? .usable : .unusable)
    }

    private func updateVerifyingState(_ isVerifying: Bool) {
        isVerifyingCode = isVerifying
        certNumberCheckButton.setTitle(isVerifying ? nil : "인증번호 확인", for: .normal)
        if isVerifying {
            certNumberLoadingIndicator.startAnimating()
        } else {
            certNumberLoadingIndicator.stopAnimating()
        }
        updateVerificationInputState()
    }

    private func endVerificationSession() {
        timer?.cancel()
        timer = nil
        remainTimeLabel.text = "00:00"
        if isVerifyingCode {
            viewModel.cancelCheckVerificationCode()
            updateVerifyingState(false)
        }
        unlockSendVerification()
        updateVerificationInputState()
    }
}

extension ChangeMyProfileViewController {
    @objc private func revokeButtonTapped() {
        if let coordinator {
            coordinator.showRevokeModal(onRevokeButtonTapped: viewModel.revoke)
            return
        }
        let revokeModalViewController = RevokeModalViewController { [weak self] in
            self?.viewModel.revoke()
        }
        present(revokeModalViewController, animated: true, completion: nil)
    }
    private func popViewController() {
        if let coordinator {
            coordinator.pop()
            return
        }
        navigationController?.popViewController(animated: true)
    }
    @objc private func inquryButtonTapped() {
        if let url = URL(string:
                            "https://docs.google.com/forms/d/e/1FAIpQLSeRGc4IIHrsTqZsDLeX__lZ7A-acuioRbABZZFBDY9eMsMTxQ/viewform?usp=sf_link") {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
    }
    @objc private func sendButtonTapped() {
        guard let phoneNumber = phoneTextField.text,
              PhoneNumberInput.isComplete(phoneNumber),
              sendPolicy.canSend(at: Date()) else { return }

        timer?.cancel()
        sendRequestedAt = Date()
        phoneTextField.resignFirstResponder()
        phoneTextField.isUserInteractionEnabled = false
        sendButton.setState(state: .unusable)
        viewModel.checkDuplicatedPhoneNumberAndSendVerificationCode(phoneNumber: phoneNumber)
    }
    
    @objc private func nicknameCheckButtonTapped(_ sender: UIButton) {
        viewModel.checkDuplicatedNickname(nickname: nicknameTextField.text ?? "")
    }
    
    @objc private func certNumberCheckButtonTapped() {
        guard !isVerifyingCode else { return }

        updateVerifyingState(true)
        viewModel.checkVerificationCode(phoneNumber: phoneTextField.text ?? "", code: certNumberTextField.text ?? "")
    }
    
    @objc private func phoneNumberTextFieldDidChange(textField: UITextField) {
        textField.text = PhoneNumberInput.acceptedDigits(from: textField.text ?? "")
        if textField.text == viewModel.userData?.phoneNumber {
            viewModel.phoneNumberSuccess = true
            saveButton.setTitle("저장", for: .normal)
            sendButton.setState(state: .unusable)
            return
        }
        saveButton.setState(state: .unusable)
        saveButton.setTitle("휴대전화 인증을 해주세요.", for: .normal)
        viewModel.phoneNumberSuccess = false
        updateSendButtonState()
    }
    
    @objc private func nicknameTextFieldDidChange(textField: UITextField) {
        if textField.text == viewModel.userData?.nickname {
            viewModel.nicknameSuccess = true
            saveButton.setTitle("저장", for: .normal)
            nicknameCheckButton.setState(state: .unusable)
            return
        }
        saveButton.setState(state: .unusable)
        saveButton.setTitle("닉네임 중복확인을 해주세요.", for: .normal)
        viewModel.nicknameSuccess = false
        if textField.text == "" { nicknameCheckButton.setState(state: .unusable) }
        else {
            nicknameCheckButton.setState(state: textField.text ?? "" == viewModel.userData?.nickname ?? "" ? .unusable : .usable)
        }
    }
    @objc private func certNumberTextFieldDidChange(textField: UITextField) {
        textField.text = VerificationCodeInput.acceptedDigits(from: textField.text ?? "")
        updateVerificationInputState()
    }
    @objc private func studentNumberTextFieldDidChange(textField: UITextField) {
        viewModel.modifyUserData?.studentNumber = textField.text?.isEmpty == true ? nil : textField.text
    }
    @objc private func nameTextFieldDidChange(textField: UITextField) {
        viewModel.modifyUserData?.name = textField.text?.isEmpty == true ? nil : textField.text
    }
    @objc private func emailTextFieldDidChange(textField: UITextField) {
        if let text = textField.text, !text.isEmpty {
            if userType == .general {
                viewModel.modifyUserData?.email = text
            } else {
                viewModel.modifyUserData?.email = "\(text)@koreatech.ac.kr"
            }
        } else {
            viewModel.modifyUserData?.email = nil
        }
        
    }
    
    @objc private func genderButtonTapped(sender: UIButton) {
        let selectedButton: UIButton
        let unselectedButton: UIButton
        switch sender {
        case maleButton:
            selectedButton = maleButton
            unselectedButton = femaleButton
        default:
            selectedButton = femaleButton
            unselectedButton = maleButton
        }
        selectedButton.isSelected = true
        unselectedButton.isSelected = false
        viewModel.modifyUserData?.gender = selectedButton == maleButton ? 0 : 1
    }
    
    @objc private func deptButtonTapped() {
        presentDropdown(
            anchor: deptButton,
            content: deptDropdownContentView,
            configuration: .init(direction: .down(spacing: 12), shadow: .shadow2)
        )
    }
    
    @objc private func saveButtonTapped() {
        let userInfo = UserPutRequest(gender: viewModel.modifyUserData?.gender, identity: 0, isGraduated: false, major: viewModel.modifyUserData?.major, name: viewModel.modifyUserData?.name, nickname: viewModel.modifyUserData?.nickname, phoneNumber: viewModel.modifyUserData?.phoneNumber, studentNumber: viewModel.modifyUserData?.studentNumber, email: viewModel.modifyUserData?.email)
        inputSubject.send(.modifyProfile(userInfo))
    }
    
    private func showProfile(_ profile: UserDto) {
        idTextField.text = profile.loginId
        nameTextField.text = profile.name
        nicknameTextField.text = profile.nickname
        phoneTextField.text = profile.phoneNumber
        studentNumberTextField.text = profile.studentNumber
        emailTextField.text = (profile.email ?? "").replacingOccurrences(of: "@koreatech.ac.kr", with: "", options: [.backwards, .anchored])
        deptButton.configure(text: profile.major)
        if let genderIntValue = profile.gender {
            if genderIntValue == 0 {
                maleButton.isSelected = true
            } else {
                femaleButton.isSelected = true
            }
        }
    }
    
    private func selectDept(_ dept: String) {
        viewModel.modifyUserData?.major = dept
        deptButton.configure(text: dept)
    }
    
}


extension ChangeMyProfileViewController {
    
    private func setUpLayOuts() {
        view.addSubview(scrollView)
        view.addSubview(saveButton)
        [primaryInfoLabel, idTitleLabel, idTextField, nameTitleLabel, nameTextField, nicknameTitleLabel, nicknameTextField, phoneTitleLabel, phoneTextField, studentInfoLabel, studentNumberTitleLabel, studentNumberTextField, majorTitleLabel, deptButton, genderTitleLabel, maleButton, femaleButton, nicknameCheckButton , emailTitleLabel, emailTextField, emailTextLabel, sendButton, nicknameStateView, phoneStateView, certNumberStateView, certNumberTextField, remainTimeLabel, certNumberCheckButton, helpLabel, inquryButton].forEach {
            scrollView.addSubview($0)
        }
        certNumberCheckButton.addSubview(certNumberLoadingIndicator)
    }
    
    private func setUpConstraints() {
        scrollView.snp.makeConstraints { make in
            make.top.leading.trailing.equalToSuperview()
            make.bottom.lessThanOrEqualTo(saveButton.snp.top)
            make.bottom.lessThanOrEqualTo(view.keyboardLayoutGuide.snp.top)
            make.bottom.equalTo(saveButton.snp.top).priority(.high)
        }
        primaryInfoLabel.snp.makeConstraints { make in
            make.top.equalTo(scrollView.snp.top)
            make.leading.trailing.equalToSuperview()
            make.width.equalTo(view.snp.width)
            make.height.equalTo(38)
        }
        idTitleLabel.snp.makeConstraints { make in
            make.top.equalTo(primaryInfoLabel.snp.bottom).offset(5)
            make.leading.equalTo(view.snp.leading).offset(24)
        }
        idTextField.snp.makeConstraints { make in
            make.top.equalTo(idTitleLabel.snp.bottom).offset(8)
            make.leading.equalTo(view.snp.leading).offset(24)
            make.trailing.equalTo(view.snp.trailing).offset(-24)
            make.height.equalTo(32)
        }
        nameTitleLabel.snp.makeConstraints { make in
            make.top.equalTo(idTextField.snp.bottom).offset(32)
            make.leading.equalTo(view.snp.leading).offset(24)
        }
        nameTextField.snp.makeConstraints { make in
            make.top.equalTo(nameTitleLabel.snp.bottom).offset(8)
            make.leading.equalTo(view.snp.leading).offset(24)
            make.trailing.equalTo(view.snp.trailing).offset(-24)
            make.height.equalTo(32)
        }
        nicknameTitleLabel.snp.makeConstraints { make in
            make.top.equalTo(nameTextField.snp.bottom).offset(32)
            make.leading.equalTo(nameTitleLabel.snp.leading)
        }
        nicknameTextField.snp.makeConstraints { make in
            make.top.equalTo(nicknameTitleLabel.snp.bottom).offset(8)
            make.leading.equalTo(view.snp.leading).offset(24)
            make.trailing.equalTo(nicknameCheckButton.snp.leading).offset(-12)
            make.height.equalTo(32)
        }
        nicknameStateView.snp.makeConstraints {
            $0.top.equalTo(nicknameTextField.snp.bottom).offset(5)
            $0.leading.equalTo(certNumberStateView)
            $0.height.equalTo(19)
        }
        nicknameCheckButton.snp.makeConstraints { make in
            make.top.equalTo(nicknameTitleLabel.snp.bottom).offset(8)
            make.trailing.equalTo(view.snp.trailing).offset(-24)
            make.width.equalTo(85)
            make.height.equalTo(32)
        }
        phoneTitleLabel.snp.makeConstraints { make in
            make.top.equalTo(nicknameTextField.snp.bottom).offset(32)
            make.leading.equalTo(nameTitleLabel.snp.leading)
        }
        phoneTextField.snp.makeConstraints { make in
            make.top.equalTo(phoneTitleLabel.snp.bottom).offset(8)
            make.leading.equalTo(view.snp.leading).offset(24)
            make.trailing.equalTo(nicknameTextField)
            make.height.equalTo(32)
        }
        phoneStateView.snp.makeConstraints {
            $0.top.equalTo(phoneTextField.snp.bottom).offset(5)
            $0.leading.equalTo(certNumberStateView)
            $0.height.equalTo(19)
        }
        certNumberTextField.snp.makeConstraints {
            $0.top.equalTo(phoneStateView.snp.bottom).offset(5)
            $0.leading.equalTo(phoneTextField)
            $0.trailing.equalTo(nicknameTextField)
            $0.height.equalTo(32)
        }
        remainTimeLabel.snp.makeConstraints {
            $0.centerY.equalTo(certNumberTextField)
            $0.trailing.equalTo(certNumberTextField.snp.trailing).offset(-4)
        }
        certNumberCheckButton.snp.makeConstraints {
            $0.top.equalTo(certNumberTextField)
            $0.trailing.equalTo(view.snp.trailing).offset(-24)
            $0.width.equalTo(85)
            $0.height.equalTo(32)
        }
        certNumberLoadingIndicator.snp.makeConstraints {
            $0.center.equalToSuperview()
        }
        helpLabel.snp.makeConstraints {
            $0.top.equalTo(certNumberTextField.snp.bottom).offset(5)
            $0.leading.equalTo(certNumberTextField)
        }
        inquryButton.snp.makeConstraints {
            $0.centerY.equalTo(helpLabel)
            $0.leading.equalTo(helpLabel.snp.trailing).offset(8)
            $0.width.equalTo(50)
            $0.height.equalTo(19)
        }
        certNumberStateView.snp.makeConstraints {
            $0.top.equalTo(helpLabel.snp.bottom).offset(5)
            $0.leading.equalTo(phoneTitleLabel)
            $0.height.equalTo(19)
        }
        sendButton.snp.makeConstraints { make in
            make.centerY.equalTo(phoneTextField)
            make.trailing.equalTo(nicknameCheckButton)
            make.size.equalTo(nicknameCheckButton)
        }
        emailTitleLabel.snp.makeConstraints { make in
            make.top.equalTo(phoneTextField.snp.bottom).offset(32)
            make.leading.equalTo(view.snp.leading).offset(24)
        }
        emailTextField.snp.makeConstraints { make in
            make.top.equalTo(emailTitleLabel.snp.bottom).offset(8)
            make.leading.equalTo(view.snp.leading).offset(24)
            make.trailing.equalTo(userType == .general ? idTextField : view.snp.centerX)
            make.height.equalTo(32)
        }
        emailTextLabel.snp.makeConstraints { make in
            make.centerY.equalTo(emailTextField)
            make.leading.equalTo(emailTextField.snp.trailing).offset(8)
        }
        genderTitleLabel.snp.makeConstraints { make in
            make.top.equalTo(emailTextField.snp.bottom).offset(30)
            make.leading.equalTo(nameTitleLabel.snp.leading)
        }
        maleButton.snp.makeConstraints { make in
            make.top.equalTo(genderTitleLabel.snp.bottom).offset(16)
            make.leading.equalTo(view.snp.leading).offset(24)
            make.width.equalTo(100)
            make.height.equalTo(46)
        }
        femaleButton.snp.makeConstraints { make in
            make.top.equalTo(genderTitleLabel.snp.bottom).offset(16)
            make.leading.equalTo(maleButton.snp.trailing).offset(18.5)
            make.width.equalTo(100)
            make.height.equalTo(46)
        }
        studentInfoLabel.snp.makeConstraints { make in
            make.top.equalTo(maleButton.snp.bottom).offset(32)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(38)
        }
        studentNumberTitleLabel.snp.makeConstraints { make in
            make.top.equalTo(studentInfoLabel.snp.bottom).offset(8)
            make.leading.equalTo(nameTitleLabel.snp.leading)
        }
        studentNumberTextField.snp.makeConstraints { make in
            make.top.equalTo(studentNumberTitleLabel.snp.bottom).offset(8)
            make.leading.equalTo(view.snp.leading).offset(24)
            make.trailing.equalTo(view.snp.trailing).offset(-24)
            make.height.equalTo(32)
        }
        majorTitleLabel.snp.makeConstraints { make in
            make.top.equalTo(studentNumberTextField.snp.bottom).offset(32)
            make.leading.equalTo(nameTitleLabel.snp.leading)
        }
        deptButton.snp.makeConstraints { make in
            make.top.equalTo(majorTitleLabel.snp.bottom).offset(8)
            make.leading.equalTo(nameTitleLabel.snp.leading)
            make.trailing.equalTo(studentNumberTextField)
            make.height.equalTo(40)
            make.bottom.equalTo(scrollView.snp.bottom).offset(-32)
        }
        saveButton.snp.makeConstraints { make in
            make.leading.equalTo(view.snp.leading).offset(24)
            make.trailing.equalTo(view.snp.trailing).offset(-24)
            make.height.equalTo(48)
            make.bottom.equalTo(view.safeAreaLayoutGuide.snp.bottom).offset(-10)
        }
    }
    
    private func setUpLabels() {
        [idTitleLabel, nameTitleLabel, nicknameTitleLabel, phoneTitleLabel, studentNumberTitleLabel, majorTitleLabel, emailTitleLabel].forEach {
            $0.font = UIFont.appFont(.pretendardRegular, size: 16)
            $0.textColor = UIColor.appColor(.neutral600)
        }
        remainTimeLabel.font = UIFont.appFont(.pretendardMedium, size: 14)
        remainTimeLabel.textColor = UIColor.appColor(.neutral500)
        helpLabel.font = UIFont.appFont(.pretendardRegular, size: 12)
        helpLabel.textColor = UIColor.appColor(.neutral500)
        inquryButton.titleLabel?.font = UIFont.appFont(.pretendardRegular, size: 12)
        inquryButton.setTitleColor(UIColor.appColor(.new500), for: .normal)
        emailTextLabel.font = UIFont.appFont(.pretendardRegular, size: 14)
        emailTextLabel.textColor = .black
    }
    
    private func setUpTextFieldUnderline() {
        [nameTextField, nicknameTextField, phoneTextField, studentNumberTextField, emailTextField, idTextField, certNumberTextField].forEach {
            $0.setUnderline(color: .appColor(.neutral300), thickness: 1, leftPadding: 0, rightPadding: 0)
        }
    }
    private func configureView() {
        setUpLayOuts()
        setUpConstraints()
        setUpLabels()
        self.view.backgroundColor = .systemBackground
    }
}
