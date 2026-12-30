//
//  DIContainer+Notice.swift
//  koin
//
//  Created by 홍기정 on 12/29/26.
//

import UIKit

@MainActor
protocol NoticeFactory {
    func makeNoticeListViewController() -> UIViewController
    func makeManageNoticeKeywordViewController() -> UIViewController
}

extension DIContainer: NoticeFactory {
    func makeNoticeListViewController() -> UIViewController {
        let noticeService = DefaultNoticeService()
        let noticeListRepository = DefaultNoticeListRepository(service: noticeService)
        let fetchNoticeArticlesUseCase = DefaultFetchNoticeArticlesUseCase(noticeListRepository: noticeListRepository)
        let fetchMyKeywordUseCase = DefaultFetchNotificationKeywordUseCase(noticeListRepository: noticeListRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: GA4AnalyticsRepository(service: GA4AnalyticsService()))
        let viewModel = NoticeViewModel(
            fetchNoticeArticlesUseCase: fetchNoticeArticlesUseCase,
            fetchMyKeywordUseCase: fetchMyKeywordUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase
        )
        let noticeListView = NoticeListView(viewModel: viewModel)
        return NoticeListHostingController(rootView: noticeListView)
    }

    func makeManageNoticeKeywordViewController() -> UIViewController {
        let noticeListRepository = DefaultNoticeListRepository(service: DefaultNoticeService())
        let notiRepository = DefaultNotiRepository(service: DefaultNotiService())
        let ga4Repository = GA4AnalyticsRepository(service: GA4AnalyticsService())
        let addNotificationKeywordUseCase = DefaultAddNotificationKeywordUseCase(noticeListRepository: noticeListRepository)
        let deleteNotificationKeywordUseCase = DefaultDeleteNotificationKeywordUseCase(noticeListRepository: noticeListRepository)
        let fetchNotificationKeywordUseCase = DefaultFetchNotificationKeywordUseCase(noticeListRepository: noticeListRepository)
        let fetchRecommendedKeywordUseCase = DefaultFetchRecommendedKeywordUseCase(noticeListRepository: noticeListRepository)
        let changeNotiUseCase = DefaultChangeNotiUseCase(notiRepository: notiRepository)
        let fetchNotiListUseCase = DefaultFetchNotiListUseCase(notiRepository: notiRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: ga4Repository)
        let viewModel = ManageNoticeKeywordViewModel(
            addNotificationKeywordUseCase: addNotificationKeywordUseCase,
            deleteNotificationKeywordUseCase: deleteNotificationKeywordUseCase,
            fetchNotificationKeywordUseCase: fetchNotificationKeywordUseCase,
            fetchRecommendedKeywordUseCase: fetchRecommendedKeywordUseCase,
            changeNotiUseCase: changeNotiUseCase,
            fetchNotiListUseCase: fetchNotiListUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase
        )
        return ManageNoticeKeywordViewController(viewModel: viewModel)
    }
}
