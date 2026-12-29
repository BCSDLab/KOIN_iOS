//
//  LostItemDataViewController.swift
//  koin
//
//  Created by 홍기정 on 1/18/26.
//

import Combine
import Then
import UIKit

protocol LostItemDataViewControllerDelegate: AnyObject {
    func updateState(foundDataId id: Int)
    func updateState(reportedDataId id: Int)
    func updateState(deletedId id: Int)
    func updateState(updatedId id: Int, lostItemData: LostItemData)
}

final class LostItemDataViewController: UIViewController {

    // MARK: - Properties
    private let viewModel: LostItemDataViewModel
    private let inputSubject = PassthroughSubject<LostItemDataViewModel.Input, Never>()
    private var subscription: Set<AnyCancellable> = []
    weak var delegate: LostItemDataViewControllerDelegate?
    
    // MARK: - UI Components
    private let scrollView = UIScrollView().then {
        $0.showsVerticalScrollIndicator = false
        $0.contentInsetAdjustmentBehavior = .never
    }
    private let scrollContentView = UIView()
    private let headerView = LostItemDataHeaderView()
    private let contentView = LostItemDataContentView()
    private let buttonsView = LostItemDataButtonsView()
    private let recentHeaderView = LostItemDataRecentHeaderView()
    private let lostItemDataTableView = LostItemDataRecentTableView().then {
        $0.contentInsetAdjustmentBehavior = .never
    }
    
    // MARK: - Initializer
    init(viewModel: LostItemDataViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "분실물"
        configureView()
        bind()
        inputSubject.send(.loadList)
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        configureNavigationBar(style: .empty)
        inputSubject.send(.loadData)
    }
    
    private func bind() {
        viewModel.transform(with: inputSubject.eraseToAnyPublisher()).sink { [weak self] output in
            guard let self else { return }
            switch output {
            case .updateData(let lostItemData):
                self.headerView.configure(lostItemData: lostItemData)
                self.contentView.configure(images: lostItemData.images, content: lostItemData.content, organization: lostItemData.organization)
                self.buttonsView.configure(isMine: lostItemData.isMine, isOrganization: (lostItemData.organization != nil), isFound: lostItemData.isFound, type: lostItemData.type)
            case .updateList(let lostItemListData):
                self.lostItemDataTableView.configure(lostItemListData: lostItemListData)
            case .appendList(let lostItemListData):
                self.lostItemDataTableView.appendList(lostItemListData: lostItemListData)
            case .showToast(let message):
                self.showToastMessage(message: message)
            case .changeState(let id):
                self.delegate?.updateState(foundDataId: id)
                self.headerView.changeState()
                self.buttonsView.changeState()
                self.lostItemDataTableView.updateState(foundDataId: id)
            case .deletedData(let id):
                self.delegate?.updateState(deletedId: id)
                self.lostItemDataTableView.updateState(deletedId: id)
            case .popViewController:
                self.navigationController?.popViewController(animated: true)
            case .checkedLogin((let option, let isLoggedIn)):
                switch option {
                case .chat:
                    if !isLoggedIn { showLoginToChatModal() }
                case .report:
                    isLoggedIn ? navigateToReport() : showLoginToReportModal()
                }
            case .navigateToChat(let createChatRoomResponse):
                navigateToChat(createChatRoomResponse)
            }
        }.store(in: &subscription)
        
        lostItemDataTableView.cellTappedPublisher.sink { [weak self] id in
            let userRepository = DefaultUserRepository(service: DefaultUserService())
            let lostItemRepository = DefaultLostItemRepository(service: DefaultLostItemService())
            let chatRepository = DefaultLostItemRepository(service: DefaultLostItemService())
            let checkLoginUseCase = DefaultCheckLoginUseCase(userRepository: userRepository)
            let fetchLostItemDataUseCase = DefaultFetchLostItemDataUseCase(repository: lostItemRepository)
            let fetchLostItemListUseCase = DefaultFetchLostItemListUseCase(repository: lostItemRepository)
            let changeLostItemStateUseCase = DefaultChangeLostItemStateUseCase(repository: lostItemRepository)
            let createChatRoomUseCase = DefaultLostItemCreateChatRoomUseCase(chatRepository: chatRepository)
            let deleteLostItemUseCase = DefaultDeleteLostItemUseCase(repository: lostItemRepository)
            let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
            let viewModel = LostItemDataViewModel(
                checkLoginUseCase: checkLoginUseCase,
                fetchLostItemDataUseCase: fetchLostItemDataUseCase,
                fetchLostItemListUseCase: fetchLostItemListUseCase,
                changeLostItemStateUseCase: changeLostItemStateUseCase,
                deleteLostItemUseCase: deleteLostItemUseCase,
                createChatRoomUseCase: createChatRoomUseCase,
                logAnalyticsEventUseCase: logAnalyticsEventUseCase,
                id: id)
            let viewController = LostItemDataViewController(viewModel: viewModel)
            viewController.delegate = self
            self?.navigationController?.pushViewController(viewController, animated: true)
        }.store(in: &subscription)
        
        contentView.imageTapPublisher.sink { [weak self] imageUrls, indexPath in
            guard let self else { return }
            let viewController = ZoomedImageViewControllerB()
            viewController.configure(
                urls: imageUrls,
                selectedIndex: indexPath.row)
            navigationController?.present(viewController, animated: true)
        }.store(in: &subscription)
        
        buttonsView.listButtonTappedPublisher.sink { [weak self] in
            self?.popToLostItemListViewController()
        }.store(in: &subscription)
        
        buttonsView.deleteButtonTappedPublisher.sink { [weak self] in
            guard let self, let type = viewModel.type else { return }
            inputSubject.send(.logEvent(EventParameter.EventLabel.LostItem.lostItemDetailLostItemDeleteOpenClick, "\(type.description)물"))
            showDeleteModal()
        }.store(in: &subscription)
        
        buttonsView.editButtonTappedPublisher.sink { [weak self] in
            self?.navigateToEdit()
        }.store(in: &subscription)
        
        buttonsView.changeStateButtonTappedPublisher.sink { [weak self] in
            guard let self, let type = viewModel.type else { return }
            inputSubject.send(.logEvent(EventParameter.EventLabel.LostItem.lostItemDetailLostItemStatusOpenClick, "\(type.description)물"))
            self.showChangeStateModal()
        }.store(in: &subscription)
        
        buttonsView.chatButtonTappedPublisher.sink { [weak self] in
            guard let self, let type = viewModel.type else { return }
            inputSubject.send(.logEvent(EventParameter.EventLabel.LostItem.lostItemDetailLostItemMessageEntryClick, "\(type.description)물 쪽지 보내기"))
            inputSubject.send(.checkLogIn(.chat))
        }.store(in: &subscription)
        
        buttonsView.reportButtonTappedPublisher.sink { [weak self] in
            self?.inputSubject.send(.logEvent(EventParameter.EventLabel.LostItem.lostItemDetailLostItemReportEntryClick, "신고하기"))
            self?.inputSubject.send(.checkLogIn(.report))
        }.store(in: &subscription)
        
        lostItemDataTableView.loadMoreListPublisher.sink { [weak self] in
            self?.inputSubject.send(.loadMoreList)
        }.store(in: &subscription)
    }
}

extension LostItemDataViewController: EditLostItemViewControllerDelegate {
    
    func updateData(lostItemData: LostItemData) {
        headerView.configure(lostItemData: lostItemData)
        contentView.configure(images: lostItemData.images, content: lostItemData.content, organization: lostItemData.organization)
        buttonsView.configure(isMine: lostItemData.isMine, isOrganization: lostItemData.organization != nil, isFound: lostItemData.isFound, type: lostItemData.type)
        delegate?.updateState(updatedId: viewModel.id, lostItemData: lostItemData)
    }
}

extension LostItemDataViewController: LostItemDataViewControllerDelegate, ReportLostItemViewControllerDelegate {
    
    func updateState(foundDataId id: Int) {
        delegate?.updateState(foundDataId: id)
        lostItemDataTableView.updateState(foundDataId: id)
    }
    
    func updateState(reportedDataId id: Int) {        
        delegate?.updateState(reportedDataId: id)
        lostItemDataTableView.updateState(reportedDataId: id)
    }
    
    func updateState(deletedId id: Int) {
        delegate?.updateState(deletedId: id)
        lostItemDataTableView.updateState(deletedId: id)
    }
    
    func updateState(updatedId id: Int, lostItemData: LostItemData) {
        delegate?.updateState(updatedId: id, lostItemData: lostItemData)
        lostItemDataTableView.updateState(updatedId: id, lostItemData: lostItemData)
    }
}

extension LostItemDataViewController {
    
    private func popToLostItemListViewController() {
        if let lostItemListViewController = navigationController?.viewControllers.first(where: {
            $0 is LostItemListViewController
        }) {
            navigationController?.popToViewController(lostItemListViewController, animated: true)
        }
        
        else {
            guard let lostItemDataIndex = navigationController?.viewControllers.firstIndex(where: {
                $0 is LostItemDataViewController
            }) else {
                return
            }
            guard let navigationController else { return }
            let viewControllersToKeep = Array(navigationController.viewControllers.prefix(upTo: lostItemDataIndex))
            let userRepository = DefaultUserRepository(service: DefaultUserService())
            let lostItemRepository = DefaultLostItemRepository(service: DefaultLostItemService())
            let checkLoginUseCase = DefaultCheckLoginUseCase(userRepository: userRepository)
            let fetchLostItemListUseCase = DefaultFetchLostItemListUseCase(repository: lostItemRepository)
            let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
            let fetchMyKeywordUseCase = DefaultFetchLostItemMyKeywordUseCase(repository: lostItemRepository)
            let lostItemListViewController = LostItemListViewController(
                viewModel: LostItemListViewModel(
                    checkLoginUseCase: checkLoginUseCase,
                    fetchLostItemListUseCase: fetchLostItemListUseCase,
                    logAnalyticsEventUseCase: logAnalyticsEventUseCase,
                    fetchMyKeywordUseCase: fetchMyKeywordUseCase
                )
            )
            navigationController.setViewControllers(
                viewControllersToKeep + [lostItemListViewController, self],
                animated: false
            )
            navigationController.popViewController(animated: false)
        }
    }
    
    private func showDeleteModal() {
        let onRightButtonTapped: ()->Void = { [weak self] in
            self?.inputSubject.send(.deleteData)
            self?.inputSubject.send(.logEvent(EventParameter.EventLabel.LostItem.lostItemDetailLostItemDeleteConfirmClick, "확인"))
        }
        let modalViewController = KoinModalViewController(configuration: .init(
            appearance: .new,
            content: .singleTitle(text: "삭제 시 되돌릴 수 없습니다.\n게시글을 삭제하시겠습니까?"),
            button: .buttons(
                leftButtonTitle: "취소",
                rightButtonTitle: "확인",
                rightButtonAction: onRightButtonTapped
            )
        ))
        navigationController?.present(modalViewController, animated: true)
    }
    
    private func navigateToEdit() {
        let service = DefaultLostItemService()
        let repository = DefaultLostItemRepository(service: service)
        let updateLostItemUseCase = DefaultUpdateLostItemUseCase(repository: repository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        guard let lostItemData = viewModel.lostItemData else {
            return
        }
        inputSubject.send(.logEvent(EventParameter.EventLabel.LostItem.lostItemDetailLostItemEditEntryClick, "\(lostItemData.type.description)물"))
        let viewModel = EditLostItemViewModel(updateLostItemUseCase: updateLostItemUseCase, lostItemData: lostItemData, logAnalyticsEventUseCase: logAnalyticsEventUseCase)
        let viewController = EditLostItemViewController(viewModel: viewModel)
        viewController.delegate = self
        navigationController?.pushViewController(viewController, animated: true)
    }
    
    private func showChangeStateModal() {
        let onRightButtonTapped: ()->Void = { [weak self] in
            guard let self, let type = viewModel.type else { return }
            inputSubject.send(.changeState(viewModel.id))
            inputSubject.send(.logEvent(EventParameter.EventLabel.LostItem.lostItemDetailLostItemStatusFoundConfirmClick, "\(type.description)물"))
        }
        let modalViewController = KoinModalViewController(configuration: .init(
            appearance: .new,
            content: .singleTitle(text: "상태 변경 시 되돌릴 수 없습니다.\n찾음으로 변경하시겠습니까?"),
            button: .buttons(
                leftButtonTitle: "취소",
                rightButtonTitle: "확인",
                rightButtonAction: onRightButtonTapped
            )
        ))
        navigationController?.present(modalViewController, animated: true)
    }
    
    private func navigateToChat(_ createChatRoomResponse: LostItemCreateChatRoomResponse) {
        let viewController = makeChatRoomHostingController(
            source: .lostItem(articleId: createChatRoomResponse.articleId, chatRoomId: createChatRoomResponse.chatRoomId)
        )
        navigationController?.pushViewController(viewController, animated: true)
    }
    
    private func showLoginToChatModal() {
        let onLeftButtonTapped: ()->Void = { [weak self] in
            self?.inputSubject.send(.logEvent(EventParameter.EventLabel.LostItem.lostItemDetailLoginPopupCloseClick, "닫기"))
        }
        let onRightButtonTapped: ()->Void = { [weak self] in
            self?.inputSubject.send(.logEvent(EventParameter.EventLabel.LostItem.lostItemDetailLoginPopupLoginEntryClick, "로그인하기"))
            
            let userRepository = DefaultUserRepository(service: DefaultUserService())
            let analyticsRepository = GA4AnalyticsRepository(service: GA4AnalyticsService())
            let notiRepository = DefaultNotiRepository(service: DefaultNotiService())
            let loginUseCase = DefaultLoginUseCase(userRepository: userRepository)
            let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: analyticsRepository)
            let fetchUserDataUseCase = DefaultFetchUserDataUseCase(userRepository: userRepository)
            let sendDeviceTokenIfNeededUseCase = DefaultSendDeviceTokenIfNeededUseCase(
                userRepository: userRepository,
                notiRepository: notiRepository
            )
            let viewModel = LoginViewModel(
                loginUseCase: loginUseCase,
                logAnalyticsEventUseCase: logAnalyticsEventUseCase,
                fetchUserDataUseCase: fetchUserDataUseCase,
                sendDeviceTokenIfNeededUseCase: sendDeviceTokenIfNeededUseCase
            )
            let loginViewController = LoginViewController(viewModel: viewModel)
            self?.navigationController?.pushViewController(loginViewController, animated: true)
        }
        let modalViewController = KoinModalViewController(configuration: .init(
            appearance: .new,
            content: .titles(
                mainTitleText: "쪽지를 보내려면\n로그인이 필요해요.",
                subTitleText: "로그인 후 대화를 시작하세요!"
            ),
            button: .buttons(
                leftButtonTitle: "닫기",
                leftButtonAction: onLeftButtonTapped,
                rightButtonTitle: "로그인하기",
                rightButtonAction: onRightButtonTapped
            )
        ))
        navigationController?.present(modalViewController, animated: true)
    }
    
    private func showLoginToReportModal() {
        let onRightButtonTapped: ()->Void = { [weak self] in
            let userRepository = DefaultUserRepository(service: DefaultUserService())
            let analyticsRepository = GA4AnalyticsRepository(service: GA4AnalyticsService())
            let notiRepository = DefaultNotiRepository(service: DefaultNotiService())
            let loginUseCase = DefaultLoginUseCase(userRepository: userRepository)
            let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: analyticsRepository)
            let fetchUserDataUseCase = DefaultFetchUserDataUseCase(userRepository: userRepository)
            let sendDeviceTokenIfNeededUseCase = DefaultSendDeviceTokenIfNeededUseCase(
                userRepository: userRepository,
                notiRepository: notiRepository
            )
            let viewModel = LoginViewModel(
                loginUseCase: loginUseCase,
                logAnalyticsEventUseCase: logAnalyticsEventUseCase,
                fetchUserDataUseCase: fetchUserDataUseCase,
                sendDeviceTokenIfNeededUseCase: sendDeviceTokenIfNeededUseCase
            )
            let loginViewController = LoginViewController(viewModel: viewModel)
            self?.navigationController?.pushViewController(loginViewController, animated: true)
        }
        let modalViewController = KoinModalViewController(configuration: .init(
            appearance: .new,
            content: .titles(
                mainTitleText: "게시글을 신고하려면\n로그인이 필요해요.",
                subTitleText: "로그인 후 이용해주세요."
            ),
            button: .buttons(
                leftButtonTitle: "닫기",
                rightButtonTitle: "로그인하기",
                rightButtonAction: onRightButtonTapped
            )
        ))
        navigationController?.present(modalViewController, animated: true)
    }
    
    private func navigateToReport() {
        let viewModel = ReportLostItemViewModel(noticeId: viewModel.id)
        let viewController = ReportLostItemViewController(viewModel: viewModel)
        viewController.delegate = self
        navigationController?.pushViewController(viewController, animated: true)
    }
}

extension LostItemDataViewController {
    
    private func setUpLayouts() {
        [headerView, contentView, buttonsView, recentHeaderView, lostItemDataTableView].forEach {
            scrollContentView.addSubview($0)
        }
        [scrollContentView].forEach {
            scrollView.addSubview($0)
        }
        [scrollView].forEach {
            view.addSubview($0)
        }
    }
    
    private func setUpConstraints() {
        scrollView.snp.makeConstraints {
            $0.top.equalTo(view.safeAreaLayoutGuide)
            $0.leading.trailing.bottom.equalToSuperview()
        }
        scrollContentView.snp.makeConstraints {
            $0.edges.equalTo(scrollView)
            $0.width.equalTo(scrollView)
            $0.height.greaterThanOrEqualTo(scrollView.snp.height)
        }
        
        headerView.snp.makeConstraints {
            $0.top.leading.trailing.equalTo(scrollContentView)
        }
        contentView.snp.makeConstraints {
            $0.top.equalTo(headerView.snp.bottom)
            $0.leading.trailing.equalTo(scrollContentView)
        }
        buttonsView.snp.makeConstraints {
            $0.top.equalTo(contentView.snp.bottom)
            $0.leading.trailing.equalTo(scrollContentView)
        }
        recentHeaderView.snp.makeConstraints {
            $0.top.equalTo(buttonsView.snp.bottom)
            $0.leading.trailing.equalTo(scrollContentView)
            $0.height.equalTo(54)
        }
        lostItemDataTableView.snp.makeConstraints {
            $0.top.equalTo(recentHeaderView.snp.bottom)
            $0.leading.trailing.bottom.equalTo(scrollContentView)
            $0.height.greaterThanOrEqualTo(lostItemDataTableView.rowHeight * 4.6)
        }
    }
    
    private func configureView() {
        setUpLayouts()
        setUpConstraints()
        view.backgroundColor = .appColor(.neutral0)
    }
}

extension LostItemDataViewController {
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
