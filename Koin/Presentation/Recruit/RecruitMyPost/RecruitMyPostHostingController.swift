//
//  RecruitMyPostHostingController.swift
//  koin
//
//  Created by 홍기정 on 9/27/26.
//

import SwiftUI

final class RecruitMyPostHostingController: UIHostingController<RecruitMyPostView>, HostingControllerProtocol {

    // MARK: - Initializer
    override init(rootView: RecruitMyPostView) {
        super.init(rootView: rootView)
        bindAction(to: rootView)
        title = "지원자 관리"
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
        case .showToast(let message):
            showToastMessage(message: message)
        case .showApplicant(let recruitmentId, let applicationId):
            showApplicant(
                recruitmentId: recruitmentId,
                applicationId: applicationId
            )
        case .showDirectChat(let recruitmentId, let applicationId):
            showDirectChat(recruitmentId: recruitmentId, applicationId: applicationId)
        case .showChat(let recruitmentId, let chatRoomId):
            showChat(recruitmentId: recruitmentId, chatRoomId: chatRoomId)
        }
    }
}

extension RecruitMyPostHostingController {
    private func showApplicant(recruitmentId: Int, applicationId: Int) {
        let repository = DefaultRecruitRepository(service: DefaultRecruitService())
        let fetchUseCase = DefaultFetchRecruitApplicantUseCase(repository: repository)
        let decideUseCase = DefaultDecideRecruitApplicantUseCase(repository: repository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = RecruitMyPostApplicantViewModel(
            recruitmentId: recruitmentId,
            applicationId: applicationId,
            fetchUseCase: fetchUseCase,
            decideUseCase: decideUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase
        )
        let controller = RecruitMyPostApplicantHostingController(
            rootView: RecruitMyPostApplicantView(viewModel: viewModel)
        )
        navigationController?.pushViewController(controller, animated: true)
    }

    private func showDirectChat(recruitmentId: Int, applicationId: Int) {
        pushRecruitChat(roomSource: .recruitDirect(recruitmentId: recruitmentId, applicationId: applicationId))
    }

    private func showChat(recruitmentId: Int, chatRoomId: Int) {
        pushRecruitChat(roomSource: .recruitTeam(recruitmentId: recruitmentId, chatRoomId: chatRoomId))
    }

    private func pushRecruitChat(roomSource: ChatRoomSource) {
        let viewController = makeChatRoomHostingController(source: roomSource)
        navigationController?.pushViewController(viewController, animated: true)
    }
}

extension RecruitMyPostHostingController {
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
