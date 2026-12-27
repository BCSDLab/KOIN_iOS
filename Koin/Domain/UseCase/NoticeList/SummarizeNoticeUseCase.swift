//
//  SummarizeNoticeUseCase.swift
//  koin
//
//  Created by 이은지 on 12/26/26.
//

import Combine

protocol SummarizeNoticeUseCase {
    func prepare(html: String) -> NoticeAISummary
    func execute(title: String, html: String) -> AnyPublisher<NoticeAISummary, Never>
}

final class DefaultSummarizeNoticeUseCase: SummarizeNoticeUseCase {
    
    private let noticeSummaryRepository: NoticeSummaryRepository
    
    init(noticeSummaryRepository: NoticeSummaryRepository) {
        self.noticeSummaryRepository = noticeSummaryRepository
    }
    
    func prepare(html: String) -> NoticeAISummary {
        return noticeSummaryRepository.prepareSummary(html: html)
    }
    
    func execute(title: String, html: String) -> AnyPublisher<NoticeAISummary, Never> {
        return noticeSummaryRepository.summarizeNotice(title: title, html: html)
    }
}
