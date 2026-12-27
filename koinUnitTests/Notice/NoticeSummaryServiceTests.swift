//
//  NoticeSummaryServiceTests.swift
//  koinUnitTests
//
//  Created by 이은지 on 12/26/26.
//

import Foundation
import FoundationModels
import Testing
@testable import koin

@Suite("NoticeSummaryService")
struct NoticeSummaryServiceTests {

    @Test("줄바꿈과 표의 셀을 띄어쓰기로 구분한다")
    func 줄바꿈과_표의_셀을_띄어쓰기로_구분한다() {
        let html = "<p>신청기간<br>장소</p><table><tr><td>대상</td><td>재학생</td></tr></table>"

        #expect(DefaultNoticeSummaryService.extractText(from: html) == "신청기간 장소 대상 재학생")
    }

    @Test("연속된 문단은 구분하고 문장 안의 태그는 붙인다")
    func 연속된_문단은_구분하고_문장_안의_태그는_붙인다() {
        let html = "<p>대상</p><p>기간</p><p><span>신</span><b>청</b></p>"

        #expect(DefaultNoticeSummaryService.extractText(from: html) == "대상 기간 신청")
    }

    @Test("이미지만 있는 본문은 빈 문자열이다")
    func 이미지만_있는_본문은_빈_문자열이다() {
        #expect(DefaultNoticeSummaryService.extractText(from: "<p><img src=\"a.png\"></p>").isEmpty)
    }

    @Test("긴 본문은 최대 길이로 자른다")
    func 긴_본문은_최대_길이로_자른다() {
        let html = "<p>\(String(repeating: "가", count: 5000))</p>"

        #expect(DefaultNoticeSummaryService.extractText(from: html).count == DefaultNoticeSummaryService.maxTextLength)
    }

    @Test("이모지가 아닌 아이콘은 기본 아이콘으로 바꾸고 빈 문장은 제외한다")
    func 생성_결과를_정리한다() {
        let summary = DefaultNoticeSummaryService.makeSummary(from: [
            ("📅", "3월 2일까지 신청해요."), ("calendar1", "재학생 대상이에요."), ("📍", " ")
        ])

        #expect(summary.status == .success)
        #expect(summary.items.map(\.icon) == ["📅", "📌"])
    }

    @Test("생성된 문장이 없으면 unavailable이다")
    func 생성된_문장이_없으면_unavailable이다() {
        #expect(DefaultNoticeSummaryService.makeSummary(from: []).status == .unavailable)
    }

    @available(iOS 26.0, *)
    @Test("사용할 수 없는 사유를 상태로 구분한다")
    func 사용할_수_없는_사유를_상태로_구분한다() {
        #expect(DefaultNoticeSummaryService.status(for: .deviceNotEligible) == .deviceNotSupported)
        #expect(DefaultNoticeSummaryService.status(for: .appleIntelligenceNotEnabled) == .appleIntelligenceDisabled)
        #expect(DefaultNoticeSummaryService.status(for: .modelNotReady) == .modelNotReady)
    }

    @available(iOS 26.0, *)
    @Test("잠시 후 풀리는 오류만 일시적 사용불가로 구분한다")
    func 잠시_후_풀리는_오류만_일시적_사용불가로_구분한다() {
        typealias GenerationError = LanguageModelSession.GenerationError
        let context = GenerationError.Context(debugDescription: "")

        #expect(DefaultNoticeSummaryService.status(for: GenerationError.rateLimited(context)) == .temporarilyUnavailable)
        #expect(DefaultNoticeSummaryService.status(for: GenerationError.concurrentRequests(context)) == .temporarilyUnavailable)
        #expect(DefaultNoticeSummaryService.status(for: GenerationError.assetsUnavailable(context)) == .temporarilyUnavailable)
        #expect(DefaultNoticeSummaryService.status(for: GenerationError.guardrailViolation(context)) == .failed)
        #expect(DefaultNoticeSummaryService.status(for: GenerationError.exceededContextWindowSize(context)) == .failed)
    }

    #if compiler(>=6.4)
    @available(iOS 27.0, *)
    @Test("iOS 27 오류 타입도 같은 기준으로 구분한다")
    func iOS_27_오류_타입도_같은_기준으로_구분한다() {
        let rateLimited = LanguageModelError.rateLimited(.init(resetDate: nil, debugDescription: ""))
        let contextSizeExceeded = LanguageModelError.contextSizeExceeded(.init(contextSize: 0, tokenCount: 0, debugDescription: ""))

        #expect(DefaultNoticeSummaryService.status(for: rateLimited) == .temporarilyUnavailable)
        #expect(DefaultNoticeSummaryService.status(for: LanguageModelSession.Error.concurrentRequests) == .temporarilyUnavailable)
        #expect(DefaultNoticeSummaryService.status(for: contextSizeExceeded) == .failed)
    }
    #endif
}
