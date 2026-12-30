//
//  NotiViewController.swift
//  koin
//
//  Created by 김나훈 on 4/18/24.
//

import Combine
import SnapKit
import UIKit

@MainActor
protocol NotiViewControllerCoordinator: AnyObject {
    func showManageNoticeKeyword()
    func showLostItemKeyword()
    func pop()
}

final class NotiViewController: UIViewController {
    
    // MARK: - Properties
    
    // Coordinator 전환 중: 로그인 경로의 탭바와 딥링크·푸시에서 들어온 화면은 아직 coordinator 없이 알림 설정 화면을 만든다. 로그인 단계·마지막 단계에서 coordinator가 없을 때의 직접 이동 코드와 함께 제거한다.
    private weak var coordinator: NotiViewControllerCoordinator?
    private let viewModel: NotiViewModel
    private let inputSubject: PassthroughSubject<NotiViewModel.Input, Never> = .init()
    private var subscriptions: Set<AnyCancellable> = []
    var mealViews: [UIView] = []
    var mealSwitches: [UISwitch] = []
    var mealLabels: [UILabel] = []
    
    // MARK: - UI Components
    
    private let scrollView = UIScrollView().then { _ in
    }
    
    private let stackView = UIStackView().then {
        $0.axis = .vertical
        $0.distribution = .fillEqually
        $0.spacing = 0
    }
    
    private let soldOutWrapView: UIView = {
        let view = UIView()
        return view
    }()
    
    private let diningImageUploadWrapView: UIView = {
        let view = UIView()
        return view
    }()
    
    private let noticeKeywordWrappedView: UIView = {
        let view = UIView()
        return view
    }()

    private let lostItemKeywordWrappedView: UIView = {
        let view = UIView()
        return view
    }()
    
    private let chatWrappedView = UIView().then { _ in
    }
    
    private let eventWrapView: UIView = {
        let view = UIView()
        return view
    }()
    
    private let reviewWrapView: UIView = {
        let view = UIView()
        return view
    }()
    
    private let diningGuideLabel: UILabel = {
        let label = UILabel()
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.firstLineHeadIndent = 24.0
        let attributedString = NSAttributedString(string: "식단", attributes: [NSAttributedString.Key.paragraphStyle: paragraphStyle])
        label.attributedText = attributedString
        return label
    }()
    
    private let soldOutNotiLabel: UILabel = {
        let label = UILabel()
        label.text = "품절 알림"
        return label
    }()
    
    private let soldOutSwitch: UISwitch = {
        let uiSwitch = UISwitch()
        uiSwitch.onTintColor = UIColor.appColor(.new500)
        return uiSwitch
    }()
    
    private let diningImageUploadNotiLabel: UILabel = {
        let label = UILabel()
        label.text = "식단 사진 업로드 알림"
        return label
    }()
    
    private let diningImageUploadSwitch: UISwitch = {
        let uiSwitch = UISwitch()
        uiSwitch.onTintColor = UIColor.appColor(.new500)
        return uiSwitch
    }()
    
    private let shopGuideLabel: UILabel = {
        let label = UILabel()
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.firstLineHeadIndent = 24.0
        let attributedString = NSAttributedString(string: "주변상점", attributes: [NSAttributedString.Key.paragraphStyle: paragraphStyle])
        label.attributedText = attributedString
        return label
    }()
    
    private let noticeGuideLabel: UILabel = {
           let label = UILabel()
           let paragraphStyle = NSMutableParagraphStyle()
           paragraphStyle.firstLineHeadIndent = 24.0
           let attributedString = NSAttributedString(string: "게시판", attributes: [NSAttributedString.Key.paragraphStyle: paragraphStyle])
           label.attributedText = attributedString
           return label
    }()
    
    private let chatNotiLabel: UILabel = {
        let label = UILabel()
        label.text = "쪽지 알림"
        return label
    }()
    
    private let chatSwitch: UISwitch = {
        let uiSwitch = UISwitch()
        uiSwitch.onTintColor = UIColor.appColor(.new500)
        return uiSwitch
    }()
    
    private let chatDescriptionLabel: UILabel = {
           let label = UILabel()
           label.text = "쪽지가 도착하면 알림을 받습니다."
           return label
       }()
    
    private let keywordNotiLabel: UILabel = {
        let label = UILabel()
        label.text = "공지사항 키워드 알림"
        return label
    }()
    
    private let keywordNotiDescriptionLabel: UILabel = {
        let label = UILabel()
        label.text = "키워드가 포함된 글이 게시될 경우 알림을 받습니다."
        return label
    }()
    
    private let keywordNotiChevronImage: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage.appImage(asset: .chevronRight)
        return imageView
    }()

    private let lostItemKeywordNotiLabel: UILabel = {
        let label = UILabel()
        label.text = "분실물 키워드 알림"
        return label
    }()

    private let lostItemKeywordNotiDescriptionLabel: UILabel = {
        let label = UILabel()
        label.text = "키워드가 포함된 분실물 게시글의 알림을 받습니다."
        return label
    }()

    private let lostItemKeywordNotiChevronImage: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage.appImage(asset: .chevronRight)
        return imageView
    }()
    
    private let eventNotiLabel: UILabel = {
        let label = UILabel()
        label.text = "이벤트 알림"
        return label
    }()
    
    private let reviewNotiLabel: UILabel = {
        let label = UILabel()
        label.text = "리뷰 작성 요청 알림"
        return label
    }()
    
    private let eventSwitch: UISwitch = {
        let uiSwitch = UISwitch()
        uiSwitch.onTintColor = UIColor.appColor(.new500)
        return uiSwitch
    }()
    
    private let reviewSwitch: UISwitch = {
        let uiSwitch = UISwitch()
        uiSwitch.onTintColor = UIColor.appColor(.new500)
        return uiSwitch
    }()
    
    private let soldOutDescriptionLabel: UILabel = {
        let label = UILabel()
        label.text = "식단이 품절될 경우 알림을 받습니다."
        return label
    }()
    
    private let diningImageUploadDescriptionLabel: UILabel = {
        let label = UILabel()
        label.text = "식단 사진이 업로드 될 경우 알림을 받습니다."
        return label
    }()
    
    private let eventDescriptionLabel: UILabel = {
        let label = UILabel()
        label.text = "모든 주변상점의 이벤트 알림을 받습니다."
        return label
    }()
    
    private let reviewDescriptionLabel: UILabel = {
        let label = UILabel()
        label.text = "주문 시 리뷰 작성 요청 알림을 받습니다."
        return label
    }()
    
    private func setupTimeWrapView() {
        let meals = ["아침 식단", "점심 식단", "저녁 식단"]
        
        for meal in meals {
            let wrapView = UIView()
            // 라벨 생성
            let label = UILabel()
            label.text = meal
            label.textColor = UIColor.appColor(.neutral600)
            wrapView.addSubview(label)
            label.snp.makeConstraints { label in
                label.height.equalTo(26)
                label.top.equalToSuperview().inset(16)
                label.leading.equalToSuperview().inset(32)
            }
            self.mealLabels.append(label)
            // 스위치 생성
            let switchControl = UISwitch()
            switchControl.onTintColor = UIColor.appColor(.new500)
            wrapView.addSubview(switchControl)
            switchControl.snp.makeConstraints { switchControl in
                switchControl.trailing.equalToSuperview().inset(21)
                switchControl.top.equalToSuperview().inset(15)
            }
            mealSwitches.append(switchControl)
            self.mealViews.append(wrapView)
        }
    }
    
    private let callVanGuideLabel: UILabel = {
        let label = UILabel()
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.firstLineHeadIndent = 24.0
        let attributedString = NSAttributedString(
            string: "콜밴팟",
            attributes: [NSAttributedString.Key.paragraphStyle: paragraphStyle]
        )
        label.attributedText = attributedString
        return label
    }()

    private let callVanWrapView: UIView = {
        let view = UIView()
        return view
    }()

    private let callVanNotiLabel: UILabel = {
        let label = UILabel()
        label.text = "콜밴팟 알림"
        return label
    }()

    private let callVanDescriptionLabel: UILabel = {
        let label = UILabel()
        label.text = "모든 콜밴팟의 알림을 받습니다."
        return label
    }()

    private let callVanSwitch: UISwitch = {
        let uiSwitch = UISwitch()
        uiSwitch.onTintColor = UIColor.appColor(.new500)
        return uiSwitch
    }()
    
    // MARK: - Initialization
    
    init(
        viewModel: NotiViewModel,
        coordinator: NotiViewControllerCoordinator? = nil
    ) {
        self.viewModel = viewModel
        self.coordinator = coordinator
        super.init(nibName: nil, bundle: nil)
        navigationItem.title = "알림설정"
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Life Cycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        bind()
        setupTimeWrapView()
        configureView()
        inputSubject.send(.getNotiAgreementList)
        [soldOutSwitch, eventSwitch, reviewSwitch, diningImageUploadSwitch, chatSwitch, callVanSwitch].forEach {
            $0.addTarget(self, action: #selector(switchValueChanged(_:)), for: .valueChanged)
        }
        mealSwitches.forEach { switchControl in
            switchControl.addTarget(self, action: #selector(switchDetailValueChanged), for: .valueChanged)
        }
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(moveManageKeywordVC))
        noticeKeywordWrappedView.isUserInteractionEnabled = true
        noticeKeywordWrappedView.addGestureRecognizer(tapGesture)

        let lostItemTapGesture = UITapGestureRecognizer(target: self, action: #selector(moveLostItemManageKeywordVC))
        lostItemKeywordWrappedView.isUserInteractionEnabled = true
        lostItemKeywordWrappedView.addGestureRecognizer(lostItemTapGesture)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(true)
        configureNavigationBar(style: .empty)
    }
    
    // MARK: - Bind
    
    private func bind() {
        let outputSubject = viewModel.transform(with: inputSubject.eraseToAnyPublisher())
        
        outputSubject.receive(on: DispatchQueue.main).sink { [weak self] output in
            switch output {
            case let .updateSwitch(notiList):
                self?.changeSwitch(notiList)
            case .requestLogInAgain:
                self?.requestLogInAgain()
            case let .changeButtonEnableStatus(isEnable):
                self?.changeMealSwitchEnableStatus(isEnable)
            }
        }.store(in: &subscriptions)
    }
    
}

extension NotiViewController {
    
    @objc private func moveManageKeywordVC() {
        inputSubject.send(.logEvent(EventParameter.EventLabel.Notice.notificationConfigKeywordManageEntryClick, "공지사항 키워드 알림"))
        if let coordinator {
            coordinator.showManageNoticeKeyword()
            return
        }
        let noticeListRepository = DefaultNoticeListRepository(service: DefaultNoticeService())
        let notiRepository = DefaultNotiRepository(service: DefaultNotiService())
        let ga4Repository = GA4AnalyticsRepository(service: GA4AnalyticsService())
        let addNotificationKeywordUseCase = DefaultAddNotificationKeywordUseCase(noticeListRepository: noticeListRepository)
        let deleteNotificationKeywordUseCase = DefaultDeleteNotificationKeywordUseCase(noticeListRepository: noticeListRepository)
        let fetchNotificationKeywordUseCase = DefaultFetchNotificationKeywordUseCase(noticeListRepository: noticeListRepository)
        let fetchRecommendedKeywordUseCase = DefaultFetchRecommendedKeywordUseCase(noticeListRepository: noticeListRepository)
        let changeNotiUseCase = DefaultChangeNotiUseCase(notiRepository: notiRepository)
        let fetchNotiListUseCase = DefaultFetchNotiListUseCase(notiRepository: notiRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: ga4Repository)
        let viewModel = ManageNoticeKeywordViewModel(
            addNotificationKeywordUseCase: addNotificationKeywordUseCase,
            deleteNotificationKeywordUseCase: deleteNotificationKeywordUseCase,
            fetchNotificationKeywordUseCase: fetchNotificationKeywordUseCase,
            fetchRecommendedKeywordUseCase: fetchRecommendedKeywordUseCase,
            changeNotiUseCase: changeNotiUseCase,
            fetchNotiListUseCase: fetchNotiListUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase
        )
        let viewController = ManageNoticeKeywordViewController(viewModel: viewModel)
        navigationController?.pushViewController(viewController, animated: true)
    }

    @objc private func moveLostItemManageKeywordVC() {
        if let coordinator {
            coordinator.showLostItemKeyword()
            return
        }
        let userRepository = DefaultUserRepository(service: DefaultUserService())
        let notiRepository = DefaultNotiRepository(service: DefaultNotiService())
        let lostItemRepository = DefaultLostItemRepository(service: DefaultLostItemService())
        let analyticsRepository = GA4AnalyticsRepository(service: GA4AnalyticsService())
        let checkLoginUseCase = DefaultCheckLoginUseCase(userRepository: userRepository)
        let subscribeKeywordUseCase = DefaultSubscribeLostItemKeywordUseCase(repository: lostItemRepository)
        let fetchKeywordSuggestionUseCase = DefaultFetchLostItemKeywordSuggestionUseCase(repository: lostItemRepository)
        let fetchMyKeywordUseCase = DefaultFetchLostItemMyKeywordUseCase(repository: lostItemRepository)
        let unsubscribeKeywordUseCase = DefaultUnsubscribeLostItemKeywordUseCase(repository: lostItemRepository)
        let fetchNotiListUseCase = DefaultFetchNotiListUseCase(notiRepository: notiRepository)
        let changeNotiUseCase = DefaultChangeNotiUseCase(notiRepository: notiRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: analyticsRepository)
        let viewModel = LostItemKeywordViewModel(
            checkLoginUseCase: checkLoginUseCase,
            subscribeKeywordUseCase: subscribeKeywordUseCase,
            fetchKeywordSuggestionUseCase: fetchKeywordSuggestionUseCase,
            fetchMyKeywordUseCase: fetchMyKeywordUseCase,
            unsubscribeKeywordUseCase: unsubscribeKeywordUseCase,
            fetchNotiListUseCase: fetchNotiListUseCase,
            changeNotiUseCase: changeNotiUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase
        )
        let viewController = LostItemKeywordViewController(viewModel: viewModel)
        navigationController?.pushViewController(viewController, animated: true)
    }
    
    private func changeMealSwitchEnableStatus(_ isEnable: Bool) {
        mealSwitches.forEach { uiSwitch in
            uiSwitch.isEnabled = isEnable
        }
    }
    func requestLogInAgain() {
        let alertController = UIAlertController(title: "세션 만료", message: "세션이 만료되었습니다. 다시 로그인해주세요.", preferredStyle: .alert)
        
        let confirmAction = UIAlertAction(title: "확인", style: .default) { [weak self] _ in
            self?.popViewController()
        }
        
        alertController.addAction(confirmAction)
        present(alertController, animated: true, completion: nil)
    }
    private func popViewController() {
        if let coordinator {
            coordinator.pop()
            return
        }
        navigationController?.popViewController(animated: true)
    }
    @objc private func switchValueChanged(_ sender: UISwitch) {
        
        switch sender {
        case soldOutSwitch: inputSubject.send(.switchChanged(.diningSoldOut, sender.isOn))
        case diningImageUploadSwitch: inputSubject.send(.switchChanged(.diningImageUpload, sender.isOn))
        case eventSwitch: inputSubject.send(.switchChanged(.shopEvent, sender.isOn))
        case reviewSwitch: inputSubject.send(.switchChanged(.reviewPrompt, sender.isOn))
        case chatSwitch: inputSubject.send(.switchChanged(.lostItemChat, sender.isOn))
        case callVanSwitch: inputSubject.send(.switchChanged(.callvan, sender.isOn))
        default: break
        }
    }
    
    
    @objc private func switchDetailValueChanged(_ sender: UISwitch) {
        
        var senderType: DetailSubscribeType = .breakfast
        
        switch sender {
        case mealSwitches[0]:
            senderType = .breakfast
        case mealSwitches[1]:
            senderType = .lunch
        case mealSwitches[2]:
            senderType = .dinner
        default:
            print("none")
        }
        
        
        inputSubject.send(.switchDetailChanged(senderType, sender.isOn))
    }
    
    private func changeSwitch(_ dto: NotiAgreementDto) {
        dto.subscribes?.forEach { subscribe in
            switch subscribe.type {
            case .diningSoldOut:
                let isPermitSoldOut = subscribe.isPermit ?? false
                soldOutSwitch.isOn = isPermitSoldOut
                mealSwitches.forEach { uiSwitch in
                    uiSwitch.isEnabled = isPermitSoldOut
                }
            case .shopEvent:
                eventSwitch.isOn = subscribe.isPermit ?? false
            case .diningImageUpload:
                diningImageUploadSwitch.isOn = subscribe.isPermit ?? false
            case .reviewPrompt:
                reviewSwitch.isOn = subscribe.isPermit ?? false
            case .lostItemChat:
                chatSwitch.isOn = subscribe.isPermit ?? false
            case .articleKeyWord: print("키워드는 여기 페이지 아님!")
            case .callvan:
                callVanSwitch.isOn = subscribe.isPermit ?? false
            default:
                print("none")
            }
            
            subscribe.detailSubscribes?.forEach { subscribe in
                switch subscribe.detailType {
                case .breakfast:
                    mealSwitches[0].isOn = subscribe.isPermit ?? false
                case .lunch:
                    mealSwitches[1].isOn = subscribe.isPermit ?? false
                case .dinner:
                    mealSwitches[2].isOn = subscribe.isPermit ?? false
                case .none:
                    print("none")
                }
            }
        }
    }
    
}

extension NotiViewController {
    
    private func setUpLayOuts() {
        
        view.addSubview(scrollView)
        [diningGuideLabel, soldOutWrapView, noticeKeywordWrappedView, lostItemKeywordWrappedView, diningImageUploadWrapView, shopGuideLabel, eventWrapView, reviewWrapView, noticeGuideLabel, chatWrappedView, callVanGuideLabel, callVanWrapView].forEach {
            scrollView.addSubview($0)
        }
        mealViews.forEach {
            scrollView.addSubview($0)
        }
        [soldOutNotiLabel, soldOutSwitch, soldOutDescriptionLabel].forEach {
            soldOutWrapView.addSubview($0)
        }
        [keywordNotiLabel, keywordNotiDescriptionLabel, keywordNotiChevronImage].forEach {
            noticeKeywordWrappedView.addSubview($0)
        }
        [lostItemKeywordNotiLabel, lostItemKeywordNotiDescriptionLabel, lostItemKeywordNotiChevronImage].forEach {
            lostItemKeywordWrappedView.addSubview($0)
        }
        [diningImageUploadNotiLabel, diningImageUploadSwitch, diningImageUploadDescriptionLabel].forEach {
            diningImageUploadWrapView.addSubview($0)
        }
        [eventNotiLabel, eventSwitch, eventDescriptionLabel].forEach {
            eventWrapView.addSubview($0)
        }
        [reviewNotiLabel, reviewSwitch, reviewDescriptionLabel].forEach {
            reviewWrapView.addSubview($0)
        }
        [chatNotiLabel, chatSwitch, chatDescriptionLabel].forEach {
            chatWrappedView.addSubview($0)
        }
        [callVanNotiLabel, callVanSwitch, callVanDescriptionLabel].forEach {
            callVanWrapView.addSubview($0)
        }
    }
    
    private func setUpConstraints() {
        scrollView.snp.makeConstraints { make in
            make.edges.equalToSuperview()
        }
        
        diningGuideLabel.snp.makeConstraints { make in
            make.top.equalTo(scrollView.snp.top)
            make.width.equalTo(view.snp.width)
            make.leading.equalTo(view.snp.leading)
            make.trailing.equalTo(view.snp.trailing)
            make.leading.trailing.equalTo(scrollView)
            make.height.equalTo(33)
        }
        
        soldOutWrapView.snp.makeConstraints { make in
            make.top.equalTo(diningGuideLabel.snp.bottom)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(83)
        }
        
        soldOutNotiLabel.snp.makeConstraints { make in
            make.leading.equalTo(24)
            make.height.equalTo(26)
            make.top.equalTo(16)
        }
        
        soldOutSwitch.snp.makeConstraints { make in
            make.trailing.equalTo(view.snp.trailing).inset(21)
            make.top.equalToSuperview().inset(15)
        }
        soldOutDescriptionLabel.snp.makeConstraints { make in
            make.leading.equalToSuperview().inset(24)
            make.top.equalTo(soldOutNotiLabel.snp.bottom).offset(8)
            make.height.equalTo(17)
        }
        
        var previousView: UIView = soldOutWrapView
        
        for mealView in mealViews {
            mealView.snp.makeConstraints { make in
                make.top.equalTo(previousView.snp.bottom) // 간격 조정
                make.leading.equalToSuperview()
                make.trailing.equalTo(view.snp.trailing)
                make.height.equalTo(58)
            }
            previousView = mealView
        }
        
        diningImageUploadWrapView.snp.makeConstraints { make in
            make.top.equalTo(mealViews[2].snp.bottom)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(83)
        }
        
        diningImageUploadNotiLabel.snp.makeConstraints { make in
            make.leading.equalTo(24)
            make.height.equalTo(26)
            make.top.equalTo(16)
        }
        
        diningImageUploadSwitch.snp.makeConstraints { make in
            make.trailing.equalTo(view.snp.trailing).inset(21)
            make.top.equalToSuperview().inset(15)
        }
        diningImageUploadDescriptionLabel.snp.makeConstraints { make in
            make.leading.equalToSuperview().inset(24)
            make.top.equalTo(diningImageUploadNotiLabel.snp.bottom).offset(8)
            make.height.equalTo(17)
        }
        noticeGuideLabel.snp.makeConstraints { make in
            make.top.equalTo(diningImageUploadWrapView.snp.bottom)
            make.leading.equalTo(view.snp.leading)
            make.trailing.equalTo(view.snp.trailing)
            make.height.equalTo(33)
        }
        chatWrappedView.snp.makeConstraints { make in
            make.top.equalTo(lostItemKeywordWrappedView.snp.bottom)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(83)
        }
        chatNotiLabel.snp.makeConstraints { make in
            make.leading.equalTo(24)
            make.height.equalTo(26)
            make.top.equalTo(16)
        }
        chatDescriptionLabel.snp.makeConstraints { make in
            make.leading.equalToSuperview().inset(24)
            make.top.equalTo(chatNotiLabel.snp.bottom).offset(8)
            make.height.equalTo(17)
        }
        chatSwitch.snp.makeConstraints { make in
            make.trailing.equalTo(view.snp.trailing).inset(21)
            make.top.equalToSuperview().inset(15)
        }
        noticeKeywordWrappedView.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview()
            make.top.equalTo(noticeGuideLabel.snp.bottom)
            make.height.equalTo(83)
        }

        lostItemKeywordWrappedView.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview()
            make.top.equalTo(noticeKeywordWrappedView.snp.bottom)
            make.height.equalTo(83)
        }
        
        keywordNotiLabel.snp.makeConstraints { make in
            make.leading.equalTo(24)
            make.height.equalTo(26)
            make.top.equalTo(16)
        }
        
        keywordNotiDescriptionLabel.snp.makeConstraints { make in
            make.leading.equalToSuperview().inset(24)
            make.top.equalTo(keywordNotiLabel.snp.bottom).offset(8)
            make.height.equalTo(17)
        }
        
        keywordNotiChevronImage.snp.makeConstraints { make in
            make.trailing.equalToSuperview().inset(21)
            make.centerY.equalToSuperview()
        }

        lostItemKeywordNotiLabel.snp.makeConstraints { make in
            make.leading.equalTo(24)
            make.height.equalTo(26)
            make.top.equalTo(16)
        }

        lostItemKeywordNotiDescriptionLabel.snp.makeConstraints { make in
            make.leading.equalToSuperview().inset(24)
            make.top.equalTo(lostItemKeywordNotiLabel.snp.bottom).offset(8)
            make.height.equalTo(17)
        }

        lostItemKeywordNotiChevronImage.snp.makeConstraints { make in
            make.trailing.equalToSuperview().inset(21)
            make.centerY.equalToSuperview()
        }
    
        shopGuideLabel.snp.makeConstraints { make in
            make.leading.trailing.equalToSuperview()
            make.top.equalTo(chatWrappedView.snp.bottom)
            make.height.equalTo(33)
        }
        
        eventWrapView.snp.makeConstraints { make in
            make.top.equalTo(shopGuideLabel.snp.bottom)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(83)
        }
        
        eventNotiLabel.snp.makeConstraints { make in
            make.leading.equalTo(24)
            make.height.equalTo(26)
            make.top.equalTo(16)
        }
    
        eventSwitch.snp.makeConstraints { make in
            make.trailing.equalTo(view.snp.trailing).inset(21)
            make.top.equalToSuperview().inset(15)
        }
        eventDescriptionLabel.snp.makeConstraints { make in
            make.leading.equalToSuperview().inset(24)
            make.top.equalTo(eventNotiLabel.snp.bottom).offset(8)
            make.height.equalTo(17)
        }
        
        reviewWrapView.snp.makeConstraints { make in
            make.top.equalTo(eventWrapView.snp.bottom)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(83)
        }
        
        reviewNotiLabel.snp.makeConstraints { make in
            make.leading.equalTo(24)
            make.height.equalTo(26)
            make.top.equalTo(16)
        }
        
        reviewSwitch.snp.makeConstraints { make in
            make.trailing.equalTo(view.snp.trailing).inset(21)
            make.top.equalToSuperview().inset(15)
        }
        reviewDescriptionLabel.snp.makeConstraints { make in
            make.leading.equalToSuperview().inset(24)
            make.top.equalTo(reviewNotiLabel.snp.bottom).offset(8)
            make.height.equalTo(17)
        }
        
        callVanGuideLabel.snp.makeConstraints { make in
            make.top.equalTo(reviewWrapView.snp.bottom)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(33)
        }
        callVanWrapView.snp.makeConstraints { make in
            make.top.equalTo(callVanGuideLabel.snp.bottom)
            make.leading.trailing.equalToSuperview()
            make.height.equalTo(83)
        }
        callVanNotiLabel.snp.makeConstraints { make in
            make.leading.equalTo(24)
            make.height.equalTo(26)
            make.top.equalTo(16)
        }
        callVanSwitch.snp.makeConstraints { make in
            make.trailing.equalTo(view.snp.trailing).inset(21)
            make.top.equalToSuperview().inset(15)
        }
        callVanDescriptionLabel.snp.makeConstraints { make in
            make.leading.equalToSuperview().inset(24)
            make.top.equalTo(callVanNotiLabel.snp.bottom).offset(8)
            make.height.equalTo(17)
            make.bottom.equalTo(scrollView.snp.bottom)
        }
    }
    
    private func setUpViewDetails() {
        [diningGuideLabel, shopGuideLabel, noticeGuideLabel, callVanGuideLabel].forEach { label in
            label.backgroundColor = UIColor.appColor(.neutral50)
            label.textColor = UIColor.appColor(.neutral600)
            label.font = UIFont.appFont(.pretendardMedium, size: 14)
            label.contentMode = .center
        }
        
        [soldOutNotiLabel, diningImageUploadNotiLabel, eventNotiLabel, keywordNotiLabel, lostItemKeywordNotiLabel, reviewNotiLabel, chatNotiLabel, callVanNotiLabel].forEach { label in
            label.textColor = UIColor.appColor(.neutral800)
            label.contentMode = .center
            label.font = UIFont.appFont(.pretendardMedium, size: 16)
        }
        
        [soldOutDescriptionLabel, diningImageUploadDescriptionLabel, eventDescriptionLabel, keywordNotiDescriptionLabel, lostItemKeywordNotiDescriptionLabel, reviewDescriptionLabel, chatDescriptionLabel, callVanDescriptionLabel].forEach { label in
            label.textColor = UIColor.appColor(.neutral500)
            label.contentMode = .center
            label.font = UIFont.appFont(.pretendardRegular, size: 13)
        }
        
        [soldOutWrapView, diningImageUploadWrapView, eventWrapView, noticeKeywordWrappedView, lostItemKeywordWrappedView, reviewWrapView, chatWrappedView, callVanWrapView].forEach { view in
            view.backgroundColor = .systemBackground
            view.layer.borderWidth = 0.5
            view.layer.borderColor = UIColor.appColor(.neutral100).cgColor
        }
        
        mealLabels.forEach { label in
            label.textColor = UIColor.appColor(.neutral600)
            label.contentMode = .center
            label.font = UIFont.appFont(.pretendardRegular, size: 16)
        }
        
        mealViews.forEach { view in
            view.layer.borderColor = UIColor.appColor(.neutral100).cgColor
            view.layer.borderWidth = 0.5
        }
        
        stackView.layer.borderColor = UIColor.appColor(.neutral100).cgColor
        stackView.layer.borderWidth = 0.5
        
    }
    
    private func configureView() {
        setUpLayOuts()
        setUpConstraints()
        setUpViewDetails()
        self.view.backgroundColor = .systemBackground
    }
}
