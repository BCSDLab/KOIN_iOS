//
//  NoticeAISummaryView.swift
//  koin
//
//  Created by 홍기정 on 8/11/26.
//

import Combine
import SwiftUI

final class NoticeAISummaryViewHostingController: UIHostingController<NoticeAISummaryView>, HostingControllerProtocol {
    
    // MARK: - Properties
    
    let tapSummarizePublisher = PassthroughSubject<Void, Never>()
    
    // MARK: - Initializer
    
    init() {
        super.init(rootView: NoticeAISummaryView(state: .noticeLoading))
        bindAction(to: rootView)
    }
    @MainActor @preconcurrency required dynamic init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Public
    
    func configure(state: NoticeAISummaryState) {
        rootView.state = state
    }
    
    func execute(action: RootView.Action) {
        switch action {
        case .summarize: tapSummarizePublisher.send()
        }
    }
}

struct NoticeAISummaryView: ActionBindableView {
    
    enum Action {
        case summarize
    }
    
    // MARK: - Properties
    
    var state: NoticeAISummaryState
    var sendAction: ((Action) -> Void) = { _ in }
    
    // MARK: - Initializer
    
    init(state: NoticeAISummaryState) {
        self.state = state
    }
    
    // MARK: - Body
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            
            switch state {
            case .noticeLoading, .readyToSummarize:
                EmptyView()
            case .summarizing:
                summarizingView
            case let .success(items) where items.isEmpty:
                messageView("요약할 내용이 없어요.")
            case let .success(items):
                successView(items)
            case let .failure(error):
                messageView(message(for: error), description: description(for: error), showsRetryButton: error == .failed)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    @ViewBuilder
    var header: some View {
        HStack(alignment: .center, spacing: 2) {
            Text("AI 요약")
                .font(.appFont(.pretendardMedium, size: 14))
                .foregroundStyle(Color.appColor(.new800))
            
            Image.appImage(asset: .noticeAISummary)
            
            Spacer()
            
            if state == .readyToSummarize {
                summarizeButton("요약하기")
            }
        }
        .frame(height: 22)
    }
    
    private func summarizeButton(_ title: String) -> some View {
        Button {
            sendAction(.summarize)
        } label: {
            Text(title)
                .font(.appFont(.pretendardSemiBold, size: 13))
                .foregroundStyle(Color.appColor(.new700))
                .frame(width: 96, height: 22)
                .overlay {
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(Color.appColor(.new700), lineWidth: 0.5)
                }
                .contentShape(Rectangle().inset(by: -11))
        }
        .buttonStyle(.plain)
    }
    
    private var summarizingView: some View {
        VStack(spacing: 0) {
            loadingIndicator
                .padding(.bottom, 12)
            
            describedMessage(
                "게시글 요약이 진행 중입니다.",
                description: "20~30초 정도 소요되며 기기 성능에 따라 소요 시간이 달라질 수 있어요."
            )
        }
        .frame(maxWidth: .infinity)
        .padding(.top, -8)
        .accessibilityElement(children: .combine)
    }
    
    private var loadingIndicator: some View {
        TimelineView(.animation) { context in
            Circle()
                .stroke(
                    AngularGradient(
                        colors: [Color.appColor(.new700).opacity(0.1), Color.appColor(.new700)],
                        center: .center
                    ),
                    lineWidth: 2
                )
                .rotationEffect(.degrees(context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1) * 360))
        }
        .frame(width: 16, height: 16)
        .accessibilityHidden(true)
    }
    
    private func describedMessage(_ message: String, description: String?) -> some View {
        VStack(spacing: 3) {
            Text(message)
                .font(.appFont(.pretendardMedium, size: 13))
                .foregroundStyle(Color.appColor(.neutral800))
            
            if let description {
                Text(description)
                    .font(.appFont(.pretendardRegular, size: 10))
                    .foregroundStyle(Color.appColor(.neutral500))
            }
        }
        .multilineTextAlignment(.center)
    }
    
    private func messageView(_ message: String, description: String? = nil, showsRetryButton: Bool = false) -> some View {
        VStack(spacing: 12) {
            describedMessage(message, description: description)
            
            if showsRetryButton {
                summarizeButton("다시 시도")
            }
        }
        .frame(maxWidth: .infinity)
        .padding(EdgeInsets(top: 40, leading: 0, bottom: 52, trailing: 0))
    }
    
    private func message(for error: NoticeSummaryError) -> String {
        switch error {
        case .failed:
            return "게시글 요약에 실패했어요."
        case .temporarilyUnavailable:
            return "일시적으로 AI 요약 기능을 사용할 수 없어요."
        case .deviceNotSupported:
            return "이 기기에서는 AI 요약을 지원하지 않아요."
        case .appleIntelligenceDisabled:
            return "설정에서 Apple Intelligence를 켜면 AI 요약을 볼 수 있어요."
        case .modelNotReady:
            return "AI 요약을 준비하고 있어요."
        }
    }
    
    private func description(for error: NoticeSummaryError) -> String? {
        switch error {
        case .temporarilyUnavailable:
            return "잠시 후 다시 시도해 주세요."
        case .modelNotReady:
            return "잠시 후 다시 확인해주세요."
        case .failed, .deviceNotSupported, .appleIntelligenceDisabled:
            return nil
        }
    }
    
    private func successView(_ items: [NoticeAISummaryItem]) -> some View {
        VStack(alignment: .leading, spacing: 22) {
            ForEach(items) { item in
                Text(item.attributedString)
                    .linespacing(fontSize: 14, percent: 160)
            }
        }
    }
}
