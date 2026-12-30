//
//  ChatRoomHostingController.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import Combine
import PhotosUI
import SwiftUI
import UIKit

@MainActor
final class ChatRoomHostingController: UIHostingController<ChatRoomView>, HostingControllerProtocol {

    // MARK: - Properties

    var roomId: String? { rootView.roomId }

    private var isVisible = false
    private var subscriptions = Set<AnyCancellable>()

    // MARK: - Initializer

    override init(rootView: ChatRoomView) {
        super.init(rootView: rootView)
        bindAction(to: rootView)
    }

    @MainActor @preconcurrency required dynamic init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Life Cycle

    override func viewDidLoad() {
        super.viewDidLoad()
        bindAppLifecycle()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        configureNavigationBar(style: .empty)
        isVisible = true
        rootView.start()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        isVisible = false
        rootView.stop()
    }

    // MARK: - Execute

    func execute(action: ChatRoomView.Action) {
        switch action {
        case .updateTitle(let room):
            configureTitle(room)
            configureRightBarButton(room)
        case .pickImage:
            presentImagePicker()
        case .showImage(let url):
            presentZoomedImage(url: url)
        case .showToast(let message):
            showToastMessage(message: message, bottomInset: 60)
        case .close(let message):
            close(message: message)
        }
    }
}

extension ChatRoomHostingController {

    // MARK: - App Lifecycle

    private func bindAppLifecycle() {
        NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)
            .sink { [weak self] _ in
                guard let self,
                      isVisible else {
                    return
                }
                rootView.start()
            }
            .store(in: &subscriptions)
        NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)
            .sink { [weak self] _ in
                self?.rootView.stop()
            }
            .store(in: &subscriptions)
    }
}

extension ChatRoomHostingController {

    // MARK: - Navigation Bar

    private func configureTitle(_ room: ChatRoom) {
        // 방 이름
        let titleLabel = UILabel()
        titleLabel.text = room.roomName
        titleLabel.font = .appFont(.pretendardMedium, size: 15)
        titleLabel.textColor = .appColor(.neutral800)

        let stack = UIStackView(arrangedSubviews: [titleLabel])
        stack.alignment = .center
        stack.spacing = 4
        // 인원 표시
        if (room.domainType == .callVan || room.roomType == .group),
           let count = room.memberCount,
           let maximum = room.maxMemberCount {
            let icon = UIImageView(image: UIImage.appImage(asset: .callVanListPeople)?.withRenderingMode(.alwaysTemplate))
            icon.tintColor = .appColor(.neutral600)
            icon.translatesAutoresizingMaskIntoConstraints = false
            NSLayoutConstraint.activate([
                icon.widthAnchor.constraint(equalToConstant: 16),
                icon.heightAnchor.constraint(equalToConstant: 16)
            ])
            let members = UILabel()
            members.text = "\(count)/\(maximum)"
            members.font = .appFont(.pretendardRegular, size: 12)
            members.textColor = .appColor(.neutral600)
            icon.setContentCompressionResistancePriority(.required, for: .horizontal)
            members.setContentCompressionResistancePriority(.required, for: .horizontal)
            stack.addArrangedSubview(icon)
            stack.addArrangedSubview(members)
        }
        navigationItem.titleView = stack
    }

    private func configureRightBarButton(_ room: ChatRoom) {
        guard room.domainType == .lostItem else {
            navigationItem.rightBarButtonItem = nil
            return
        }
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            image: UIImage.appImage(asset: .threeCircle),
            style: .plain,
            target: self,
            action: #selector(presentBlockCheckModal)
        )
    }
}

extension ChatRoomHostingController {

    // MARK: - Image

    private func presentZoomedImage(url: String) {
        let zoomedImageViewController = ZoomedImageViewControllerB(shouldShowTitle: false)
        zoomedImageViewController.configure(url: url)
        present(zoomedImageViewController, animated: true)
    }
}

extension ChatRoomHostingController: PHPickerViewControllerDelegate {

    // MARK: - Image Picker

    private func presentImagePicker() {
        view.endEditing(true)
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = 1
        let pickerViewController = PHPickerViewController(configuration: configuration)
        pickerViewController.delegate = self
        present(pickerViewController, animated: true)
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let provider = results.first?.itemProvider,
              provider.canLoadObject(ofClass: UIImage.self) else {
            return
        }
        Task { [weak self] in
            let data = await withCheckedContinuation { continuation in
                provider.loadObject(ofClass: UIImage.self) { image, _ in
                    continuation.resume(returning: (image as? UIImage)?.jpegData(compressionQuality: 0.5))
                }
            }
            guard let data else {
                return
            }
            self?.rootView.sendImage(data)
        }
    }
}

extension ChatRoomHostingController {

    // MARK: - Block

    @objc private func presentBlockCheckModal() {
        view.endEditing(true)
        let blockCheckModalViewController = LostItemBlockCheckModalViewController { [weak self] in
            self?.presentBlockConfirmModal()
        }
        blockCheckModalViewController.modalPresentationStyle = .overFullScreen
        present(blockCheckModalViewController, animated: false)
    }

    private func presentBlockConfirmModal() {
        let modalViewController = KoinModalViewController(configuration: .init(
            appearance: .new,
            content: .titles(
                mainTitleText: "이 사용자를 차단하시겠습니까?",
                subTitleText: "쪽지 수신 및 발신이 모두 차단됩니다."
            ),
            button: .buttons(
                leftButtonTitle: "닫기",
                rightButtonTitle: "차단하기",
                rightButtonAction: { [weak self] in self?.rootView.blockUser() }
            )
        ))
        present(modalViewController, animated: true)
    }

    private func close(message: String) {
        showToastMessage(message: message)
        navigationController?.popViewController(animated: true)
    }
}
