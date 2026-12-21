//
//  RecruitNotificationListViewController.swift
//  koin
//
//  Created by 홍기정 on 8/30/26.
//

import UIKit
import Combine
import SnapKit

final class RecruitNotificationListViewController: UIViewController {
    
    // MARK: - Properties
    private let viewModel: RecruitNotificationListViewModel
    private let inputSubject = PassthroughSubject<RecruitNotificationListViewModel.Input, Never>()
    private var subscriptions = Set<AnyCancellable>()
    private var notificationList: RecruitNotificationList?
    private var isUserTap = true

    // MARK: - UI Components
    private let notificationListView = NotificationListView(behavior: .pagination)

    // MARK: - Initialization
    init(viewModel: RecruitNotificationListViewModel) {
        self.viewModel = viewModel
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

private extension RecruitNotificationListViewController {
    func bind() {
        viewModel.transform(with: inputSubject.eraseToAnyPublisher())
            .receive(on: DispatchQueue.main)
            .sink { [weak self] output in
                guard let self else { return }
                switch output {
                case .updateNotifications(let notificationList):
                    updateNotificationList(notificationList)
                case .showToast(let message):
                    showToastMessage(message: message)
                case .didFinishLoading:
                    notificationListView.stopLoading()
                case .tapNotification(let id):
                    tapNotification(id: id)
                }
            }
            .store(in: &subscriptions)
        
        notificationListView.deletePublisher
            .sink { [weak self] deletion in
                guard let self,
                      let id = Int(deletion.id) else {
                    return
                }
                self.notificationList?.delete(id: id)
                self.inputSubject.send(.deleteNotification(id: id))
                let label: EventLabelType = deletion.isSwipe
                    ? EventParameter.EventLabel.Recruit.teamNotificationNotificationListDeleteSwipe
                    : EventParameter.EventLabel.Recruit.teamNotificationNotificationListDeleteClick
                self.inputSubject.send(.logEvent(label, "알림 삭제"))
            }
            .store(in: &subscriptions)
        
        notificationListView.itemTappedPublisher
            .sink { [weak self] id in
                guard let self,
                      let id = Int(id) else {
                    return
                }
                // 명세 0-1: 푸시로 진입해 자동으로 누른 경우는 제외하고, value는 고정값이다.
                if isUserTap {
                    inputSubject.send(.logEvent(EventParameter.EventLabel.Recruit.teamNotificationNotificationListItemEntryClick, "팀원모집"))
                }
                self.notificationList?.markAsRead(id: id)
                handleNavigation(id: id)
                inputSubject.send(.didTapNotification(id: id))
            }
            .store(in: &subscriptions)

        notificationListView.refreshPublisher
            .sink { [weak self] in
                self?.inputSubject.send(.reload)
            }
            .store(in: &subscriptions)
        
        notificationListView.reachedBottomPublisher
            .sink { [weak self] in
                self?.inputSubject.send(.loadNextPage)
            }
            .store(in: &subscriptions)
    }
}

extension RecruitNotificationListViewController {
    private func updateNotificationList(_ notificationList: RecruitNotificationList) {
        self.notificationList = notificationList

        notificationListView.update(
            items: notificationList.notifications.map {
                $0.toNotificationRowModel()
            },
            hasNextPage: notificationList.hasNextPage
        )
    }

    /// 푸시알림으로 진입한 경우, notificationId 와 일치하는 row 를 탭 처리한다.
    private func tapNotification(id notificationId: Int) {
        guard let indexPath = notificationListView.indexPath(for: notificationId) else {
            return
        }
        isUserTap = false
        defer {
            isUserTap = true
        }
        notificationListView.tapRow(at: indexPath)
    }
    private func handleNavigation(id: Int) {
        guard let notification = notificationList?.notifications.first(where: { $0.id == id }) else {
            return
        }
        switch notification.targetType {
        case .chatRoom:
            if notification.type == .newChatMessage, let applicationId = notification.applicationId {
                navigateToChat(roomSource: .recruitDirect(recruitmentId: notification.recruitmentId, applicationId: applicationId))
            } else if let chatRoomId = notification.chatRoomId {
                navigateToChat(roomSource: .recruitTeam(recruitmentId: notification.recruitmentId, chatRoomId: chatRoomId))
            }
        case .applicantManagement:
            navigateToApplicantManagement(recruitmentId: notification.recruitmentId)
        case .myApplications:
            navigateToMyApplications()
        case .none:
            return
        }
    }
    
    private func navigateToChat(roomSource: ChatRoomSource) {
        let viewController = makeChatRoomHostingController(source: roomSource)
        navigationController?.pushViewController(viewController, animated: true)
    }
    
    private func navigateToApplicantManagement(recruitmentId: Int) {
        let repository = DefaultRecruitRepository(service: DefaultRecruitService())
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = RecruitMyPostViewModel(
            fetchRecruitMyPostDataUseCase: DefaultFetchRecruitMyPostDataUseCase(repository: repository),
            logAnalyticsEventUseCase: logAnalyticsEventUseCase,
            recruitId: recruitmentId
        )
        let controller = RecruitMyPostHostingController(
            rootView: RecruitMyPostView(viewModel: viewModel)
        )
        navigationController?.pushViewController(controller, animated: true)
    }
    
    private func navigateToMyApplications() {
        let repository = DefaultRecruitRepository(service: DefaultRecruitService())
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = RecruitMyApplicationListViewModel(
            fetchRecruitMyApplicationListUseCase: DefaultFetchRecruitMyApplicationListUseCase(repository: repository),
            logAnalyticsEventUseCase: logAnalyticsEventUseCase
        )
        let controller = RecruitMyApplicationListHostingController(
            rootView: RecruitMyApplicationListView(viewModel: viewModel)
        )
        navigationController?.pushViewController(controller, animated: true)
    }
}

extension RecruitNotificationListViewController {
    @objc func rightBarButtonItemTapped() {
        showPopUpView()
    }
    
    private func showPopUpView() {
        let popUpViewController = NotificationPopUpViewController(
            markAllAsRead: { [weak self] in
                self?.inputSubject.send(.logEvent(EventParameter.EventLabel.Recruit.teamNotificationNotificationListReadAllClick, "모두 읽음으로 표시"))
                self?.inputSubject.send(.markAllAsRead)
                self?.notificationList?.markAllAsRead()
                self?.notificationListView.markAllAsRead()
            },
            deleteAll: { [weak self] in
                // 명세 0-5: 빈 목록에서는 보내지 않는다.
                if self?.notificationList?.notifications.isEmpty == false {
                    self?.inputSubject.send(.logEvent(EventParameter.EventLabel.Recruit.teamNotificationNotificationListDeleteAllClick, "알림 전체 삭제"))
                }
                self?.inputSubject.send(.deleteAllNotifications)
                self?.notificationList?.deleteAll()
                self?.notificationListView.deleteAll()
            }
        )
        popUpViewController.modalPresentationStyle = .overFullScreen
        navigationController?.present(
            popUpViewController,
            animated: false
        )
    }
}

private extension RecruitNotificationListViewController {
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

extension RecruitNotificationListViewController {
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
}
