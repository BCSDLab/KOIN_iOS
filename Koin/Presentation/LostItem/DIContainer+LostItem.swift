//
//  DIContainer+LostItem.swift
//  koin
//
//  Created by 홍기정 on 12/31/26.
//

import UIKit

@MainActor
protocol LostItemFactory {
    func makeLostItemKeywordViewController() -> UIViewController
}

extension DIContainer: LostItemFactory {
    func makeLostItemKeywordViewController() -> UIViewController {
        let userRepository = DefaultUserRepository(service: DefaultUserService())
        let notiRepository = DefaultNotiRepository(service: DefaultNotiService())
        let lostItemRepository = DefaultLostItemRepository(service: DefaultLostItemService())
        let analyticsRepository = GA4AnalyticsRepository(service: GA4AnalyticsService())
        let checkLoginUseCase = DefaultCheckLoginUseCase(userRepository: userRepository)
        let subscribeKeywordUseCase = DefaultSubscribeLostItemKeywordUseCase(repository: lostItemRepository)
        let fetchKeywordSuggestionUseCase = DefaultFetchLostItemKeywordSuggestionUseCase(repository: lostItemRepository)
        let fetchMyKeywordUseCase = DefaultFetchLostItemMyKeywordUseCase(repository: lostItemRepository)
        let unsubscribeKeywordUseCase = DefaultUnsubscribeLostItemKeywordUseCase(repository: lostItemRepository)
        let fetchNotiListUseCase = DefaultFetchNotiListUseCase(notiRepository: notiRepository)
        let changeNotiUseCase = DefaultChangeNotiUseCase(notiRepository: notiRepository)
        let logAnalyticsEventUseCase = DefaultLogAnalyticsEventUseCase(repository: analyticsRepository)
        let viewModel = LostItemKeywordViewModel(
            checkLoginUseCase: checkLoginUseCase,
            subscribeKeywordUseCase: subscribeKeywordUseCase,
            fetchKeywordSuggestionUseCase: fetchKeywordSuggestionUseCase,
            fetchMyKeywordUseCase: fetchMyKeywordUseCase,
            unsubscribeKeywordUseCase: unsubscribeKeywordUseCase,
            fetchNotiListUseCase: fetchNotiListUseCase,
            changeNotiUseCase: changeNotiUseCase,
            logAnalyticsEventUseCase: logAnalyticsEventUseCase
        )
        return LostItemKeywordViewController(viewModel: viewModel)
    }
}
