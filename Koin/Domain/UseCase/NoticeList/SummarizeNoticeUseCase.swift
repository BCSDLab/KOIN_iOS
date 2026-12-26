//
//  SummarizeNoticeUseCase.swift
//  koin
//
//  Created by 이은지 on 12/26/26.
//

import Combine

protocol SummarizeNoticeUseCase {
    func execute(title: String, html: String) -> AnyPublisher<NoticeAISummary, Never>
}

final class DefaultSummarizeNoticeUseCase: SummarizeNoticeUseCase {
    
    private let noticeSummaryRepository: NoticeSummaryRepository
    
    init(noticeSummaryRepository: NoticeSummaryRepository) {
        self.noticeSummaryRepository = noticeSummaryRepository
    }
    
    func execute(title: String, html: String) -> AnyPublisher<NoticeAISummary, Never> {
        return noticeSummaryRepository.summarizeNotice(title: title, html: html)
    }
}
