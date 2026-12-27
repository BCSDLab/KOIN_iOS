//
//  NoticeDataViewModelSummaryTests.swift
//  koinUnitTests
//
//  Created by 이은지 on 12/27/26.
//

import Combine
import Foundation
import Testing
@testable import koin

@Suite("NoticeDataViewModel - AI 요약")
struct NoticeDataViewModelSummaryTests {

    @Test("버튼을 누르기 전에는 요약하지 않고, 실패하면 다시 시도할 수 있다")
    func 버튼을_눌러야_요약하고_실패하면_다시_시도할_수_있다() {
        let summarizeNoticeUseCase = StubSummarizeNoticeUseCase(results: [.failed, .success])
        let viewModel = makeNoticeDataViewModel(summarizeNoticeUseCase: summarizeNoticeUseCase)
        let input = PassthroughSubject<NoticeDataViewModel.Input, Never>()
        var statuses: [NoticeAISummaryStatus] = []
        let subscription = viewModel.transform(with: input.eraseToAnyPublisher()).sink {
            if case let .updateAISummary(summary) = $0 { statuses.append(summary.status) }
        }

        input.send(.getNoticeData)
        #expect(statuses == [.ready])

        input.send(.summarizeNotice)
        #expect(statuses == [.ready, .pending, .failed])

        input.send(.summarizeNotice)
        #expect(statuses == [.ready, .pending, .failed, .pending, .success])
        subscription.cancel()
    }
}

private func makeNoticeDataViewModel(summarizeNoticeUseCase: SummarizeNoticeUseCase) -> NoticeDataViewModel {
    NoticeDataViewModel(
        fetchNoticeDataUseCase: StubFetchNoticeDataUseCase(),
        fetchHotNoticeArticlesUseCase: StubFetchHotNoticeArticlesUseCase(),
        downloadNoticeAttachmentUseCase: StubDownloadNoticeAttachmentsUseCase(),
        summarizeNoticeUseCase: summarizeNoticeUseCase,
        logAnalyticsEventUseCase: StubLogAnalyticsEventUseCase(),
        noticeId: 1,
        boardId: 1
    )
}

private final class StubSummarizeNoticeUseCase: SummarizeNoticeUseCase {
    private var results: [NoticeAISummaryStatus]

    init(results: [NoticeAISummaryStatus]) {
        self.results = results
    }

    func prepare(html: String) -> NoticeAISummary {
        NoticeAISummary(status: .ready, items: [])
    }

    func execute(title: String, html: String) -> AnyPublisher<NoticeAISummary, Never> {
        [.pending, results.removeFirst()].publisher
            .map { NoticeAISummary(status: $0, items: []) }
            .eraseToAnyPublisher()
    }
}

private struct StubFetchNoticeDataUseCase: FetchNoticeDataUseCase {
    func execute(request: FetchNoticeDataRequest) -> AnyPublisher<NoticeDataInfo, ErrorResponse> {
        Just(NoticeDataInfo(
            title: "공지", boardId: 1, content: "<p>본문</p>", rawContent: "<p>본문</p>", author: "학생처", hit: 1,
            prevId: nil, nextId: nil, attachments: [], url: nil, registeredAt: "12.27"
        ))
        .setFailureType(to: ErrorResponse.self)
        .eraseToAnyPublisher()
    }
}

private struct StubFetchHotNoticeArticlesUseCase: FetchHotNoticeArticlesUseCase {
    func execute(noticeId: Int?) -> AnyPublisher<[NoticeArticleDto], ErrorResponse> {
        Empty().eraseToAnyPublisher()
    }
}

private struct StubDownloadNoticeAttachmentsUseCase: DownloadNoticeAttachmentsUseCase {
    func execute(downloadUrl: String, fileName: String) -> AnyPublisher<URL?, ErrorResponse> {
        Empty().eraseToAnyPublisher()
    }
}
