//
//  NoticeDataViewModel.swift
//  koin
//
//  Created by JOOMINKYUNG on 8/19/24.
//

import Combine
import Foundation

final class NoticeDataViewModel: ViewModelProtocol {
    
    enum Input {
        case getNoticeData
        case getPopularNotices
        case summarizeNotice
        case refreshSummaryAvailability
        case downloadFile(String, String)
        case logEvent(EventLabelType, Any)
    }
    
    enum Output {
        case updateNoticeData(NoticeDataInfo)
        case updateAISummary(NoticeAISummaryState)
        case updatePopularArticles([NoticeArticleDto])
        case updateActivityIndictor(Bool, String?, URL?)
        case showToast(String)
    }

    private let fetchNoticeDataUseCase: FetchNoticeDataUseCase
    private let fetchHotNoticeArticlesUseCase: FetchHotNoticeArticlesUseCase
    private let downloadNoticeAttachmentUseCase: DownloadNoticeAttachmentsUseCase
    private let summarizeNoticeUseCase: SummarizeNoticeUseCase
    private let logAnalyticsEventUseCase: LogAnalyticsEventUseCase
    private let outputSubject = PassthroughSubject<Output, Never>()
    private var subscriptions = Set<AnyCancellable>()
    private var summarySubscription: AnyCancellable?
    private var noticeData: NoticeDataInfo?
    private(set) var noticeId: Int = 0
    private(set) var boardId: Int = 0
    private(set) var previousNoticeId: Int?
    private(set) var nextNoticeId: Int?
    
    init(
        fetchNoticeDataUseCase: FetchNoticeDataUseCase,
        fetchHotNoticeArticlesUseCase: FetchHotNoticeArticlesUseCase,
        downloadNoticeAttachmentUseCase: DownloadNoticeAttachmentsUseCase,
        summarizeNoticeUseCase: SummarizeNoticeUseCase,
        logAnalyticsEventUseCase: LogAnalyticsEventUseCase,
        noticeId: Int,
        boardId: Int
    ) {
        self.fetchNoticeDataUseCase = fetchNoticeDataUseCase
        self.fetchHotNoticeArticlesUseCase = fetchHotNoticeArticlesUseCase
        self.downloadNoticeAttachmentUseCase = downloadNoticeAttachmentUseCase
        self.summarizeNoticeUseCase = summarizeNoticeUseCase
        self.logAnalyticsEventUseCase = logAnalyticsEventUseCase
        self.noticeId = noticeId
        self.boardId = boardId
    }

    func transform(with input: AnyPublisher<Input, Never>) -> AnyPublisher<Output, Never> {
        input.sink { [weak self] input in
            switch input {
            case .getNoticeData:
                self?.getNoticeData()
            case .getPopularNotices:
                self?.getPopularArticle()
            case .summarizeNotice:
                self?.summarizeNotice()
            case .refreshSummaryAvailability:
                self?.refreshSummaryAvailability()
            case let .downloadFile(downloadUrl, fileName):
                self?.downloadFile(downloadUrl: downloadUrl, fileName: fileName)
            case let .logEvent(label, value):
                self?.makeLogAnalyticsEvent(label: label, value: value)
            }
        }.store(in: &subscriptions)
        return outputSubject.eraseToAnyPublisher()
    }
}

extension NoticeDataViewModel {
    
    private func getNoticeData() {
        outputSubject.send(.updateActivityIndictor(true, nil, nil))
        let request = FetchNoticeDataRequest(noticeId: noticeId)
        fetchNoticeDataUseCase.execute(request: request).sink(
            receiveCompletion: { [weak self] completion in
                self?.outputSubject.send(.updateActivityIndictor(false, nil, nil))
            },
            receiveValue: { [weak self] noticeData in
                guard let self else { return }
                
                self.noticeData = noticeData
                outputSubject.send(.updateNoticeData(noticeData))
                outputSubject.send(.updateActivityIndictor(false, nil, nil))
                outputSubject.send(.updateAISummary(initialSummaryState(for: noticeData)))
            }
        ).store(in: &subscriptions)
    }
    
    private func initialSummaryState(for noticeData: NoticeDataInfo) -> NoticeAISummaryState {
        if let items = summarizeNoticeUseCase.fetchCachedSummary(noticeId: noticeId, title: noticeData.title, html: noticeData.rawContent) {
            return .success(items)
        }
        if case let .unavailable(error) = summarizeNoticeUseCase.checkAvailability() {
            return .failure(error)
        }
        return summarizeNoticeUseCase.hasContent(html: noticeData.rawContent) ? .readyToSummarize : .noContent
    }
    
    private func refreshSummaryAvailability() {
        guard let noticeData, summarySubscription == nil else { return }
        outputSubject.send(.updateAISummary(initialSummaryState(for: noticeData)))
    }
    
    private func summarizeNotice() {
        guard let noticeData else { return }
        
        outputSubject.send(.updateAISummary(.summarizing))
        summarySubscription = summarizeNoticeUseCase.summarize(noticeId: noticeId, title: noticeData.title, html: noticeData.rawContent).sink(
            receiveCompletion: { [weak self] completion in
                if case let .failure(error) = completion {
                    self?.outputSubject.send(.updateAISummary(.failure(error)))
                }
            },
            receiveValue: { [weak self] items in
                self?.outputSubject.send(.updateAISummary(items.isEmpty ? .noContent : .success(items)))
            }
        )
    }
    
    private func getPopularArticle() {
        fetchHotNoticeArticlesUseCase.execute(noticeId: noticeId).sink(
            receiveCompletion: { _ in },
            receiveValue: { [weak self] notices in
                self?.outputSubject.send(.updatePopularArticles(notices))
            }
        ).store(in: &subscriptions)
    }
    
    private func downloadFile(downloadUrl: String, fileName: String) {
        outputSubject.send(.updateActivityIndictor(true, nil, nil))
        downloadNoticeAttachmentUseCase.execute(downloadUrl: downloadUrl, fileName: fileName).sink(
            receiveCompletion: { [weak self] completion in
                self?.outputSubject.send(.updateActivityIndictor(false, nil, nil))
            },
            receiveValue: { [weak self] downloadedPath in
                self?.outputSubject.send(.updateActivityIndictor(false, fileName, downloadedPath))
            }
        ).store(in: &subscriptions)
    }
    
    private func makeLogAnalyticsEvent(label: EventLabelType, value: Any) {
        logAnalyticsEventUseCase.execute(label: label, value: value)
    }
}

