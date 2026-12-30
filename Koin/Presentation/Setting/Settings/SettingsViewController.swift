//
//  SettingsViewController.swift
//  koin
//
//  Created by 김나훈 on 9/5/24.
//

import Combine
import UIKit

@MainActor
protocol SettingsViewControllerCoordinator: AnyObject {
    func showChangeMyProfile(userType: ChangeMyProfileViewController.UserType)
    func showChangePassword()
    func showNotiSetting()
    func showPolicy(policyType: PolicyType)
}

final class SettingsViewController: UIViewController {
    
    // MARK: - Properties
    // Coordinator 전환 중: 로그인 경로의 탭바에서 들어온 설정 화면은 아직 coordinator 없이 만들어진다. 로그인 단계에서 coordinator가 없을 때의 직접 이동 코드와 함께 제거한다.
    private weak var coordinator: SettingsViewControllerCoordinator?
    private let viewModel: SettingsViewModel
    private let inputSubject: PassthroughSubject<SettingsViewModel.Input, Never> = .init()
    private var subscriptions: Set<AnyCancellable> = []
    
    // MARK: - UI Components
    
    private let generalLabel = InsetLabel(top: 0, left: 24, bottom: 0, right: 0).then {
        $0.text = "일반"
        $0.font = UIFont.appFont(.pretendardMedium, size: 14)
        $0.textColor = UIColor.appColor(.neutral600)
        $0.backgroundColor = UIColor.appColor(.neutral50)
    }
    
    private let profileButton = UIButton().then { label in
    }
    
    private let changePasswordButton = UIButton().then { button in
    }
    
    private let notiButton = UIButton().then { button in
    }
    
    private let serviceLabel = InsetLabel(top: 0, left: 24, bottom: 0, right: 0).then {
        $0.text = "서비스"
        $0.font = UIFont.appFont(.pretendardMedium, size: 14)
        $0.textColor = UIColor.appColor(.neutral600)
        $0.backgroundColor = UIColor.appColor(.neutral50)
    }
    
    private let personalPolicyButton = UIButton().then { button in
    }
    
    private let koinPolicyButton = UIButton().then { button in
    }
    
    private let licenceButton = UIButton().then { button in
    }
    
    private let versionLabel = InsetLabel(top: 0, left: 24, bottom: 0, right:0).then {
        $0.text = "앱 버전"
        $0.font = UIFont.appFont(.pretendardRegular, size: 16)
        $0.textColor = UIColor.appColor(.neutral800)
    }
    
    private let nowVersionLabel = UILabel().then {
        $0.font = UIFont.appFont(.pretendardRegular, size: 14)
        $0.textColor = UIColor.appColor(.neutral800)
    }
    
    private let recentVersionLabel = UILabel().then {
        $0.font = UIFont.appFont(.pretendardRegular, size: 12)
    }
    private let inquryButton = UIButton().then {
        $0.setTitle("문의하기", for: .normal)
        $0.setTitleColor(UIColor.appColor(.neutral800), for: .normal)
        $0.titleLabel?.font = UIFont.appFont(.pretendardRegular, size: 16)
    }
    
    // MARK: - Initialization
    
    init(
        viewModel: SettingsViewModel,
        coordinator: SettingsViewControllerCoordinator? = nil
    ) {
        self.viewModel = viewModel
        self.coordinator = coordinator
        super.init(nibName: nil, bundle: nil)
        navigationItem.title = "설정"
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
        profileButton.addTarget(self, action: #selector(profileButtonTapped), for: .touchUpInside)
        changePasswordButton.addTarget(self, action: #selector(changePasswordButtonTapped), for: .touchUpInside)
        notiButton.addTarget(self, action: #selector(notiButtonTapped), for: .touchUpInside)
        personalPolicyButton.addTarget(self, action: #selector(personalPolicyButtonTapped), for: .touchUpInside)
        koinPolicyButton.addTarget(self, action: #selector(koinPolicyButtonTapped), for: .touchUpInside)
        licenceButton.addTarget(self, action: #selector(licenseButtonTapped), for: .touchUpInside)
        inquryButton.addTarget(self, action: #selector(inquryButtonTapped), for: .touchUpInside)
        nowVersionLabel.text = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
    
        // 이것들 시점 usecase나 뷰모델이나 그런데로 다 뺴기
        fetchAppStoreVersion(bundleID: Bundle.main.bundleIdentifier ?? "") { [weak self] appStoreVersion in
            guard let self = self else { return }
            if let version = appStoreVersion {
                // UI 업데이트는 메인 스레드에서 수행
                DispatchQueue.main.async {
                    if version == self.nowVersionLabel.text {
                        self.recentVersionLabel.text = "현재 최신 버전 입니다."
                        self.recentVersionLabel.textColor = UIColor.appColor(.neutral400)
                    } else {
                        self.recentVersionLabel.text = "최신 버전 \(version)"
                        self.recentVersionLabel.textColor = UIColor.appColor(.new500)
                    }
                }
            }
        }
        
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        configureNavigationBar(style: .empty)
    }
    
    
    // MARK: - Bind
    
    private func bind() {
        let outputSubject = viewModel.transform(with: inputSubject.eraseToAnyPublisher())
        
        outputSubject.receive(on: DispatchQueue.main).sink { [weak self] output in
            switch output {
            case let .showToast(message, success, scene, type):
                if success {
                    switch scene {
                    case .profile: self?.navigateToProfile(type: type ?? .student)
                    case .changePassword: self?.navigateToChangePassword()
                    case .noti: self?.navigateToNoti()
                    }
                } else {
                    self?.showToast(message: message, success: true, showLoginButton: true)
                }
            }
        }.store(in: &subscriptions)
        
    }
    
}

extension SettingsViewController {
    
    func fetchAppStoreVersion(bundleID: String, completion: @escaping (String?) -> Void) {
        let urlString = "https://itunes.apple.com/lookup?bundleId=\(bundleID)"
        guard let url = URL(string: urlString) else {
            completion(nil)
            return
        }
        let task = URLSession.shared.dataTask(with: url) { data, response, error in
            guard let data = data, error == nil else {
                completion(nil)
                return
            }
            do {
                if let json = try JSONSerialization.jsonObject(with: data, options: []) as? [String: Any],
                   let results = json["results"] as? [[String: Any]],
                   let appStoreVersion = results.first?["version"] as? String {
                    completion(appStoreVersion)
                } else {
                    completion(nil)
                }
            } catch {
                completion(nil)
            }
        }
        task.resume()
    }
    
    @objc private func profileButtonTapped() {
        inputSubject.send(.checkLogin(.profile))
        inputSubject.send(.logEvent(EventParameter.EventLabel.Account.accountConfigProfileEditEntryClick, "정보수정 시도"))
    }
    
    @objc private func changePasswordButtonTapped() {
        inputSubject.send(.checkLogin(.changePassword))
    }
    
    @objc private func notiButtonTapped() {
        inputSubject.send(.checkLogin(.noti))
    }
    
    private func navigateToProfile(type: UserType) {
        if let coordinator {
            coordinator.showChangeMyProfile(userType: type == .student ? .student : .general)
            return
        }
        let modifyUseCase = DefaultModifyUseCase(userRepository: DefaultUserRepository(service: DefaultUserService()))
        let fetchDeptListUseCase = DefaultFetchDeptListUseCase(timetableRepository: DefaultTimetableRepository(service: DefaultTimetableService()))
        let fetchUserDataUseCase = DefaultFetchUserDataUseCase(userRepository: DefaultUserRepository(service: DefaultUserService()))
        let checkDuplicatedNicknameUseCase = DefaultCheckDuplicatedNicknameUseCase(userRepository: DefaultUserRepository(service: DefaultUserService()))
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewController = ChangeMyProfileViewController(viewModel: ChangeMyProfileViewModel(modifyUseCase: modifyUseCase, fetchDeptListUseCase: fetchDeptListUseCase, fetchUserDataUseCase: fetchUserDataUseCase, checkDuplicatedNicknameUseCase: checkDuplicatedNicknameUseCase, logAnalyticsEventUseCase: logAnalyticsEventUseCase), userType: type == .student ? .student : .general)
        navigationController?.pushViewController(viewController, animated: true)
    }
    
    private func navigateToChangePassword() {
        if let coordinator {
            coordinator.showChangePassword()
            return
        }
        let userRepository = DefaultUserRepository(service: DefaultUserService())
        let fetchUserDataUseCase = DefaultFetchUserDataUseCase(userRepository: userRepository)
        let checkPasswordUseCase = DefaultCheckPasswordUseCase(userRepository: userRepository)
        let modifyUseCase = DefaultModifyUseCase(userRepository: userRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewController = ChangePasswordViewController(viewModel: ChangePasswordViewModel(fetchUserDataUseCase: fetchUserDataUseCase, checkPasswordUseCase: checkPasswordUseCase, modifyUseCase: modifyUseCase, logAnalyticsEventUseCase: logAnalyticsEventUseCase))
        navigationController?.pushViewController(viewController, animated: true)
    }
    
    private func navigateToNoti() {
        inputSubject.send(.logEvent(EventParameter.EventLabel.Dining.accountConfigNotificationConfigEntryClick, "알림설정"))
        if let coordinator {
            coordinator.showNotiSetting()
            return
        }
        let notiRepository = DefaultNotiRepository(service: DefaultNotiService())
        let changeNotiUseCase = DefaultChangeNotiUseCase(notiRepository: notiRepository)
        let changeNotiDetailUseCase = DefaultChangeNotiDetailUseCase(notiRepository: notiRepository)
        let fetchNotiListUseCase = DefaultFetchNotiListUseCase(notiRepository: notiRepository)
        let viewController = NotiViewController(viewModel: NotiViewModel(changeNotiUseCase: changeNotiUseCase, changeNotiDetailUseCase: changeNotiDetailUseCase, fetchNotiListUseCase: fetchNotiListUseCase, logAnalyticsEventUseCase: DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))))
        navigationController?.pushViewController(viewController, animated: true)
    }
    
    @objc private func personalPolicyButtonTapped() {
        if let coordinator {
            coordinator.showPolicy(policyType: .personalInformation)
            return
        }
        let viewController = PolicyViewController(policyType: .personalInformation)
        navigationController?.pushViewController(viewController, animated: true)
    }
    
    @objc private func koinPolicyButtonTapped() {
        if let coordinator {
            coordinator.showPolicy(policyType: .koin)
            return
        }
        let viewController = PolicyViewController(policyType: .koin)
        navigationController?.pushViewController(viewController, animated: true)
    }
    
    @objc private func licenseButtonTapped() {
        if let url = URL(string: "https://sponge-nigella-024.notion.site/8d03a9331dde4c1884ec2749053478bf?pvs=4") {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
    }
    @objc private func inquryButtonTapped() {
        if let url = URL(string:
                            "https://docs.google.com/forms/d/e/1FAIpQLSeRGc4IIHrsTqZsDLeX__lZ7A-acuioRbABZZFBDY9eMsMTxQ/viewform?usp=sf_link") {
            UIApplication.shared.open(url, options: [:], completionHandler: nil)
        }
        
    }
}

extension SettingsViewController {
    
    
    private func setUpLayOuts() {
        [generalLabel, profileButton, changePasswordButton, notiButton, serviceLabel, personalPolicyButton, koinPolicyButton, licenceButton, versionLabel, nowVersionLabel, recentVersionLabel, inquryButton].forEach {
            view.addSubview($0)
        }
    }
    
    private func setUpConstraints() {
        generalLabel.snp.makeConstraints { make in
            make.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(38)
        }
        profileButton.snp.makeConstraints { make in
            make.top.equalTo(generalLabel.snp.bottom)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(58)
        }
        changePasswordButton.snp.makeConstraints { make in
            make.top.equalTo(profileButton.snp.bottom)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(58)
        }
        notiButton.snp.makeConstraints { make in
            make.top.equalTo(changePasswordButton.snp.bottom)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(58)
        }
        serviceLabel.snp.makeConstraints { make in
            make.top.equalTo(notiButton.snp.bottom)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(38)
        }
        personalPolicyButton.snp.makeConstraints { make in
            make.top.equalTo(serviceLabel.snp.bottom)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(58)
        }
        koinPolicyButton.snp.makeConstraints { make in
            make.top.equalTo(personalPolicyButton.snp.bottom)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(58)
        }
        licenceButton.snp.makeConstraints { make in
            make.top.equalTo(koinPolicyButton.snp.bottom)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(58)
        }
        versionLabel.snp.makeConstraints { make in
            make.top.equalTo(licenceButton.snp.bottom)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(58)
        }
        nowVersionLabel.snp.makeConstraints { make in
            make.bottom.equalTo(versionLabel.snp.centerY).offset(-2)
            make.trailing.equalTo(view.snp.trailing).offset(-27.5)
        }
        recentVersionLabel.snp.makeConstraints { make in
            make.top.equalTo(versionLabel.snp.centerY).offset(2)
            make.trailing.equalTo(view.snp.trailing).offset(-27.5)
        }
        inquryButton.snp.makeConstraints { make in
            make.leading.equalTo(view.snp.leading).offset(24)
            make.bottom.equalTo(view.snp.bottom).offset(-30)
            make.width.equalTo(56)
            make.height.equalTo(26)
        }
    }
    
    private func setUpButtons() {
        let buttons = [profileButton, changePasswordButton, notiButton, personalPolicyButton, koinPolicyButton, licenceButton]
        let buttonTexts = ["프로필", "비밀번호 변경", "알림", "개인정보 처리방침", "코인 이용약관", "오픈소스 라이선스"]
        
        buttons.enumerated().forEach { (index, button) in
            var configuration = UIButton.Configuration.plain()
            if index < 3 {
                configuration.image = UIImage.appImage(asset: .chevronRight)
                configuration.imagePlacement = .trailing
                configuration.imagePadding = 0
                button.contentHorizontalAlignment = .fill
            }
            else {
                button.contentHorizontalAlignment = .leading
            }
            var text = AttributedString(buttonTexts[index])
            text.font = UIFont.appFont(.pretendardRegular, size: 16)
            configuration.attributedTitle = text
            configuration.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 24, bottom: 0, trailing: 19)
            button.tintColor = UIColor.appColor(.neutral800)
            button.configuration = configuration
        }
        
    }
    
    private func configureView() {
        setUpLayOuts()
        setUpConstraints()
        setUpButtons()
        self.view.backgroundColor = .systemBackground
    }
}
