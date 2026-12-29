//
//  DefaultNoticeSummaryRepository.swift
//  koin
//
//  Created by 이은지 on 12/26/26.
//

import Combine

final class DefaultNoticeSummaryRepository: NoticeSummaryRepository {
    
    private let service: NoticeSummaryService
    private let cacher: NoticeSummaryCacher
    
    init(
        service: NoticeSummaryService,
        cacher: NoticeSummaryCacher = NoticeSummaryCacher()
    ) {
        self.service = service
        self.cacher = cacher
    }
    
    func checkAvailability() -> NoticeSummaryAvailability {
        return service.checkAvailability()
    }
    
    func hasContent(html: String) -> Bool {
        return NoticeTextExtractor().hasContent(in: html)
    }
    
    func fetchCachedSummary(noticeId: Int, title: String, html: String) -> [NoticeAISummaryItem]? {
        return cacher.fetch(noticeId: noticeId, title: title, html: html)
    }
    
    func summarizeNotice(noticeId: Int, title: String, html: String) -> AnyPublisher<[NoticeAISummaryItem], NoticeSummaryError> {
        return service.summarizeNotice(title: title, html: html)
            .handleEvents(receiveOutput: { [cacher] summaryLines in
                if !summaryLines.isEmpty {
                    cacher.save(summaryLines, noticeId: noticeId, title: title, html: html)
                }
            })
            .eraseToAnyPublisher()
    }
}
