//
//  DefaultNoticeSummaryRepository.swift
//  koin
//
//  Created by 이은지 on 12/26/26.
//

import Combine

final class DefaultNoticeSummaryRepository: NoticeSummaryRepository {
    
    private let service: NoticeSummaryService
    
    init(service: NoticeSummaryService) {
        self.service = service
    }
    
    func prepareSummary(html: String) -> NoticeAISummary {
        return service.prepareSummary(html: html)
    }
    
    func summarizeNotice(title: String, html: String) -> AnyPublisher<NoticeAISummary, Never> {
        return service.summarizeNotice(title: title, html: html)
    }
}
