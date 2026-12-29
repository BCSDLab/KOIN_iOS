//
//  DIContainer+Dining.swift
//  koin
//
//  Created by 홍기정 on 12/29/26.
//

import UIKit

@MainActor
protocol DiningFactory {
    func makeDiningViewController(coordinator: DiningHostingControllerCoordinator) -> UIViewController
    func makeCoopShopViewController() -> UIViewController
}

extension DIContainer: DiningFactory {
    func makeDiningViewController(coordinator: DiningHostingControllerCoordinator) -> UIViewController {
        let diningService = DefaultDiningService()
        let shareService = KakaoShareService()
        let diningRepository = DefaultDiningRepository(
            diningService: diningService,
            shareService: shareService
        )
        let coreRepository = DefaultCoreRepository(service: DefaultCoreService())
        let abTestRepository = DefaultAbTestRepository(service: DefaultAbTestService())
        let notiReposotiry = DefaultNotiRepository(service: DefaultNotiService())
        let dateProvider = DefaultDateProvider()
        let fetchDiningListUseCase = DefaultFetchDiningListUseCase(diningRepository: diningRepository)
        let shareMenuListUseCase = DefaultShareMenuListUseCase(diningRepository: diningRepository)
        let fetchDiningNotiUseCase = DefaultFetchDiningNotiUseCase(notiRepository: notiReposotiry)
        let changeNotiUseCase = DefaultChangeNotiUseCase(notiRepository: notiReposotiry)
        let fetchOperatingDiningPlacesUseCase = DefaultFetchOperatingDiningPlacesUseCase(repository: diningRepository)
        let reportSoldoutDiningUseCase = DefaultReportSoldoutDiningUseCase(repository: diningRepository)
        let uploadFileUseCase = DefaultUploadFileUseCase(coreRepository: coreRepository)
        let assignAbTestUseCase = DefaultAssignAbTestUseCase(abTestRepository: abTestRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = DiningViewModel(
            dateProvider: dateProvider,
            fetchDiningListUseCase: fetchDiningListUseCase,
            shareMenuListUseCase: shareMenuListUseCase,
            fetchDiningNotiUseCase: fetchDiningNotiUseCase,
            changeNotiUseCase: changeNotiUseCase,
            fetchOperatingDiningPlacesUseCase: fetchOperatingDiningPlacesUseCase,
            reportSoldoutDiningUseCase: reportSoldoutDiningUseCase,
            uploadFileUseCase: uploadFileUseCase,
            assignAbTestUseCase: assignAbTestUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase
        )
        let rootView = DiningView(viewModel: viewModel)
        return DiningHostingController(
            rootView: rootView,
            coordinator: coordinator
        )
    }

    func makeCoopShopViewController() -> UIViewController {
        let diningRepository = DefaultDiningRepository(
            diningService: DefaultDiningService(),
            shareService: KakaoShareService()
        )
        let fetchCoopShopListUseCase = DefaultFetchCoopShopListUseCase(diningRepository: diningRepository)
        let viewModel = DiningNoticeViewModel(fetchCoopShopListUseCase: fetchCoopShopListUseCase)
        return DiningNoticeViewController(viewModel: viewModel)
    }
}
