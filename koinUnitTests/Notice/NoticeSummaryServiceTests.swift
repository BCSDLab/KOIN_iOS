//
//  NoticeSummaryServiceTests.swift
//  koinUnitTests
//
//  Created by 이은지 on 12/26/26.
//

import Foundation
import FoundationModels
import Testing
import UIKit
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

    @Test("본문 이미지의 웹 주소만 중복 없이 순서대로 가져온다")
    func 본문_이미지의_웹_주소만_중복_없이_가져온다() {
        let html = """
            <img src="https://koreatech.ac.kr/a?b=1&amp;c=2"><img src="data:image/png;base64,AA=="><img>
            <p><img src="https://koreatech.ac.kr/b.png"></p><img src="https://koreatech.ac.kr/b.png">
            """

        #expect(DefaultNoticeSummaryService.extractImageURLs(from: html).map(\.absoluteString) == [
            "https://koreatech.ac.kr/a?b=1&c=2", "https://koreatech.ac.kr/b.png"
        ])
    }

    @Test("이미지만 있는 공지도 요약할 수 있다", arguments: [
        ("<p>본문</p>", NoticeAISummaryStatus.ready),
        ("<img src=\"https://koreatech.ac.kr/a.png\">", .ready),
        ("<p> </p>", .unavailable)
    ])
    func 이미지만_있는_공지도_요약할_수_있다(html: String, expected: NoticeAISummaryStatus) {
        #expect(DefaultNoticeSummaryService.contentStatus(of: html) == expected)
    }

    @Test("글자가 없는 이미지는 빈 문자열이다")
    func 글자가_없는_이미지는_빈_문자열이다() async {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 200, height: 200)).image { _ in }

        #expect(await DefaultNoticeSummaryService.recognizeText(in: image).isEmpty)
    }

    @Test("날짜의 두 자리 연도만 네 자리로 바꾼다", arguments: [
        ("기간: 26.12.21.(월)~26.12.25.(금)", "기간: 2026.12.21.(월)~2026.12.25.(금)"),
        ("27. 1. 5. 09:00", "2027. 1. 5. 09:00"),
        ("2026.12.21", "2026.12.21"),
        ("2026. 12. 28. 1. 25.", "2026. 12. 28. 1. 25."),
        ("12. 28.(월) ~ 1. 25.(월)", "12. 28.(월) ~ 1. 25.(월)"),
        ("20.13.40", "20.13.40")
    ])
    func 날짜의_두_자리_연도만_네_자리로_바꾼다(text: String, expected: String) {
        #expect(DefaultNoticeSummaryService.expandTwoDigitYears(in: text) == expected)
    }

    @Test("긴 본문은 최대 길이로 자른다")
    func 긴_본문은_최대_길이로_자른다() {
        let html = "<p>\(String(repeating: "가", count: 5000))</p>"

        #expect(DefaultNoticeSummaryService.extractText(from: html).count == DefaultNoticeSummaryService.maxTextLength)
    }

    @Test("빈 문장은 결과에서 제외한다")
    func 빈_문장은_결과에서_제외한다() {
        let summary = DefaultNoticeSummaryService.makeSummary(from: [("📅", "3월 2일까지 신청해요."), ("📍", " ")])

        #expect(summary.status == .success)
        #expect(summary.items.map(\.icon) == ["📅"])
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
