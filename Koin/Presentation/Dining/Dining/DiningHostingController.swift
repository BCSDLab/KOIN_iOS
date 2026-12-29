//
//  DiningHostingController.swift
//  koin
//
//  Created by 홍기정 on 10/5/26.
//

import SwiftUI
import AVFoundation
import UniformTypeIdentifiers
import SnapKit
import Then

@MainActor
protocol DiningHostingControllerCoordinator: AnyObject {
    func showCoopShop()
    func showNotiBottomSheet(
        initialValue: DiningNoti,
        onSoldOutSwitchToggled: @escaping (Bool) -> Void,
        onImageUploadSwitchToggled: @escaping (Bool) -> Void
    )
    func showReportModal(contentView: DiningReportModalView)
    func dismissReportModal()
    func showZoomedImage(url: String)
    func takePhoto(completion: @escaping (UIImage?) -> Void)
}

final class DiningHostingController: UIHostingController<DiningView>, HostingControllerProtocol {
    
    // MARK: - Properties
    // Coordinator 전환 중: 로그인 경로의 탭바와 딥링크·푸시는 아직 coordinator 없이 식단 화면을 만든다. 로그인 단계·마지막 단계에서 coordinator가 없을 때의 직접 이동 코드와 함께 제거한다.
    private weak var coordinator: DiningHostingControllerCoordinator?

    // MARK: - Modal
    private var modalView: DiningReportModalView?
    
    // MARK: - UI Components
    private lazy var reportButton: UIButton = {
        var configuration = UIButton.Configuration.filled()
        configuration.attributedTitle = AttributedString(
            "품절 제보",
            attributes: AttributeContainer([
                .font: UIFont.setFont(.captionStronger),
                .foregroundColor : UIColor.appColor(.neutral0)
            ]))
        configuration.contentInsets = NSDirectionalEdgeInsets(top: 7, leading: 14, bottom: 7, trailing: 14)
        configuration.cornerStyle = .capsule
        configuration.background.backgroundColor = UIColor.ColorSystem.Primary.purple700
        
        let button = UIButton(configuration: configuration)
        button.addTarget(self, action: #selector(didTapReportButton), for: .touchUpInside)
        return button
    }()
    private lazy var reportBarButton = UIBarButtonItem(customView: reportButton)
    private lazy var coopInfoBarButton = UIBarButtonItem(
        image: .appImage(asset: .coopInfo),
        style: .plain,
        target: self,
        action: #selector(didTapCoopInfoButton)
    )
    private lazy var reportTooltipImageView = CancelableImageView().then {
        if let image = UIImage.appImage(asset: DiningReportAbTest.nav.imageAsset) {
            $0.setUpImage(image: image)
        }
        $0.isHidden = true
        $0.onXButtonTapped = didTapCloseReportTooltip
        $0.onImageTapped = didTapReportButton
    }
    
    // MARK: - Initializer
    init(
        rootView: DiningView,
        coordinator: DiningHostingControllerCoordinator? = nil
    ) {
        self.coordinator = coordinator
        super.init(rootView: rootView)
        bindAction(to: rootView)
    }
    @MainActor @preconcurrency required dynamic init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Life Cycle
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "식단"
        configureNavigationBar()
        configureView()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateReportTooltipPosition()
    }
    
    // MARK: - Execute
    func execute(action: RootView.Action) {
        switch action {
        case .showToastMessage(let message):
            showToastMessage(message: message)
        case .showReportBarButton:
            showReportBarButton()
        case .showReportBarButtonTooltip:
            showReportBarButtonTooltip()
        case .showReportModal(let selectedPlace):
            showReportModal(selectedPlace: selectedPlace)
        case .didFinishReporting:
            if let coordinator {
                coordinator.dismissReportModal()
                return
            }
            dismiss(animated: true)
        case .showZoomedImage(let imageUrl):
            showZoomedImage(imageUrl: imageUrl)
        case .presentNotiBottomSheet(let initialValue):
            presentNotiBottomSheet(initialValue)
        }
    }
}

extension DiningHostingController {
    private func configureNavigationBar() {
        configureNavigationBar(style: .empty)
        navigationItem.setRightBarButtonItems([coopInfoBarButton], animated: true)
    }
    
    private func showReportBarButton() {
        let rightBarButtonItems = [coopInfoBarButton, reportBarButton]
        navigationItem.setRightBarButtonItems(rightBarButtonItems, animated: true)
    }
    
    private func showReportBarButtonTooltip() {
        reportTooltipImageView.isHidden = false
    }
    
    private func updateReportTooltipPosition() {
        guard navigationItem.rightBarButtonItems?.contains(reportBarButton) == true else {
            return
        }
        let reportButtonRect = reportButton.convert(
            reportButton.bounds,
            to: view
        )
        
        reportTooltipImageView.frame.origin = CGPoint(
            x: reportButtonRect.minX - 171 + 38 + 22,
            y: reportButtonRect.maxY + 5
        )
    }
    
    @objc private func didTapReportButton() {
        if let reportAbTestName {
            rootView.makeLogAnalyticsEvent(
                label: EventParameter.EventLabel.Dining.SoldOutReport.cafeteriaDiningSoldoutStart,
                value: reportAbTestName,
                category: .click
            )
        }
        showReportModal(selectedPlace: nil)
    }
    
    @objc private func didTapCoopInfoButton() {
        rootView.makeLogAnalyticsEvent(
            label: EventParameter.EventLabel.Dining.cafeteriaCafeteriaInfoEntryClick,
            value: "학생식당정보"
        )
        if let coordinator {
            coordinator.showCoopShop()
            return
        }
        navigateToCoopInfo()
    }

    private func didTapCloseReportTooltip() {
        reportTooltipImageView.removeFromSuperview()
        rootView.didTapCloseReportTooltip()
    }
}

extension DiningHostingController {
    private func onCompleteButtonTapped(_ request: DiningReportRequest) {
        rootView.didTapReport(request)
    }
}

extension DiningHostingController {
    private func configureView() {
        view.addSubview(reportTooltipImageView)
        
        reportTooltipImageView.snp.makeConstraints {
            $0.width.equalTo(171)
            $0.height.equalTo(62)
        }
    }
}

extension DiningHostingController {
    private func navigateToCoopInfo() {
        let diningRepository = DefaultDiningRepository(
            diningService: DefaultDiningService(),
            shareService: KakaoShareService()
        )
        let fetchCoopShopListUseCase = DefaultFetchCoopShopListUseCase(diningRepository: diningRepository)
        let viewModel = DiningNoticeViewModel(fetchCoopShopListUseCase: fetchCoopShopListUseCase)
        let viewController = DiningNoticeViewController(viewModel: viewModel)
        navigationController?.pushViewController(viewController, animated: true)
    }
    
    private func showReportModal(selectedPlace: DiningPlace?) {
        let operatingPlaces = rootView.operatingPlaces
        guard operatingPlaces.contains(where: { $0.id != nil }) else {
            showToastMessage(message: "학생식당 운영시간이 아닙니다.")
            return
        }
        self.modalView = makeModalView(
            operatingPlaces: operatingPlaces,
            selectedPlace: selectedPlace
        )
        presentReportModalViewController()
    }
    
    private func makeModalView(
        operatingPlaces: [(place: DiningPlace, id: Int?)],
        selectedPlace: DiningPlace?
    ) -> DiningReportModalView {
        return DiningReportModalView(
            operatingPlaces: operatingPlaces,
            onDismissButtonTapped: { [weak self] in
                guard let self else {
                    return
                }
                if let reportAbTestName, let selectedPlace = modalView?.selectedPlace {
                    rootView.makeLogAnalyticsEvent(
                        label: EventParameter.EventLabel.Dining.SoldOutReport.cafeteriaDiningSoldoutExit,
                        value: "\(reportAbTestName)_\(selectedPlace.name)_이탈",
                        category: .click
                    )
                }
                if let coordinator {
                    coordinator.dismissReportModal()
                    return
                }
                dismiss(animated: true)
            },
            onPlaceSelected: { [weak self] place in
                guard let self, let reportAbTestName else {
                    return
                }
                rootView.makeLogAnalyticsEvent(
                    label: EventParameter.EventLabel.Dining.SoldOutReport.cafeteriaDiningSoldoutSelect,
                    value: "\(reportAbTestName)_\(place.name)"
                )
            },
            onSelectImageButtonTapped: { [weak self] in
                guard let self else {
                    return
                }
                if let reportAbTestName, let selectedPlace = modalView?.selectedPlace {
                    rootView.makeLogAnalyticsEvent(
                        label: EventParameter.EventLabel.Dining.SoldOutReport.cafeteriaDiningSoldoutPhoto,
                        value: "\(reportAbTestName)_\(selectedPlace.name)",
                        category: .click
                    )
                }
                checkAndPresentPicker()
            },
            onCompleteButtonTapped: onCompleteButtonTapped,
            showToastMessage: { [weak self] message in
                self?.showToastMessage(message: message)
            },
            selectedPlace: selectedPlace
        )
    }
    
    private var reportAbTestName: String? {
        rootView.reportAbTestLogValue
    }
    
    private func presentReportModalViewController() {
        guard let modalView else {
            return
        }
        if let coordinator {
            coordinator.showReportModal(contentView: modalView)
            return
        }
        let modalViewController = KoinModalViewController(configuration: .init(
            appearance: .new,
            content: .custom(customView: modalView),
            button: .none,
            layout: .init(
                width: 340,
                contentTopPadding: 16,
                contentHorizontalPadding: 20,
                contentBottomPadding: 16
            )
        ))
        present(modalViewController, animated: true)
    }
}

extension DiningHostingController {
    private func showZoomedImage(imageUrl: String) {
        if let coordinator {
            coordinator.showZoomedImage(url: imageUrl)
            return
        }
        let zoomedImageViewController = ZoomedImageViewController()
        zoomedImageViewController.setImage(url: imageUrl)
        present(zoomedImageViewController, animated: true)
    }
}

extension DiningHostingController {
    private func presentNotiBottomSheet(_ initialValue: DiningNoti) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self, viewIfLoaded?.window != nil else { return }
            if let coordinator {
                coordinator.showNotiBottomSheet(
                    initialValue: initialValue,
                    onSoldOutSwitchToggled: rootView.didTapSoldOutSwitch,
                    onImageUploadSwitchToggled: rootView.didTapImageUploadSwitch
                )
                return
            }
            let contentView = DiningNotiBottomSheetContentView(
                onSoldOutSwitchToggled: rootView.didTapSoldOutSwitch,
                onImageUploadSwitchToggled: rootView.didTapImageUploadSwitch,
                onNotiButtonTapped: navigateToNoti,
                initialValue: initialValue
            )
            presentBottomSheet(contentView, configuration: .init(cornerRadius: 16))
        }
    }
    
    private func navigateToNoti() {
        let notiRepository = DefaultNotiRepository(service: DefaultNotiService())
        let changeNotiUseCase = DefaultChangeNotiUseCase(notiRepository: notiRepository)
        let changeNotiDetailUseCase = DefaultChangeNotiDetailUseCase(notiRepository: notiRepository)
        let fetchNotiListUseCase = DefaultFetchNotiListUseCase(notiRepository: notiRepository)
        let viewController = NotiViewController(viewModel: NotiViewModel(changeNotiUseCase: changeNotiUseCase, changeNotiDetailUseCase: changeNotiDetailUseCase, fetchNotiListUseCase: fetchNotiListUseCase, logAnalyticsEventUseCase: DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))))
        navigationController?.pushViewController(viewController, animated: true)
    }
}

extension DiningHostingController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    private func checkAndPresentPicker() {
        do {
            guard UIImagePickerController.isSourceTypeAvailable(.camera),
                  UIImagePickerController.isCameraDeviceAvailable(.rear) else {
                throw ErrorResponse.cameraUnavailable
            }
            
            let status = AVCaptureDevice.authorizationStatus(for: AVMediaType.video)
            switch status {
            case .authorized:
                presentPickerController()
            case .notDetermined:
                requestCameraPermission { [weak self] isPermitted in
                    guard let self else { return }
                    if isPermitted {
                        presentPickerController()
                    } else {
                        showSettingToast()
                    }
                }
            case .restricted:
                throw ErrorResponse.cameraUnavailable
            default:
                showSettingToast()
            }
        } catch {
            showToastMessage(message: (error as? ErrorResponse)?.message ?? error.localizedDescription)
        }
    }
    
    private func presentPickerController() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if let coordinator {
                coordinator.takePhoto(completion: didTakePhoto)
                return
            }
            let picker = UIImagePickerController()
            picker.sourceType = .camera
            picker.cameraDevice = .rear
            picker.mediaTypes = [UTType.image.identifier]
            
            picker.delegate = self
            
            presentedViewController?.present(picker, animated: true)
        }
    }
    
    private func didTakePhoto(_ image: UIImage?) {
        guard let image else { return }
        modalView?.configure(evidenceImage: image)
    }

    private func requestCameraPermission(completion: @escaping (Bool)->Void) {
        AVCaptureDevice.requestAccess(for: .video, completionHandler: completion)
    }
    
    private func showSettingToast() {
        let action: ()->Void = {
            if let appSetting = URL(string: UIApplication.openSettingsURLString),
               UIApplication.shared.canOpenURL(appSetting) {
                UIApplication.shared.open(appSetting)
            }
        }
        DispatchQueue.main.async { [weak self] in
            self?.showToastMessageWithButton(
                message: "카메라 권한을 허용해주세요.",
                buttonTitle: "설정으로 이동",
                buttonAction: action
            )
        }
    }
    
    func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]
    ) {
        picker.dismiss(animated: true)
        
        if let image = info[.originalImage] as? UIImage {
            modalView?.configure(evidenceImage: image)
        }
    }
}
