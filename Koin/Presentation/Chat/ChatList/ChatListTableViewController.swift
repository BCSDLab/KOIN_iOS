//
//  ChatListTableViewController.swift
//  koin
//
//  Created by 김나훈 on 2/18/25.
//

import Combine
import UIKit

final class ChatListTableViewController: UITableViewController {
    
    // MARK: - Properties
    private let viewModel: ChatListTableViewModel
    private let inputSubject: PassthroughSubject<ChatListTableViewModel.Input, Never> = .init()
    private var subscriptions: Set<AnyCancellable> = []
    
    // MARK: - UI Components
    
    private let loadingIndicatorView = UIActivityIndicatorView(style: .medium)
    
    init(viewModel: ChatListTableViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
        navigationItem.title = "쪽지"
    }
    
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Life Cycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        configureView()
        bind()
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: UITableViewCell.identifier)
        tableView.separatorStyle = .none
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(true)
        inputSubject.send(.fetchChatRooms)
        configureNavigationBar(style: .empty)
    }
    
    // MARK: - Bind
    
    private func bind() {
        let outputSubject = viewModel.transform(with: inputSubject.eraseToAnyPublisher())
        
        outputSubject.receive(on: DispatchQueue.main).sink { [weak self] output in
            guard let self else { return }
            switch output {
            case .showChatRoom:
                self.tableView.reloadData()
            }
            self.refreshControl?.endRefreshing()
            self.loadingIndicatorView.stopAnimating()
        }.store(in: &subscriptions)
    }
}

extension ChatListTableViewController {
    
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let room = viewModel.chatList[indexPath.row]
        let viewController = makeChatRoomHostingController(
            source: .room(roomId: room.roomId)
        )
        inputSubject.send(.logEvent(EventParameter.EventLabel.Chat.chatListChatConversationEntryClick, "쪽지"))
        navigationController?.pushViewController(viewController, animated: true)
    }
    override func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        return 84
    }
    
    override func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.chatList.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: UITableViewCell.identifier, for: indexPath)
        let room = viewModel.chatList[indexPath.row]
        cell.contentView.subviews.forEach { $0.removeFromSuperview() }
        let thumbnailContainerView = UIView().then {
            $0.layer.cornerRadius = 12
            $0.clipsToBounds = true
            $0.layer.borderWidth = 1.0
            $0.layer.borderColor = UIColor.appColor(.neutral200).cgColor
        }
        let thumbnailImageView = UIImageView().then {
            $0.contentMode = .scaleAspectFill
            $0.clipsToBounds = true
        }
        let titleLabel = UILabel().then {
            $0.font = UIFont.appFont(.pretendardMedium, size: 14)
            $0.textColor = UIColor.appColor(.neutral800)
            $0.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        }
        let contentLabel = UILabel().then {
            $0.font = UIFont.appFont(.pretendardRegular, size: 12)
            $0.textColor = UIColor.appColor(.neutral500)
        }
        let recentTimeLabel = UILabel().then {
            $0.font = UIFont.appFont(.pretendardRegular, size: 12)
            $0.textColor = UIColor.appColor(.neutral500)
            $0.textAlignment = .right
        }
        let unreadMessageLabel = UILabel().then {
            $0.layer.cornerRadius = 10
            $0.clipsToBounds = true
            $0.backgroundColor = UIColor.appColor(.new500)
            $0.textColor = UIColor.appColor(.neutral0)
            $0.textAlignment = .center
            $0.font = UIFont.appFont(.pretendardMedium, size: 12)
        }
        thumbnailContainerView.addSubview(thumbnailImageView)
        if let url = room.imageUrl {
            thumbnailContainerView.backgroundColor = UIColor.appColor(.neutral100)
            thumbnailImageView.loadImageWithSpinner(from: url)
            thumbnailImageView.snp.remakeConstraints { make in
                make.centerY.centerX.equalToSuperview()
                make.width.height.equalTo(48)
            }
        } else {
            thumbnailContainerView.backgroundColor = UIColor.appColor(.neutral50)
            thumbnailImageView.image = UIImage.appImage(asset: .basicPicture)?.withTintColor(.appColor(.new500), renderingMode: .alwaysOriginal)
            thumbnailImageView.snp.remakeConstraints { make in
                make.centerY.centerX.equalToSuperview()
                make.width.height.equalTo(32)
            }
        }
        titleLabel.text = room.roomName
        contentLabel.text = room.lastMessageIsImage ? "사진을 보냈습니다." : (room.lastMessageContent ?? "")
        recentTimeLabel.text = lastMessageTimeText(room.lastMessageAt)
        unreadMessageLabel.text = String(room.unreadMessageCount)
        unreadMessageLabel.isHidden = room.unreadMessageCount == 0
        
        [thumbnailContainerView, recentTimeLabel, titleLabel, contentLabel, unreadMessageLabel].forEach {
            cell.contentView.addSubview($0)
        }
        thumbnailContainerView.snp.makeConstraints {
            $0.centerY.equalToSuperview()
            $0.leading.equalToSuperview().offset(24)
            $0.width.height.equalTo(48)
        }
        titleLabel.snp.makeConstraints {
            $0.top.equalTo(thumbnailContainerView.snp.top).offset(3)
            $0.leading.equalTo(thumbnailContainerView.snp.trailing).offset(12)
            $0.height.equalTo(22)
            $0.trailing.equalTo(recentTimeLabel.snp.leading).offset(-5)
        }
        contentLabel.snp.makeConstraints {
            $0.top.equalTo(titleLabel.snp.bottom)
            $0.leading.equalTo(titleLabel)
            $0.height.equalTo(20)
            $0.trailing.equalTo(unreadMessageLabel.snp.leading).offset(-5)
        }
        recentTimeLabel.snp.makeConstraints {
            $0.top.equalTo(titleLabel)
            $0.trailing.equalToSuperview().offset(-24)
            $0.height.equalTo(19)
        }
        unreadMessageLabel.snp.makeConstraints {
            $0.centerY.equalTo(contentLabel)
            $0.height.equalTo(20)
            $0.width.greaterThanOrEqualTo(20).priority(.required)
            $0.width.equalTo(unreadMessageLabel.intrinsicContentSize.width + 12).priority(.high)
            $0.trailing.equalTo(recentTimeLabel)
        }
        return cell
    }
    
}

extension ChatListTableViewController {
    
    private func setUpLayOuts() {
        [].forEach {
            view.addSubview($0)
        }
        
    }
    
    private func setUpConstraints() {
    }
    
    private func configureView() {
        setUpLayOuts()
        setUpConstraints()
        setAddTargets()
        tableView.backgroundView = loadingIndicatorView
        loadingIndicatorView.startAnimating()
        self.view.backgroundColor = .appColor(.neutral0)
    }
}

extension ChatListTableViewController {

    private func setAddTargets() {
        refreshControl = UIRefreshControl()
        refreshControl?.addTarget(self, action: #selector(refresh), for: .valueChanged)
    }

    @objc private func refresh() {
        inputSubject.send(.fetchChatRooms)
    }
}

extension ChatListTableViewController {
    private func lastMessageTimeText(_ date: Date?) -> String {
        guard let date else {
            return ""
        }
        let calendar = Calendar.current
        let now = Date()
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone

        if calendar.isDate(date, inSameDayAs: now) {
            formatter.dateFormat = "a h:mm"
        } else if calendar.isDateInYesterday(date) {
            return "어제"
        } else if calendar.isDate(date, equalTo: now, toGranularity: .year) {
            formatter.dateFormat = "MM월 dd일"
        } else {
            formatter.dateFormat = "yyyy년 MM월 dd일"
        }
        return formatter.string(from: date)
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
}
