//
//  SummarizeNoticeUseCase.swift
//  koin
//
//  Created by 이은지 on 12/26/26.
//

import Combine

protocol SummarizeNoticeUseCase {
    func checkAvailability() -> NoticeSummaryError?
    func hasContent(html: String) -> Bool
    func summarize(title: String, html: String) -> AnyPublisher<[NoticeAISummaryItem], NoticeSummaryError>
}

final class DefaultSummarizeNoticeUseCase: SummarizeNoticeUseCase {
    
    private let noticeSummaryRepository: NoticeSummaryRepository
    
    init(noticeSummaryRepository: NoticeSummaryRepository) {
        self.noticeSummaryRepository = noticeSummaryRepository
    }
    
    func checkAvailability() -> NoticeSummaryError? {
        return noticeSummaryRepository.checkAvailability()
    }
    
    func hasContent(html: String) -> Bool {
        return noticeSummaryRepository.hasContent(html: html)
    }
    
    func summarize(title: String, html: String) -> AnyPublisher<[NoticeAISummaryItem], NoticeSummaryError> {
        return noticeSummaryRepository.summarizeNotice(title: title, html: html)
    }
}
