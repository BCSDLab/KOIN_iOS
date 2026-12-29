//
//  NotificationViewController.swift
//  koin
//
//  Created by 홍기정 on 6/3/26.
//

import UIKit
import Combine
import SnapKit

@MainActor
protocol NotificationViewControllerCoordinator: AnyObject {
    func showDining()
}

final class NotificationViewController: UIViewController {
    
    // MARK: - Properties
    // Coordinator 전환 중: 로그인 경로의 탭바는 아직 coordinator 없이 만들어진다. 로그인 단계에서 coordinator가 없을 때의 직접 이동 코드와 함께 제거한다.
    private weak var coordinator: NotificationViewControllerCoordinator?
    private let viewModel: NotificationViewModel
    private let inputSubject = PassthroughSubject<NotificationViewModel.Input, Never>()
    private var subscriptions = Set<AnyCancellable>()

    // MARK: - UI Components
    private let notificationListView = NotificationListView(behavior: .allAtOnce)

    // MARK: - Initialization
    init(
        viewModel: NotificationViewModel,
        coordinator: NotificationViewControllerCoordinator? = nil
    ) {
        self.viewModel = viewModel
        self.coordinator = coordinator
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        configureView()
        configureNavigationBar()
        bind()
        notificationListView.startLoading()
        inputSubject.send(.viewDidLoad)
        title = "알림"
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        configureNavigationBar(style: .empty)
    }
}

// MARK: - Bind

private extension NotificationViewController {
    func bind() {
        viewModel.transform(with: inputSubject.eraseToAnyPublisher())
            .receive(on: DispatchQueue.main)
            .sink { [weak self] event in
                guard let self else { return }
                
                switch event {
                case .updateNotifications(let notifications):
                    notificationListView.update(items: notifications.map { $0.toNotificationRowModel() })
                case .selectedNotification(let notification):
                    handleNavigation(notification)
                case .showToast(let message):
                    showToastMessage(message: message)
                }
            }
            .store(in: &subscriptions)
        
        notificationListView.deletePublisher
            .sink { [weak self] deletion in
                guard let self else { return }
                self.inputSubject.send(.deleteNotification(id: deletion.id))
                self.showToastMessage(message: "알림이 삭제되었습니다.")
                let label: EventLabelType = deletion.isSwipe
                    ? EventParameter.EventLabel.Home.DA2.mainNotificationListNotificationListDeleteSwipe
                    : EventParameter.EventLabel.Home.DA2.mainNotificationListNotificationListDeleteClick
                self.inputSubject.send(.logEvent(label, "알림 삭제"))
            }
            .store(in: &subscriptions)
        
        notificationListView.itemTappedPublisher
            .sink { [weak self] id in
                self?.inputSubject.send(.selectNotification(id: id))
            }
            .store(in: &subscriptions)

        notificationListView.refreshPublisher
            .sink { [weak self] in
                self?.inputSubject.send(.reload)
            }
            .store(in: &subscriptions)
    }
}

// MARK: - Navigation

extension NotificationViewController {
    private func handleNavigation(_ item: NotificationHistoryItem) {
        guard let uri: String = item.uri,
              let parsedQuery = parseQuery(uri: uri) else {
            return
        }
        switch item.appPath {
        case .shop:
            if let shopId = Int(parsedQuery["id"]) {
                navigateToShop(shopId: shopId)
            }
        case .dining:
            navigateToDining()
        case .chat:
            if let articleId = Int(parsedQuery["articleId"]),
               let chatRoomId = Int(parsedQuery["chatRoomId"]) {
                navigateToChat(articleId: articleId, chatRoomId: chatRoomId)
            }
        case .callvan:
            if let postId = Int(parsedQuery["id"]) {
                navigateToCallVanData(postId: postId)
            }
        case .callvanChat:
            if let postId = Int(parsedQuery["postId"]) {
                navigateToCallVanChat(postId: postId)
            }
        case .keyword:
            guard let noticeId = Int(parsedQuery["id"]),
                  let boardId = Int(parsedQuery["board-id"]) else {
                return
            }
            if boardId == 14 {
                navigateToLostItemData(lostItemId: noticeId)
            } else {
                navigateToKeyword(boardId: boardId, noticeId: noticeId)
            }
        }
    }
}

extension NotificationViewController {
    private func parseQuery(uri: String) -> [String: String]? {
        if let components = URLComponents(string: uri),
           let qureyItems = components.queryItems {
            return qureyItems.reduce(into: [:]) { result, item in
                result[item.name] = item.value
            }
        } else {
            return nil
        }
    }
}

extension NotificationViewController {
    private func navigateToShop(shopId: Int) {
        let shopDetailViewController = makeShopSummaryViewController(shopId: shopId)
        navigationController?.pushViewController(shopDetailViewController, animated: true)
    }
    
    private func navigateToDining() {
        if let coordinator {
            coordinator.showDining()
            return
        }
        let viewController = makeDiningViewController()
        navigationController?.pushViewController(viewController, animated: true)
    }
    
    private func navigateToChat(articleId: Int, chatRoomId: Int) {
        let viewController = makeChatRoomHostingController(source: .lostItem(articleId: articleId, chatRoomId: chatRoomId))
        navigationController?.pushViewController(viewController, animated: true)
    }
    
    private func navigateToCallVanData(postId: Int) {
        let viewController = makeCallVanDataViewController(postId: postId)
        navigationController?.pushViewController(viewController, animated: true)
    }
    
    private func navigateToCallVanChat(postId: Int) {
        let viewController = makeChatRoomHostingController(source: .callVan(postId: postId))
        navigationController?.pushViewController(viewController, animated: true)
    }
    
    private func navigateToLostItemData(lostItemId: Int) {
        let userRepository = DefaultUserRepository(service: DefaultUserService())
        let lostItemRepository = DefaultLostItemRepository(service: DefaultLostItemService())
        let chatRepository = DefaultLostItemRepository(service: DefaultLostItemService())
        let checkLoginUseCase = DefaultCheckLoginUseCase(userRepository: userRepository)
        let fetchLostItemDataUseCase = DefaultFetchLostItemDataUseCase(repository: lostItemRepository)
        let fetchLostItemListUseCase = DefaultFetchLostItemListUseCase(repository: lostItemRepository)
        let changeLostItemStateUseCase = DefaultChangeLostItemStateUseCase(repository: lostItemRepository)
        let deleteLostItemUseCase = DefaultDeleteLostItemUseCase(repository: lostItemRepository)
        let createChatRoomUseCase = DefaultLostItemCreateChatRoomUseCase(chatRepository: chatRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = LostItemDataViewModel(
            checkLoginUseCase: checkLoginUseCase,
            fetchLostItemDataUseCase: fetchLostItemDataUseCase,
            fetchLostItemListUseCase: fetchLostItemListUseCase,
            changeLostItemStateUseCase: changeLostItemStateUseCase,
            deleteLostItemUseCase: deleteLostItemUseCase,
            createChatRoomUseCase: createChatRoomUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase,
            id: lostItemId)
        let viewController = LostItemDataViewController(viewModel: viewModel)
        navigationController?.pushViewController(viewController, animated: true)
    }
    
    private func navigateToKeyword(boardId: Int, noticeId: Int) {
        let viewController = makeNoticeDataViewController(noticeId: noticeId, boardId: boardId)
        navigationController?.pushViewController(viewController, animated: true)
    }
    
    private func makeCallVanDataViewController(postId: Int) -> CallVanDataViewController {
        let callVanRepository = DefaultCallVanRepository(service: DefaultCallVanService())
        let fetchCallVanDataUseCase = DefaultFetchCallVanDataUseCase(repository: callVanRepository)
        let fetchCallVanNotificationListUseCase = DefaultFetchCallVanNotificationListUseCase(repository: callVanRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = CallVanDataViewModel(
            postId: postId,
            fetchCallVanDataUseCase: fetchCallVanDataUseCase,
            fetchCallVanNotificationListUseCase: fetchCallVanNotificationListUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase
        )
        return CallVanDataViewController(viewModel: viewModel)
    }
    
    private func makeChatRoomHostingController(source: ChatRoomSource) -> ChatRoomHostingController {
        let chatService = DefaultChatService()
        let chatRepository = DefaultChatRepository(service: chatService)
        let fetchChatRoomListUseCase = DefaultFetchChatRoomListUseCase(repository: chatRepository)
        let fetchChatRoomUseCase = DefaultFetchChatRoomUseCase(repository: chatRepository)
        let fetchChatMessagesUseCase = DefaultFetchChatMessagesUseCase(repository: chatRepository)
        let postChatMessageUseCase = DefaultPostChatMessageUseCase(repository: chatRepository)
        let readChatMessageUseCase = DefaultReadChatMessageUseCase(repository: chatRepository)
        let userService = DefaultUserService()
        let userRepository = DefaultUserRepository(service: userService)
        let fetchUserDataUseCase = DefaultFetchUserDataUseCase(userRepository: userRepository)
        let recruitService = DefaultRecruitService()
        let recruitRepository = DefaultRecruitRepository(service: recruitService)
        let fetchRecruitDirectChatDataUseCase = DefaultFetchRecruitDirectChatDataUseCase(repository: recruitRepository)
        let session = ChatSession(
            source: source,
            fetchChatRoomListUseCase: fetchChatRoomListUseCase,
            fetchChatRoomUseCase: fetchChatRoomUseCase,
            fetchChatMessagesUseCase: fetchChatMessagesUseCase,
            postChatMessageUseCase: postChatMessageUseCase,
            readChatMessageUseCase: readChatMessageUseCase,
            fetchUserDataUseCase: fetchUserDataUseCase,
            fetchRecruitDirectChatDataUseCase: fetchRecruitDirectChatDataUseCase
        )
        let coreService = DefaultCoreService()
        let coreRepository = DefaultCoreRepository(service: coreService)
        let uploadFileUseCase = DefaultUploadFileUseCase(coreRepository: coreRepository)
        let lostItemService = DefaultLostItemService()
        let lostItemRepository = DefaultLostItemRepository(service: lostItemService)
        let lostItemBlockUserUseCase = DefaultLostItemBlockUserUseCase(chatRepository: lostItemRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = ChatRoomViewModel(
            session: session,
            uploadFileUseCase: uploadFileUseCase,
            lostItemBlockUserUseCase: lostItemBlockUserUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase
        )
        return ChatRoomHostingController(rootView: ChatRoomView(viewModel: viewModel))
    }
    
    private func makeNoticeDataViewController(noticeId: Int, boardId: Int) -> NoticeDataViewController {
        let service = DefaultNoticeService()
        let repository = DefaultNoticeListRepository(service: service)
        let viewModel = NoticeDataViewModel(
            fetchNoticeDataUseCase: DefaultFetchNoticeDataUseCase(noticeListRepository: repository),
            fetchHotNoticeArticlesUseCase: DefaultFetchHotNoticeArticlesUseCase(noticeListRepository: repository),
            downloadNoticeAttachmentUseCase: DefaultDownloadNoticeAttachmentsUseCase(noticeRepository: repository),
            logAnalyticsEventUseCase: DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService())),
            noticeId: noticeId,
            boardId: boardId
        )
        return NoticeDataViewController(viewModel: viewModel)
    }
    
    private func makeDiningViewController() -> UIViewController {
        let diningService = DefaultDiningService()
        let shareService = KakaoShareService()
        let diningRepository = DefaultDiningRepository(
            diningService: diningService,
            shareService: shareService
        )
        let coreRepository = DefaultCoreRepository(service: DefaultCoreService())
        let abTestRepository = DefaultAbTestRepository(service: DefaultAbTestService())
        let notiReposotiry = DefaultNotiRepository(service: DefaultNotiService())
        let dateProvider = DefaultDateProvider()
        let fetchDiningListUseCase = DefaultFetchDiningListUseCase(diningRepository: diningRepository)
        let shareMenuListUseCase = DefaultShareMenuListUseCase(diningRepository: diningRepository)
        let fetchDiningNotiUseCase = DefaultFetchDiningNotiUseCase(notiRepository: notiReposotiry)
        let changeNotiUseCase = DefaultChangeNotiUseCase(notiRepository: notiReposotiry)
        let fetchOperatingDiningPlacesUseCase = DefaultFetchOperatingDiningPlacesUseCase(repository: diningRepository)
        let reportSoldoutDiningUseCase = DefaultReportSoldoutDiningUseCase(repository: diningRepository)
        let uploadFileUseCase = DefaultUploadFileUseCase(coreRepository: coreRepository)
        let assignAbTestUseCase = DefaultAssignAbTestUseCase(abTestRepository: abTestRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = DiningViewModel(
            dateProvider: dateProvider,
            fetchDiningListUseCase: fetchDiningListUseCase,
            shareMenuListUseCase: shareMenuListUseCase,
            fetchDiningNotiUseCase: fetchDiningNotiUseCase,
            changeNotiUseCase: changeNotiUseCase,
            fetchOperatingDiningPlacesUseCase: fetchOperatingDiningPlacesUseCase,
            reportSoldoutDiningUseCase: reportSoldoutDiningUseCase,
            uploadFileUseCase: uploadFileUseCase,
            assignAbTestUseCase: assignAbTestUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase
        )
        let rootView = DiningView(viewModel: viewModel)
        return DiningHostingController(rootView: rootView)
    }
    
    private func makeShopSummaryViewController(shopId: Int) -> UIViewController {
        let repository = DefaultShopRepository(service: DefaultShopService())
        let fetchShopSummaryUseCase = DefaultFetchShopSummaryUseCase(shopRepository: repository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = ShopSummaryViewModel(
            fetchShopSummaryUseCase: fetchShopSummaryUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase,
            shopId: shopId,
            shopName: nil
        )
        return ShopSummaryViewController(viewModel: viewModel)
    }
}

// MARK: - Action

private extension NotificationViewController {
    @objc func rightBarButtonItemTapped() {
        showPopUpView()
    }
    
    private func showPopUpView() {
        let popUpViewController = NotificationPopUpViewController(
            markAllAsRead: { [weak self] in
                self?.inputSubject.send(.markAllAsRead)
                self?.notificationListView.markAllAsRead()
                self?.inputSubject.send(.logEvent(EventParameter.EventLabel.Home.DA2.mainNotificationListNotificationListReadAllClick, "모두 읽음으로 표시"))
            },
            deleteAll: { [weak self] in
                self?.inputSubject.send(.deleteAllNotifications)
                self?.notificationListView.deleteAll()
                self?.showToastMessage(message: "알림이 삭제되었습니다.")
                self?.inputSubject.send(.logEvent(EventParameter.EventLabel.Home.DA2.mainNotificationListNotificationListDeleteAllClick, "알림 전체 삭제"))
            }
        )
        popUpViewController.modalPresentationStyle = .overFullScreen
        navigationController?.present(
            popUpViewController,
            animated: false
        )
    }
}

// MARK: - Configure

private extension NotificationViewController {
    private func configureNavigationBar() {
        
        let rightBarButtonItem = UIBarButtonItem(
            image: .appImage(asset: .threeCircle),
            style: .plain,
            target: self,
            action: #selector(rightBarButtonItemTapped)
        )
        navigationItem.rightBarButtonItem = rightBarButtonItem
    }
    
    private func configureView() {
        setUpStyles()
        setUpLayouts()
        setUpConstraints()
    }
    
    private func setUpStyles() {
        view.backgroundColor = UIColor.ColorSystem.Neutral.gray0
    }
    
    private func setUpLayouts() {
        view.addSubview(notificationListView)
    }
    
    private func setUpConstraints() {
        notificationListView.snp.makeConstraints {
            $0.top.equalTo(view.safeAreaLayoutGuide.snp.top)
            $0.leading.trailing.bottom.equalToSuperview()
        }
    }
}
