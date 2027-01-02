//
//  HomeTabBarItem.swift
//  koin
//
//  Created by 홍기정 on 6/24/26.
//

import UIKit

struct HomeTabBarItem {
    let viewController: UIViewController
    let tab: HomeTab
}

enum HomeTab: Int, CaseIterable {
    case home
    case category
    case notice
    case profile
    
    var title: String {
        switch self {
        case .home:
            return "홈"
        case .category:
            return "카테고리"
        case .notice:
            return "게시판"
        case .profile:
            return "프로필"
        }
    }
    
    var imageAsset: ImageAsset {
        switch self {
        case .home:
            return .tabbarHome
        case .category:
            return .tabbarCategory
        case .notice:
            return .tabbarNotice
        case .profile:
            return .tabbarProfile
        }
    }

    var logLabel: EventParameter.EventLabel.Home.DA2 {
        switch self {
        case .home:
            return .mainMainNavigationMainEntryClick
        case .category:
            return .mainMainNavigationCategoryMenuEntryClick
        case .notice:
            return .mainMainNoticeEntryNavigationEntryClick
        case .profile:
            return .mainMainNavigationProfileEntryClick
        }
    }
}
