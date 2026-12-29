//
//  SummarizeNoticeUseCase.swift
//  koin
//
//  Created by 이은지 on 12/26/26.
//

import Combine

protocol SummarizeNoticeUseCase {
    func checkAvailability() -> NoticeSummaryAvailability
    func hasContent(html: String) -> Bool
    func fetchCachedSummary(noticeId: Int, title: String, html: String) -> [NoticeAISummaryItem]?
    func summarize(noticeId: Int, title: String, html: String) -> AnyPublisher<[NoticeAISummaryItem], NoticeSummaryError>
}

final class DefaultSummarizeNoticeUseCase: SummarizeNoticeUseCase {
    
    private let noticeSummaryRepository: NoticeSummaryRepository
    
    init(noticeSummaryRepository: NoticeSummaryRepository) {
        self.noticeSummaryRepository = noticeSummaryRepository
    }
    
    func checkAvailability() -> NoticeSummaryAvailability {
        return noticeSummaryRepository.checkAvailability()
    }
    
    func hasContent(html: String) -> Bool {
        return noticeSummaryRepository.hasContent(html: html)
    }
    
    func fetchCachedSummary(noticeId: Int, title: String, html: String) -> [NoticeAISummaryItem]? {
        return noticeSummaryRepository.fetchCachedSummary(noticeId: noticeId, title: title, html: html)
    }
    
    func summarize(noticeId: Int, title: String, html: String) -> AnyPublisher<[NoticeAISummaryItem], NoticeSummaryError> {
        return noticeSummaryRepository.summarizeNotice(noticeId: noticeId, title: title, html: html)
    }
}
