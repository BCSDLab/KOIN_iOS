//
//  RecruitMyPostApplicantHostingController.swift
//  koin
//
//  Created by 홍기정 on 9/28/26.
//

import SwiftUI

final class RecruitMyPostApplicantHostingController: UIHostingController<RecruitMyPostApplicantView>, HostingControllerProtocol {

    // MARK: - Initializer
    override init(rootView: RecruitMyPostApplicantView) {
        super.init(rootView: rootView)
        bindAction(to: rootView)
        title = "지원자 상세"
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
        case .showDecisionModal(let decision, let onCancelTapped, let onDecideTapped):
            showDecisionModal(decision, onCancelTapped, onDecideTapped)
        case .showDirectChat(let recruitmentId, let applicationId):
            showDirectChat(recruitmentId: recruitmentId, applicationId: applicationId)
        case .showToast(let message):
            showToastMessage(message: message, bottomInset: 80)
        }
    }
}

extension RecruitMyPostApplicantHostingController {
    private func showDecisionModal(
        _ decision: RecruitApplicantDecision,
        _ onCancelTapped: @escaping () -> Void,
        _ onDecideTapped: @escaping () -> Void
    ) {
        let modalViewController = KoinModalViewController(configuration: .init(
            appearance: .new,
            content: .titles(
                mainTitleText: "해당 지원자를 \(decision.rawValue)하시겠어요?",
                subTitleText: "\(decision.rawValue) 후에는 '\(decision.rawValue)' 상태로 변경되며\n지원자에게 \(decision.rawValue) 알림이 전송됩니다.",
            ),
            button: .buttons(
                leftButtonTitle: "취소하기",
                leftButtonAction: onCancelTapped,
                rightButtonTitle: "\(decision.rawValue)하기",
                rightButtonAction: onDecideTapped
            )
        ))
        present(modalViewController, animated: true)
    }

    private func showDirectChat(recruitmentId: Int, applicationId: Int) {
        let viewController = makeChatRoomHostingController(source: .recruitDirect(recruitmentId: recruitmentId, applicationId: applicationId))
        navigationController?.pushViewController(viewController, animated: true)
    }
}

extension RecruitMyPostApplicantHostingController {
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
