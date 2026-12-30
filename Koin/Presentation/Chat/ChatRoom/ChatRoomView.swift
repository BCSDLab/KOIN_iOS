//
//  ChatRoomView.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import ExyteChat
import SwiftUI

struct ChatRoomView: ActionBindableView {
    enum Action {
        case updateTitle(ChatRoom)
        case pickImage
        case showImage(String)
        case showToast(String)
        case close(String)
    }

    // MARK: - Properties

    @State private var viewModel: ChatRoomViewModel
    var sendAction: ((Action) -> Void) = { _ in }

    // MARK: - Initializer

    init(viewModel: ChatRoomViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    // MARK: - Body

    var body: some View {
        ExyteChat.ChatView(
            messages: viewModel.displayedMessages,
            chatType: .conversation,
            didSendMessage: { _ in },
            messageBuilder: { params in
                ChatMessageBubble(
                    message: params.message,
                    showsProfile: [.first, .single].contains(params.positionInGroup)
                ) {
                    sendAction(.showImage($0))
                }
            },
            inputViewBuilder: { params in
                ChatInputBar(text: params.text, pickImage: { sendAction(.pickImage) }) {
                    viewModel.execute(.sendText($0))
                }
                .disabled(!viewModel.canSend)
            }
        )
        .enableLoadMoreOlderMessages(
            triggerType: .pixels(0),
            hasMoreToLoad: viewModel.hasMoreOlder,
            handleClosure: { viewModel.execute(.loadOlder) },
            loadingIndicatorBuilder: { ProgressView() }
        )
        .setUpStyles()
        .overlay {
            if viewModel.isLoadFailed {
                ScrollView {
                    Color.clear
                        .containerRelativeFrame(.vertical)
                }
                .refreshable {
                    viewModel.execute(.start)
                    try? await Task.sleep(nanoseconds: 200_000_000)
                }
            }
        }
        .loadingOverlay(viewModel.isLoading)
        .onChange(of: viewModel.room, initial: true) { _, room in
            if let room { sendAction(.updateTitle(room)) }
        }
        .onChange(of: viewModel.toastMessage) { _, toastMessage in
            if let toastMessage {
                sendAction(.showToast(toastMessage))
                viewModel.execute(.didShowToast)
            }
        }
        .onChange(of: viewModel.closeMessage) { _, closeMessage in
            if let closeMessage { sendAction(.close(closeMessage)) }
        }
    }

    // MARK: - Public

    var roomId: String? {
        viewModel.roomId
    }

    func start() {
        viewModel.execute(.start)
    }

    func stop() {
        viewModel.execute(.stop)
    }

    func sendImage(_ data: Data) {
        viewModel.execute(.sendImage(data))
    }

    func blockUser() {
        viewModel.execute(.blockUser)
    }
}

// MARK: - Configuration

extension ExyteChat.ChatView {
    fileprivate func setUpStyles() -> some View {
        showMessageMenuOnLongPress(false)
            .showScrollToBottomButton(true)
            .linkPreviewsEnabled(false)
            .showLastReadIndicator(false)
            .showNetworkConnectionProblem(false)
            .keyboardDismissMode(.interactive)
            .showDateHeaders(true)
            .dateHeaderBuilder { ChatDateHeader(date: $0) }
            .chatTheme(colors: .init(mainBG: .appColor(.neutral0)))
    }
}
