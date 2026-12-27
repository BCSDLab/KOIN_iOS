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
        super.init(rootView: NoticeAISummaryView(summary: .init(status: .loading, items: [])))
        bindAction(to: rootView)
    }
    @MainActor @preconcurrency required dynamic init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Public
    
    func configure(summary: NoticeAISummary) {
        rootView.summary = summary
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
    
    var summary: NoticeAISummary
    var sendAction: ((Action) -> Void) = { _ in }
    
    // MARK: - Initializer
    
    init(summary: NoticeAISummary) {
        self.summary = summary
    }
    
    // MARK: - Body
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header
            
            switch summary.status {
            case .loading, .ready:
                EmptyView()
            case .success:
                successView
            case .pending:
                messageView("요약중...")
            case .unavailable:
                messageView("요약할 내용이 없어요.")
            case .failed:
                messageView("게시글 요약에 실패했어요.")
            case .temporarilyUnavailable:
                messageView("일시적으로 AI 요약 기능을 사용할 수 없어요.\n잠시 후 다시 시도해 주세요.")
            case .deviceNotSupported:
                messageView("이 기기에서는 AI 요약을 지원하지 않아요.")
            case .appleIntelligenceDisabled:
                messageView("설정에서 Apple Intelligence를 켜면 AI 요약을 볼 수 있어요.")
            case .modelNotReady:
                messageView("AI 요약을 준비하고 있어요. 잠시 후 다시 확인해주세요.")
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
            
            switch summary.status {
            case .ready:
                summarizeButton("요약하기")
            case .failed:
                summarizeButton("다시 시도")
            default:
                EmptyView()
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
                // 버튼 높이가 22라서 터치 영역만 44로 넓힌다.
                .contentShape(Rectangle().inset(by: -11))
        }
        .buttonStyle(.plain)
    }
    
    @ViewBuilder
    private func messageView(_ message: String) -> some View {
        HStack(alignment: .center, spacing: 0) {
            Spacer()
            
            Text(message)
                .font(.appFont(.pretendardRegular, size: 14))
                .foregroundStyle(Color.appColor(.neutral500))
                .multilineTextAlignment(.center)
                .frame(minHeight: 22)
            
            Spacer()
        }
        .padding(EdgeInsets(top: 40, leading: 0, bottom: 52, trailing: 0))
    }
    
    @ViewBuilder
    var successView: some View {
        VStack(alignment: .leading, spacing: 22) {
            ForEach(summary.items) { item in
                Text(item.attributedString)
                    .linespacing(fontSize: 14, percent: 160)
            }
        }
    }
}
