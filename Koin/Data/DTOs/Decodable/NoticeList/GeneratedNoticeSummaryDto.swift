//
//  GeneratedNoticeSummaryDto.swift
//  koin
//
//  Created by 이은지 on 12/29/26.
//

import FoundationModels

@available(iOS 26.0, *)
@Generable
struct GeneratedNoticeSummaryDto {
    @Guide(description: "Summary lines, one per topic", .maximumCount(3))
    var items: [GeneratedNoticeSummaryItemDto]
}

@available(iOS 26.0, *)
@Generable
struct GeneratedNoticeSummaryItemDto {
    @Guide(description: "The category that best matches the sentence")
    var category: GeneratedNoticeSummaryCategoryDto
    
    @Guide(description: "One summary sentence in Korean")
    var text: String
}

/// 각 분류를 언제 쓰는지는 NoticeSummaryService의 instructions(프롬프트)에 적혀 있다. case를 바꾸면 함께 수정한다.
@available(iOS 26.0, *)
@Generable
enum GeneratedNoticeSummaryCategoryDto {
    case calendar
    case target
    case location
    case action
    case money
    case notice
    case document
    case other
    
    var icon: String {
        switch self {
        case .calendar: return "📅"
        case .target: return "🎯"
        case .location: return "📍"
        case .action: return "📝"
        case .money: return "💰"
        case .notice: return "📌"
        case .document: return "📎"
        case .other: return "✅"
        }
    }
}
