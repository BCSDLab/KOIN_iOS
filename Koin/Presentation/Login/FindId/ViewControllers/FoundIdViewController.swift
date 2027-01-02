//
//  FoundIdViewController.swift
//  koin
//
//  Created by 김나훈 on 6/17/25.
//

import Combine
import UIKit

final class FoundIdViewController: UIViewController {
    
    // MARK: - Properties
    private let viewModel: FindIdViewModel
    private var subscriptions: Set<AnyCancellable> = []
    
    // MARK: - UI Components
    
    private let messageLabel = UILabel().then {
        $0.text = "아이디 조회 결과"
    }
    
    private let subMessageLabel = UILabel()
    
    private let loginButton = UIButton().then {
        $0.backgroundColor = UIColor.appColor(.new500)
        $0.setTitle("로그인 바로가기", for: .normal)
        $0.setTitleColor(UIColor.appColor(.neutral0), for: .normal)
        $0.titleLabel?.font = UIFont.appFont(.pretendardMedium, size: 16)
        $0.layer.cornerRadius = 8
    }
    
    private let findPasswordButton = UIButton().then {
        $0.backgroundColor = UIColor.appColor(.neutral0)
        $0.setTitle("비밀번호 찾기", for: .normal)
        $0.setTitleColor(UIColor.appColor(.new500), for: .normal)
        $0.titleLabel?.font = UIFont.appFont(.pretendardMedium, size: 16)
        $0.layer.borderColor = UIColor.appColor(.new500).cgColor
        $0.layer.borderWidth = 1
        $0.layer.cornerRadius = 8
    }
    
    init(viewModel: FindIdViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
        navigationItem.title = "아이디 찾기"
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Life Cycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        bind()
        updateSubMessageLabel(with: viewModel.loginId ?? "")
        loginButton.addTarget(self, action: #selector(loginButtonTapped), for: .touchUpInside)
        findPasswordButton.addTarget(self, action: #selector(findPasswordButtonTapped), for: .touchUpInside)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        configureNavigationBar(style: .empty)
    }
    
    // MARK: - Bind
    
    private func bind() {
        
    }
}

extension FoundIdViewController {
    @objc private func loginButtonTapped() {
        guard let navigationController else { return }
        guard let loginViewController = navigationController.viewControllers.last(where: { $0 is LoginViewController }) else {
            return
        }
        navigationController.popToViewController(loginViewController, animated: true)
    }
    @objc private func findPasswordButtonTapped() {
        guard var viewControllers = navigationController?.viewControllers,
              let loginViewController = viewControllers.last(where: { $0 is LoginViewController }) else {
            return
        }
        viewControllers = viewControllers.split(separator: loginViewController).map(Array.init).first ?? []
        viewControllers.append(loginViewController)
        viewControllers.append(FindPasswordCertViewController(viewModel: FindPasswordViewModel()))
        print(viewControllers)
        navigationController?.setViewControllers(viewControllers, animated: true)
    }
    
    func updateSubMessageLabel(with id: String) {
        let baseText = "아이디는 \(id)입니다."
        let attributed = NSMutableAttributedString(string: baseText)
        
        let fullFont = UIFont.appFont(.pretendardRegular, size: 16)
        let fullColor = UIColor.appColor(.gray)
        
        let highlightFont = UIFont.appFont(.pretendardMedium, size: 20)
        let highlightColor = UIColor.black
        
        attributed.addAttribute(.font, value: fullFont, range: NSRange(location: 0, length: baseText.count))
        attributed.addAttribute(.foregroundColor, value: fullColor, range: NSRange(location: 0, length: baseText.count))
        
        if let idRange = baseText.range(of: id) {
            let nsRange = NSRange(idRange, in: baseText)
            attributed.addAttribute(.font, value: highlightFont, range: nsRange)
            attributed.addAttribute(.foregroundColor, value: highlightColor, range: nsRange)
        }
        
        subMessageLabel.attributedText = attributed
    }
    
    private func makeHomeTabBarController() -> HomeTabBarController {
        let homeViewController = makeHomeHostingController()
        let categoryViewController = makeCategoryHostingController()
        let noticeViewController = makeNoticeListHostingController()
        let profileViewController = makeProfileHostingController()
        
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let checkHasUnreadNotificationHistoryUseCase = DefaultCheckHasUnreadNotificationHistoryUseCase(repository: DefaultNotificationHistoryRepository(service: DefaultNotificationHistoryService()))
        let viewModel = HomeTabBarViewModel(
            logAnalyticsEventUseCase: logAnalyticsEventUseCase,
            checkHasUnreadNotificationHistoryUseCase: checkHasUnreadNotificationHistoryUseCase
        )

        return HomeTabBarController(
            items: [
                .init(viewController: homeViewController, tab: .home),
                .init(viewController: categoryViewController, tab: .category),
                .init(viewController: noticeViewController, tab: .notice),
                .init(viewController: profileViewController, tab: .profile)
            ],
            viewModel: viewModel
        )
    }

    private func makeHomeHostingController() -> UIViewController {
        let callVanRepository = DefaultCallVanRepository(service: DefaultCallVanService())
        let shopRepository = DefaultShopRepository(service: DefaultShopService())
        let coreRepository = DefaultCoreRepository(service: DefaultCoreService())
        let userRepository = DefaultUserRepository(service: DefaultUserService())
        let notiRepository = DefaultNotiRepository(service: DefaultNotiService())
        let diningRepository = DefaultDiningRepository(diningService: DefaultDiningService(), shareService: KakaoShareService())
        let homeRepository = DefaultHomeRepository(service: DefaultHomeService())

        let fetchHomeHeaderUseCase = DefaultFetchHomeHeaderUseCase(homeRepository: homeRepository, userRepository: userRepository)
        let fetchHomeDiningListUseCase = DefaultFetchHomeDiningListUseCase(
            fetchDiningListUseCase: DefaultFetchDiningListUseCase(diningRepository: diningRepository),
            fetchCoopShopListUseCase: DefaultFetchCoopShopListUseCase(diningRepository: diningRepository),
            dateProvider: DefaultDateProvider()
        )
        let fetchCountsUseCase = DefaultFetchHomeCountsUseCase(
            shopRepository: shopRepository,
            callvanRepository: callVanRepository
        )
        let SendDeviceTokenIfNeededUseCase = DefaultSendDeviceTokenIfNeededUseCase(
            userRepository: userRepository,
            notiRepository: notiRepository
        )
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        
        let checkVersionUseCase = DefaultCheckVersionUseCase(coreRepository: coreRepository)
        let checkNeedsModifyUserUseCase = DefaultCheckNeedsModifyUserUseCase(userRepository: userRepository)
        let checkLaunchRequirementsUseCase = DefaultCheckLaunchRequirementsUseCase(
            checkVersionUseCase: checkVersionUseCase,
            checkNeedsModifyUserUseCase: checkNeedsModifyUserUseCase
        )
        let viewModel = HomeViewModel(
            fetchHomeHeaderUseCase: fetchHomeHeaderUseCase,
            fetchHomeDiningListUseCase: fetchHomeDiningListUseCase,
            fetchCountsUseCase: fetchCountsUseCase,
            checkLoginUseCase: DefaultCheckLoginUseCase(userRepository: userRepository),
            sendDeviceTokenIfNeededUseCase: SendDeviceTokenIfNeededUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase,
            fetchBannerUseCase: DefaultFetchBannerUseCase(coreRepository: coreRepository),
            checkLaunchRequirementsUseCase: checkLaunchRequirementsUseCase,
            showsBanner: true,
            checksLaunchRequirements: false
        )
        let homeView = HomeView(viewModel: viewModel)
        return HomeHostingController(rootView: homeView)
    }
    
    private func makeCategoryHostingController() -> UIViewController {
        let checkLoginUseCase = DefaultCheckLoginUseCase(userRepository: DefaultUserRepository(service: DefaultUserService()))
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let categoryRootView = CategoryView(
            viewModel: CategoryViewModel(
                checkLoginUseCase: checkLoginUseCase,
                logAnalyticsEventUseCase: logAnalyticsEventUseCase))
        return CategoryHostingController(rootView: categoryRootView)
    }

    private func makeNoticeListHostingController() -> UIViewController {
        let noticeService = DefaultNoticeService()
        let noticeListRepository = DefaultNoticeListRepository(service: noticeService)
        let fetchNoticeArticlesUseCase = DefaultFetchNoticeArticlesUseCase(noticeListRepository: noticeListRepository)
        let fetchMyKeywordUseCase = DefaultFetchNotificationKeywordUseCase(noticeListRepository: noticeListRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = NoticeViewModel(
            fetchNoticeArticlesUseCase: fetchNoticeArticlesUseCase,
            fetchMyKeywordUseCase: fetchMyKeywordUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase
        )
        let noticeListView = NoticeListView(viewModel: viewModel)
        return NoticeListHostingController(rootView: noticeListView)
    }
    
    private func makeProfileHostingController() -> UIViewController {
        let timeTableRepository = DefaultTimetableRepository(service: DefaultTimetableService())
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let deleteDeviceTokenUseCase = DefaultDeleteDeviceTokenUseCase(repository: DefaultNotiRepository(service: DefaultNotiService()))
        let fetchUserDataUseCase = DefaultFetchUserDataUseCase(userRepository: DefaultUserRepository(service: DefaultUserService()))
        let fetchMainFrameUseCase = DefaultFetchMainFrameUseCase(
            fetchFramesUseCase: DefaultFetchFramesUseCase(timetableRepository: timeTableRepository),
            fetchFrameUseCase: DefaultFetchFrameUseCase(timetableRepository: timeTableRepository),
            fetchLectureUseCase: DefaultFetchLectureUseCase(timetableRepository: timeTableRepository)
        )
        let profileViewModel = ProfileViewModel(
            logAnalyticsEventUseCase: logAnalyticsEventUseCase,
            deleteDeviceTokenUseCase: deleteDeviceTokenUseCase,
            fetchUserDataUseCase: fetchUserDataUseCase,
            fetchMainFrameUseCase: fetchMainFrameUseCase
        )
        let profileView = ProfileView(viewModel: profileViewModel)
        return ProfileHostingController(rootView: profileView)
    }
}

extension FoundIdViewController {
    
    private func setupLayOuts() {
        [messageLabel, subMessageLabel, loginButton, findPasswordButton].forEach {
            view.addSubview($0)
        }
    }
    
    private func setupConstraints() {
        messageLabel.snp.makeConstraints {
            $0.centerY.equalToSuperview().offset(-100)
            $0.centerX.equalToSuperview()
        }
        subMessageLabel.snp.makeConstraints {
            $0.top.equalTo(messageLabel.snp.bottom).offset(24)
            $0.centerX.equalToSuperview()
        }
        loginButton.snp.makeConstraints {
            $0.top.equalTo(subMessageLabel.snp.bottom).offset(64)
            $0.centerX.equalToSuperview()
            $0.horizontalEdges.equalToSuperview().inset(48)
            $0.height.equalTo(48)
        }
        findPasswordButton.snp.makeConstraints {
            $0.top.equalTo(loginButton.snp.bottom).offset(24)
            $0.centerX.equalToSuperview()
            $0.horizontalEdges.equalToSuperview().inset(48)
            $0.height.equalTo(48)
        }
    }
    
    private func setupComponents() {
        messageLabel.font = UIFont.appFont(.pretendardBold, size: 24)
        messageLabel.textColor = UIColor.appColor(.new500)
    }
    
    private func setupUI() {
        setupLayOuts()
        setupConstraints()
        setupComponents()
        self.view.backgroundColor = .systemBackground
    }
}
