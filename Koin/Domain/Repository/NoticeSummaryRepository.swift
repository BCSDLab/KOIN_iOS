//
//  NoticeSummaryRepository.swift
//  koin
//
//  Created by 이은지 on 12/26/26.
//

import Combine

protocol NoticeSummaryRepository {
    func summarizeNotice(title: String, html: String) -> AnyPublisher<NoticeAISummary, Never>
}
