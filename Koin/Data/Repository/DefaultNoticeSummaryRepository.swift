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
    
    func checkAvailability() -> NoticeSummaryError? {
        return service.checkAvailability()
    }
    
    func hasContent(html: String) -> Bool {
        return service.hasContent(html: html)
    }
    
    func fetchCachedSummary(noticeId: Int, title: String, html: String) -> [NoticeAISummaryItem]? {
        return service.fetchCachedSummary(noticeId: noticeId, title: title, html: html)
    }
    
    func summarizeNotice(noticeId: Int, title: String, html: String) -> AnyPublisher<[NoticeAISummaryItem], NoticeSummaryError> {
        return service.summarizeNotice(title: title, html: html)
            .handleEvents(receiveOutput: { [service] summaryLines in
                if !summaryLines.isEmpty {
                    service.saveSummary(summaryLines, noticeId: noticeId, title: title, html: html)
                }
            })
            .eraseToAnyPublisher()
    }
}
