//
//  NoticeAISummaryState.swift
//  koin
//
//  Created by 이은지 on 12/28/26.
//

/// 공지 상세의 AI 요약 영역이 보여줄 화면
enum NoticeAISummaryState: Equatable {
    case noticeLoading
    case readyToSummarize
    case summarizing
    case success([NoticeAISummaryItem])
    case noContent
    case failure(NoticeSummaryError)
}
