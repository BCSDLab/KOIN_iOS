//
//  NoticeSummaryRepository.swift
//  koin
//
//  Created by 이은지 on 12/26/26.
//

import Combine

protocol NoticeSummaryRepository {
    func checkAvailability() -> NoticeSummaryError?
    func hasContent(html: String) -> Bool
    func summarizeNotice(title: String, html: String) -> AnyPublisher<[NoticeAISummaryItem], NoticeSummaryError>
}
