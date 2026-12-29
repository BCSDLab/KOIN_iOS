//
//  NoticeSummaryRepository.swift
//  koin
//
//  Created by 이은지 on 12/26/26.
//

import Combine

protocol NoticeSummaryRepository {
    func checkAvailability() -> NoticeSummaryAvailability
    func hasContent(html: String) -> Bool
    func fetchCachedSummary(noticeId: Int, title: String, html: String) -> [NoticeAISummaryItem]?
    func summarizeNotice(noticeId: Int, title: String, html: String) -> AnyPublisher<[NoticeAISummaryItem], NoticeSummaryError>
}
