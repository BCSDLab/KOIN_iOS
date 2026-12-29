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

    private let items = [NoticeAISummaryItem(icon: "📅", text: "3월 2일까지 신청해요.")]

    @Test("버튼을 누르기 전에는 요약하지 않고, 실패하면 다시 시도할 수 있다")
    func 버튼을_눌러야_요약하고_실패하면_다시_시도할_수_있다() {
        let useCase = StubSummarizeNoticeUseCase(results: [.failure(.failed), .failure(.failed), .success(items)])
        let failed = NoticeAISummaryState.failure(.failed)

        #expect(states(useCase: useCase, tapCount: 0) == [.readyToSummarize])
        #expect(states(useCase: useCase, tapCount: 3) == [
            .readyToSummarize, .summarizing, failed, .summarizing, failed, .summarizing, .success(items)
        ])
    }

    @Test("사용할 수 없는 기기에서는 요약 전에 사유를 보여준다", arguments: [
        NoticeSummaryError.deviceNotSupported, .appleIntelligenceDisabled, .modelNotReady
    ])
    func 사용할_수_없으면_요약_전에_사유를_보여준다(error: NoticeSummaryError) {
        #expect(states(useCase: StubSummarizeNoticeUseCase(availability: .unavailable(error)), tapCount: 0) == [.failure(error)])
    }

    @Test("공지에 내용이 없거나 요약 결과가 비어 있으면 내용 없음을 보여준다")
    func 요약할_내용이_없으면_내용_없음을_보여준다() {
        #expect(states(useCase: StubSummarizeNoticeUseCase(hasContent: false), tapCount: 0) == [.noContent])
        #expect(states(useCase: StubSummarizeNoticeUseCase(results: [.success([])]), tapCount: 1) == [
            .readyToSummarize, .summarizing, .noContent
        ])
    }

    @Test("저장된 요약이 있으면 사용할 수 없는 기기에서도 버튼 없이 바로 보여준다")
    func 저장된_요약이_있으면_바로_보여준다() {
        let useCase = StubSummarizeNoticeUseCase(availability: .unavailable(.appleIntelligenceDisabled), cachedItems: items)

        #expect(states(useCase: useCase, tapCount: 0) == [.success(items)])
    }

    @Test("앱으로 돌아오면 요약 전에만 사용 가능 여부를 다시 확인한다")
    func 앱으로_돌아오면_요약_전에만_다시_확인한다() {
        let useCase = StubSummarizeNoticeUseCase(availability: .unavailable(.appleIntelligenceDisabled), results: [.success(items)])
        let viewModel = makeNoticeDataViewModel(summarizeNoticeUseCase: useCase)
        let input = PassthroughSubject<NoticeDataViewModel.Input, Never>()
        var states: [NoticeAISummaryState] = []
        let subscription = viewModel.transform(with: input.eraseToAnyPublisher()).sink {
            if case let .updateAISummary(state) = $0 { states.append(state) }
        }

        input.send(.refreshSummaryAvailability)
        #expect(states.isEmpty)

        input.send(.getNoticeData)
        useCase.availability = .available
        input.send(.refreshSummaryAvailability)
        #expect(states == [.failure(.appleIntelligenceDisabled), .readyToSummarize])

        input.send(.summarizeNotice)
        input.send(.refreshSummaryAvailability)
        #expect(states.suffix(2) == [.summarizing, .success(items)])
        subscription.cancel()
    }

    private func states(useCase: SummarizeNoticeUseCase, tapCount: Int) -> [NoticeAISummaryState] {
        let viewModel = makeNoticeDataViewModel(summarizeNoticeUseCase: useCase)
        let input = PassthroughSubject<NoticeDataViewModel.Input, Never>()
        var states: [NoticeAISummaryState] = []
        let subscription = viewModel.transform(with: input.eraseToAnyPublisher()).sink {
            if case let .updateAISummary(state) = $0 { states.append(state) }
        }
        input.send(.getNoticeData)
        (0..<tapCount).forEach { _ in input.send(.summarizeNotice) }
        subscription.cancel()
        return states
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
    var availability: NoticeSummaryAvailability
    private let hasContent: Bool
    private let cachedItems: [NoticeAISummaryItem]?
    private var results: [Result<[NoticeAISummaryItem], NoticeSummaryError>]

    init(
        availability: NoticeSummaryAvailability = .available,
        hasContent: Bool = true,
        cachedItems: [NoticeAISummaryItem]? = nil,
        results: [Result<[NoticeAISummaryItem], NoticeSummaryError>] = []
    ) {
        self.availability = availability
        self.hasContent = hasContent
        self.cachedItems = cachedItems
        self.results = results
    }

    func checkAvailability() -> NoticeSummaryAvailability {
        availability
    }

    func hasContent(html: String) -> Bool {
        hasContent
    }

    func fetchCachedSummary(noticeId: Int, title: String, html: String) -> [NoticeAISummaryItem]? {
        cachedItems
    }

    func summarize(noticeId: Int, title: String, html: String) -> AnyPublisher<[NoticeAISummaryItem], NoticeSummaryError> {
        results.removeFirst().publisher.eraseToAnyPublisher()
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
