//
//  HomeViewModel.swift
//  koin
//
//  Created by 홍기정 on 6/2/26.
//

import Combine
import Foundation
import Observation

@Observable
@MainActor
final class HomeViewModel: SwiftUIViewModelProtocol {
    
    // MARK: - Input
    enum Input {
        case viewDidLoad
        case refresh
        case didShowToast
        case didShowBanner
        case logEvent(EventLabelType, Any)
    }

    // MARK: - State
    private(set) var header: HomeHeader = HomeHeader.empty()
    private(set) var diningResult: HomeDiningResult?
    var diningItems: [HomeDiningItem] { diningResult?.items ?? [] }
    private(set) var callVanRecruitingCount: Int = 0
    private(set) var eventCount: Int = 0
    private(set) var openShopCount: Int = 0
    private(set) var totalShopCount: Int = 0
    private(set) var isLoading: Bool = false
    private(set) var toastMessage: String?
    private(set) var bannerToPresent: BannerDto?
    private(set) var isLoggedIn = false
    private(set) var needsForceUpdate = false
    private(set) var needsForceModifyUser = false

    // MARK: - Properties
    private let fetchHomeHeaderUseCase: FetchHomeHeaderUseCase
    private let fetchHomeDiningListUseCase: FetchHomeDiningListUseCase
    private let fetchCountsUseCase: FetchHomeCountsUseCase
    private let checkLoginUseCase: CheckLoginUseCase
    private let sendDeviceTokenIfNeededUseCase: SendDeviceTokenIfNeededUseCase
    private let logAnalyticsEventUseCase: LogAnalyticsEventUseCase
    private let fetchBannerUseCase: FetchBannerUseCase
    private let checkVersionUseCase: CheckVersionUseCase
    private let checkNeedsModifyUserUseCase: CheckNeedsModifyUserUseCase
    private let showsBanner: Bool
    private let checksLaunchRequirements: Bool
    private var subscriptions: Set<AnyCancellable> = []

    // MARK: - Initializer
    init(
        fetchHomeHeaderUseCase: FetchHomeHeaderUseCase,
        fetchHomeDiningListUseCase: FetchHomeDiningListUseCase,
        fetchCountsUseCase: FetchHomeCountsUseCase,
        checkLoginUseCase: CheckLoginUseCase,
        sendDeviceTokenIfNeededUseCase: SendDeviceTokenIfNeededUseCase,
        logAnalyticsEventUseCase: LogAnalyticsEventUseCase,
        fetchBannerUseCase: FetchBannerUseCase,
        checkVersionUseCase: CheckVersionUseCase,
        checkNeedsModifyUserUseCase: CheckNeedsModifyUserUseCase,
        showsBanner: Bool,
        checksLaunchRequirements: Bool
    ) {
        self.fetchHomeHeaderUseCase = fetchHomeHeaderUseCase
        self.fetchHomeDiningListUseCase = fetchHomeDiningListUseCase
        self.fetchCountsUseCase = fetchCountsUseCase
        self.checkLoginUseCase = checkLoginUseCase
        self.sendDeviceTokenIfNeededUseCase = sendDeviceTokenIfNeededUseCase
        self.logAnalyticsEventUseCase = logAnalyticsEventUseCase
        self.fetchBannerUseCase = fetchBannerUseCase
        self.checkVersionUseCase = checkVersionUseCase
        self.checkNeedsModifyUserUseCase = checkNeedsModifyUserUseCase
        self.showsBanner = showsBanner
        self.checksLaunchRequirements = checksLaunchRequirements
    }

    // MARK: - Public
    func execute(_ input: Input) {
        switch input {
        case .viewDidLoad:
            checkLogin { [weak self] in
                self?.checkAndFetchBanner()
            }
            sendDeviceTokenIfNeeded()
            loadHomeContent()
            checkLaunchRequirements()
        case .refresh:
            loadHomeContent()
        case .didShowToast:
            toastMessage = nil
        case .didShowBanner:
            bannerToPresent = nil
        case let .logEvent(label, value):
            makeLogAnalyticsEvent(label: label, value: value)
        }
    }
}

extension HomeViewModel {

    private func checkLogin(completion: @escaping (() -> Void)) {
        checkLoginUseCase.execute()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] isLoggedIn in
                self?.isLoggedIn = isLoggedIn
                completion()
            }
            .store(in: &subscriptions)
    }

    private func sendDeviceTokenIfNeeded() {
        sendDeviceTokenIfNeededUseCase.execute()
    }

    private func loadHomeContent() {
        isLoading = true

        Publishers.Zip3(
            fetchHomeHeaderUseCase.execute(),
            fetchHomeDiningListUseCase.execute(),
            fetchCountsUseCase.execute()
        )
        .receive(on: DispatchQueue.main)
        .sink(
            receiveCompletion: { [weak self] completion in
                if case .failure(let error) = completion {
                    self?.toastMessage = error.message
                    self?.isLoading = false
                }
            },
            receiveValue: { [weak self] header, diningResult, counts in
                self?.header = header
                self?.diningResult = diningResult
                self?.callVanRecruitingCount = counts.callVanRecruitingCount
                self?.eventCount = counts.eventCount
                self?.openShopCount = counts.openShopCount
                self?.totalShopCount = counts.totalShopCount
                self?.isLoading = false
            }
        )
        .store(in: &subscriptions)
    }

    private func checkAndFetchBanner() {
        guard showsBanner else { return }

        if let noShowDate = UserDefaults.standard.object(forKey: "noShowBanner") as? Date,
           let thresholdDate = Calendar.current.date(byAdding: .day, value: 7, to: noShowDate),
           Date() < thresholdDate {
            return
        }

        fetchBannerUseCase.execute()
            .receive(on: DispatchQueue.main)
            .sink(
                receiveCompletion: { _ in },
                receiveValue: { [weak self] banner in
                    guard banner.count > 0, !banner.banners.isEmpty else { return }
                    self?.bannerToPresent = banner
                }
            )
            .store(in: &subscriptions)
    }

    private func checkLaunchRequirements() {
        guard checksLaunchRequirements else { return }

        checkVersion()
            .flatMap { [weak self] needsForceUpdate -> AnyPublisher<(needsForceUpdate: Bool, needsForceModifyUser: Bool), Never> in
                guard let self, !needsForceUpdate else {
                    return Just((needsForceUpdate, false)).eraseToAnyPublisher()
                }
                return checkForceModifyUser()
                    .map { (false, $0) }
                    .eraseToAnyPublisher()
            }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] result in
                self?.needsForceUpdate = result.needsForceUpdate
                self?.needsForceModifyUser = result.needsForceModifyUser
            }
            .store(in: &subscriptions)
    }

    private func checkVersion() -> AnyPublisher<Bool, Never> {
        checkVersionUseCase.execute()
            .map { $0.needsUpdate }
            .catch { _ in
                Just(false)
            }
            .replaceEmpty(with: false)
            .eraseToAnyPublisher()
    }

    private func checkForceModifyUser() -> AnyPublisher<Bool, Never> {
        guard !UserDefaults.standard.bool(forKey: "forceModal") else {
            return Just(false).eraseToAnyPublisher()
        }

        return checkNeedsModifyUserUseCase.execute()
            .replaceError(with: false)
            .replaceEmpty(with: false)
            .eraseToAnyPublisher()
    }

    private func makeLogAnalyticsEvent(
        label: EventLabelType,
        value: Any
    ) {
        logAnalyticsEventUseCase.execute(label: label, value: value)
    }
}
