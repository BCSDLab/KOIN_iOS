//
//  SceneDelegate.swift
//  Koin
//
//  Created by 김나훈 on 1/14/24.
//

import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    
    // MARK: - Properties
    var window: UIWindow?
    private(set) var appCoordinator: AppCoordinator?
    private var handledMessageIds: [String] = []
    
    var navigationController: UINavigationController? {
        window?.rootViewController as? UINavigationController
    }
    
    // MARK: - cold start
    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        // cold start
        guard let windowScene = (scene as? UIWindowScene) else { return }
        let window = UIWindow(windowScene: windowScene)
        let navigationController = CustomNavigationController(nibName: nil, bundle: nil)
        window.rootViewController = navigationController
        let appCoordinator = AppCoordinator(navigationController: navigationController)
        self.appCoordinator = appCoordinator
        
        self.window = window
        window.makeKeyAndVisible()
        appCoordinator.start()
        
        // MARK: - 딥링크 Cold Start
        if let userActivity = connectionOptions.userActivities.first(where: { $0.activityType == NSUserActivityTypeBrowsingWeb }),
           let incomingURL = userActivity.webpageURL {
            appCoordinator.handleDeepLink { [weak self] in
                self?.handleIncomingDeepLink(url: incomingURL)
            }
        } else if let urlContext = connectionOptions.urlContexts.first {
            appCoordinator.handleDeepLink { [weak self] in
                self?.handleIncomingDeepLink(url: urlContext.url)
            }
        }
        
        // MARK: - 푸시알림 Cold Start
        if let userInfo = connectionOptions.notificationResponse?.notification.request.content.userInfo {
            appCoordinator.handleDeepLink { [weak self] in
                self?.handleNotificationData(userInfo: userInfo)
            }
        }
    }
    
    // MARK: - 딥링크 (Universal Link) warm start
    func scene(
        _ scene: UIScene,
        continue userActivity: NSUserActivity
    ) {
        guard userActivity.activityType == NSUserActivityTypeBrowsingWeb,
              let incomingURL = userActivity.webpageURL else { return }
        appCoordinator?.handleDeepLink { [weak self] in
            self?.handleIncomingDeepLink(url: incomingURL)
        }
    }
    
    // MARK: - 딥링크 (URI Scheme) warm start
    func scene(
        _ scene: UIScene,
        openURLContexts URLContexts: Set<UIOpenURLContext>
    ) {
        guard let urlContext = URLContexts.first else { return }
        appCoordinator?.handleDeepLink { [weak self] in
            self?.handleIncomingDeepLink(url: urlContext.url)
        }
    }
}

extension SceneDelegate {
    
    private func handleIncomingDeepLink(
        url: URL
    ) {
        // URL 경로가 "/lost-item"인 경우에 처리
        if url.path == "/lost-item" {
            handleLostItemNavigation(navigationController: navigationController)
            return
        }

        // URL 경로가 "/lost-item/{id}"인 경우 분실물 상세로 이동
        if url.pathComponents.count == 3,
           url.pathComponents[1] == "lost-item",
           let lostItemId = Int(url.pathComponents[2]) {
            let viewController = makeLostItemData(lostItemId: lostItemId)
            navigationController?.pushViewController(viewController, animated: true)
            return
        }
        
        // 카카오톡 식단공유
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return }
        
        var parameters: [String: String] = [:]
        components.queryItems?.forEach { queryItem in
            parameters[queryItem.name] = queryItem.value
        }
        
        if let date = parameters["date"], let type = parameters["type"], let place = parameters["place"] {
            handleDiningNavigation(date: date, type: type, place: place, navigationController: navigationController)
            let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
            logAnalyticsEventUseCase.execute(label: EventParameter.EventLabel.Dining.fromExternalCafeteriaEntryKakaoEntryClick, value: "코인으로 이동")
            return
        }
    }
    
    // MARK: - 푸시알림 처리
    func handleNotificationData(userInfo: [AnyHashable: Any]) {
        // Cold Start 푸시알림 중복처리 방지
        guard let messageId = userInfo["gcm.message_id"] as? String,
              !handledMessageIds.contains(messageId) else {
            return
        }
        handledMessageIds.append(messageId)

        if userInfo["notification_type"] as? String == "CHAT_MESSAGE",
           let roomId = userInfo["room_id"] as? String {
            let controller = makeChatRoomHostingController(source: .room(roomId: roomId))
            navigationController?.pushViewController(controller, animated: true)
            return
        }

        // 팀원모집 알림은 aps.category / schemeUri 없이 type, notification_id 로 온다.
        if let type = userInfo["type"] as? String,
           RecruitNotificationType(rawValue: type) != nil {
            guard let notificationId = Int(userInfo["notification_id"] as? String) else {
                return
            }
            let recruitNotificationListViewController = makeRecruitNotificationListViewController(notificationId: notificationId)
            navigationController?.pushViewController(recruitNotificationListViewController, animated: true)
            return
        }

        guard let aps = userInfo["aps"] as? [String: AnyObject],
              let category = aps["category"] as? String,
              let appPath = AppPath(rawValue: category),
              let schemeUri = userInfo["schemeUri"] as? String,
              let parsedQuery = parseQuery(uri: schemeUri) else {
            print("Invalid notification data")
            return
        }
        
        switch appPath {
        case .shop:
            if let shopId = Int(parsedQuery["id"]) {
                let shopSummaryViewController = makeShopSummaryViewController(shopId: shopId)
                navigationController?.pushViewController(shopSummaryViewController, animated: true)
            }
        case .dining:
            let diningViewController = makeDiningViewController()
            navigationController?.pushViewController(diningViewController, animated: true)
        case .chat:
            if let articleId = Int(parsedQuery["articleId"]),
               let chatRoomId = Int(parsedQuery["chatRoomId"]) {
                let chatViewController = makeChatRoomHostingController(
                    source: .lostItem(articleId: articleId, chatRoomId: chatRoomId)
                )
                navigationController?.pushViewController(chatViewController, animated: true)
            }
        case .callvan:
            if let postId = Int(parsedQuery["id"]) {
                let callVanDataViewController = makeCallVanDataViewController(postId: postId)
                navigationController?.pushViewController(callVanDataViewController, animated: true)
            }
        case .callvanChat:
            if let postId = Int(parsedQuery["postId"]) {
                let callVanChatViewController = makeChatRoomHostingController(source: .callVan(postId: postId))
                navigationController?.pushViewController(callVanChatViewController, animated: true)
            }
        case .keyword:
            guard let noticeId = Int(parsedQuery["id"]),
                  let boardId = Int(parsedQuery["board-id"]) else {
                return
            }
            let viewController: UIViewController
            if boardId == 14 {
                viewController = makeLostItemData(lostItemId: noticeId)
            } else {
                viewController = makeNoticeDataViewController(noticeId: noticeId, boardId: boardId)
                // 명세 9-1: 공지 키워드 알림으로 진입. schemeUri: keyword?id=&keyword=&board-id=
                if let keyword = parsedQuery["keyword"] {
                    let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
                    logAnalyticsEventUseCase.execute(label: EventParameter.EventLabel.Notice.fromExternalNoticeDetailKeywordNotificationEntryClick, value: keyword)
                }
            }
            navigationController?.pushViewController(viewController, animated: true)
        }
    }
}

extension SceneDelegate {
    
    private func handleDiningNavigation(
        date: String,
        type: String,
        place: String,
        navigationController: UINavigationController?
    ) {
        let date = {
            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyMMdd"
            dateFormatter.locale = Locale(identifier: "ko_KR")
            return dateFormatter.date(from: date)
        }()
        let type = DiningTypeDto(rawValue: type)?.toDomain()
        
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
            logAnalyticsEventUseCase: logAnalyticsEventUseCase,
            selectedDate: date,
            selectedDiningType: type
        )
        let rootView = DiningView(viewModel: viewModel)
        let diningHostingController = DiningHostingController(rootView: rootView)
        
        navigationController?.pushViewController(diningHostingController, animated: true)
    }
    
    private func makeRecruitNotificationListViewController(notificationId: Int) -> RecruitNotificationListViewController {
        let recruitRepository = DefaultRecruitRepository(service: DefaultRecruitService())
        let fetchRecruitNotificationListUseCase = DefaultFetchRecruitNotificationListUseCase(repository: recruitRepository)
        let markAsReadRecruitNotificationUseCase = DefaultMarkAsReadRecruitNotificationUseCase(repository: recruitRepository)
        let deleteRecruitNotificationUseCase = DefaultDeleteRecruitNotificationUseCase(repository: recruitRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = RecruitNotificationListViewModel(
            fetchRecruitNotificationListUseCase: fetchRecruitNotificationListUseCase,
            markAsReadRecruitNotificationUseCase: markAsReadRecruitNotificationUseCase,
            deleteRecruitNotificationUseCase: deleteRecruitNotificationUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase,
            notificationId: notificationId
        )
        return RecruitNotificationListViewController(viewModel: viewModel)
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
            logAnalyticsEventUseCase: logAnalyticsEventUseCase)
        let callVanDataViewController = CallVanDataViewController(viewModel: viewModel)
        return callVanDataViewController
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

    private func makeLostItemData(lostItemId: Int) -> UIViewController {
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
        return LostItemDataViewController(viewModel: viewModel)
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
    
    private func handleLostItemNavigation(navigationController: UINavigationController?) {
        let userRepository = DefaultUserRepository(service: DefaultUserService())
        let lostItemRepository = DefaultLostItemRepository(service: DefaultLostItemService())
        let checkLoginUseCase = DefaultCheckLoginUseCase(userRepository: userRepository)
        let fetchLostItemListUseCase = DefaultFetchLostItemListUseCase(repository: lostItemRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let fetchMyKeywordUseCase = DefaultFetchLostItemMyKeywordUseCase(repository: lostItemRepository)
        let viewModel = LostItemListViewModel(
            checkLoginUseCase: checkLoginUseCase,
            fetchLostItemListUseCase: fetchLostItemListUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase,
            fetchMyKeywordUseCase: fetchMyKeywordUseCase
        )
        let viewController = LostItemListViewController(viewModel: viewModel)
        navigationController?.pushViewController(viewController, animated: false)
    }
}

extension SceneDelegate {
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
