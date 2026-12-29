//
//  RecruitMyPostListHostingController.swift
//  koin
//
//  Created by 홍기정 on 9/24/26.
//

import SwiftUI

final class RecruitMyPostListHostingController: UIHostingController<RecruitMyPostListView>, HostingControllerProtocol {

    // MARK: - Initializer
    override init(rootView: RecruitMyPostListView) {
        super.init(rootView: rootView)
        bindAction(to: rootView)
        title = "내가 작성한 모집글"
    }
    @MainActor @preconcurrency required dynamic init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Life Cycle
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        configureNavigationBar(style: .newBackground)
    }

    // MARK: - Public
    func execute(action: RootView.Action) {
        switch action {
        case .showFilterBottomSheet(let filterState, let onFilterItemTapped, let onResetTapped, let onApplyTapped):
            showFilterBottomSheet(filterState, onFilterItemTapped, onResetTapped, onApplyTapped)
        case .showToast(let message):
            showToastMessage(message: message)
        case .showRecruitData(let id):
            showRecruitData(id: id)
        case .showChat(let recruitmentId, let chatRoomId):
            showChat(recruitmentId: recruitmentId, chatRoomId: chatRoomId)
        case .showApplicants(let recruitId):
            showApplicants(recruitId: recruitId)
        case .showCloseModal(let recruitId):
            showCloseModal(recruitId: recruitId)
        }
    }
}

extension RecruitMyPostListHostingController: RecruitDataHostingControllerDelegate {
    func delete(id: Int) {
        rootView.delete(id: id)
    }

    private func showRecruitData(id: Int) {
        let repository = DefaultRecruitRepository(service: DefaultRecruitService())
        let fetchUseCase = DefaultFetchRecruitDataUseCase(repository: repository)
        let deleteUseCase = DefaultDeleteRecruitDataUseCase(repository: repository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = RecruitDataViewModel(
            fetchRecruitDataUseCase: fetchUseCase,
            deleteRecruitDataUseCase: deleteUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase,
            recruitId: id
        )
        let controller = RecruitDataHostingController(
            rootView: RecruitDataView(viewModel: viewModel),
            delegate: self
        )
        navigationController?.pushViewController(controller, animated: true)
    }

    private func showChat(recruitmentId: Int, chatRoomId: Int) {
        let viewController = makeChatRoomHostingController(source: .recruitTeam(recruitmentId: recruitmentId, chatRoomId: chatRoomId))
        navigationController?.pushViewController(viewController, animated: true)
    }

    private func showApplicants(recruitId: Int) {
        let repository = DefaultRecruitRepository(service: DefaultRecruitService())
        let fetchRecruitMyPostDataUseCase = DefaultFetchRecruitMyPostDataUseCase(repository: repository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = RecruitMyPostViewModel(
            fetchRecruitMyPostDataUseCase: fetchRecruitMyPostDataUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase,
            recruitId: recruitId
        )
        let controller = RecruitMyPostHostingController(
            rootView: RecruitMyPostView(viewModel: viewModel)
        )
        navigationController?.pushViewController(controller, animated: true)
    }

    private func showCloseModal(recruitId: Int) {
        let onCancelButtonTapped: ()->Void = { [weak self] in
            self?.rootView.makeLogAnalyticsEvent(
                label: EventParameter.EventLabel.Recruit.teamCreatedTeamDeadlineCancelClick,
                value: "취소하기"
            )
        }
        let onCloseButtonTapped: ()->Void = { [weak self] in
            self?.rootView.makeLogAnalyticsEvent(
                label: EventParameter.EventLabel.Recruit.teamCreatedTeamDeadlineConfirmClick,
                value: "마감하기"
            )
            self?.rootView.close(id: recruitId)
        }
        let modalViewController = KoinModalViewController(configuration: .init(
            appearance: .new,
            content: .titles(
                mainTitleText: "해당 모집글을 마감하시겠어요?",
                subTitleText: "마감 후에는 더이상 지원자를 받을 수 없습니다."
            ),
            button: .buttons(
                leftButtonTitle: "취소하기",
                leftButtonAction: onCancelButtonTapped,
                rightButtonTitle: "마감하기",
                rightButtonAction: onCloseButtonTapped
            ),
            layout: .init(width: 320)
        ))
        present(modalViewController, animated: true)
    }
}

extension RecruitMyPostListHostingController {
    private func showFilterBottomSheet(
        _ filterState: RecruitMyPostFilter,
        _ onFilterItemTapped: @escaping (Int, FilterItemModel) -> Bool,
        _ onResetTapped: @escaping () -> Void,
        _ onApplyTapped: @escaping ([FilterGroupModel]) -> Void
    ) {
        let filterBottomSheetView = FilterBottomSheetView(
            groupModels: filterState.toGroupModels(),
            onFilterItemTapped: onFilterItemTapped,
            onResetTapped: onResetTapped,
            onApplyTapped: onApplyTapped
        )
        presentBottomSheet(filterBottomSheetView)
    }
}

extension RecruitMyPostListHostingController {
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
