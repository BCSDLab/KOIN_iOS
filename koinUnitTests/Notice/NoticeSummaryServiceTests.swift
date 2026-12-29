//
//  NoticeSummaryServiceTests.swift
//  koinUnitTests
//
//  Created by 이은지 on 12/26/26.
//

import Combine
import Foundation
import FoundationModels
import Kingfisher
import Testing
import UIKit
@testable import koin

@Suite("NoticeSummaryService")
struct NoticeSummaryServiceTests {

    @Test("줄바꿈과 표의 셀을 띄어쓰기로 구분한다")
    func 줄바꿈과_표의_셀을_띄어쓰기로_구분한다() {
        let html = "<p>신청기간<br>장소</p><table><tr><td>대상</td><td>재학생</td></tr></table>"

        #expect(NoticeTextExtractor().extractText(from: html) == "신청기간 장소 대상 재학생")
    }

    @Test("연속된 문단은 구분하고 문장 안의 태그는 붙인다")
    func 연속된_문단은_구분하고_문장_안의_태그는_붙인다() {
        let html = "<p>대상</p><p>기간</p><p><span>신</span><b>청</b></p>"

        #expect(NoticeTextExtractor().extractText(from: html) == "대상 기간 신청")
    }

    @Test("한글로 된 표의 셀도 띄어쓰기로 구분한다")
    func 한글로_된_표의_셀도_띄어쓰기로_구분한다() {
        let html = "<p>일정 <span>안내</span></p><table><tr><td><p>추진내용</p></td><td><p>추진일정</p></td></tr></table>"

        #expect(NoticeTextExtractor().extractText(from: html) == "일정 안내 추진내용 추진일정")
    }

    @Test("이미지만 있는 본문은 빈 문자열이다")
    func 이미지만_있는_본문은_빈_문자열이다() {
        #expect(NoticeTextExtractor().extractText(from: "<p><img src=\"a.png\"></p>").isEmpty)
    }

    @Test("본문 이미지의 웹 주소만 중복 없이 순서대로 가져온다")
    func 본문_이미지의_웹_주소만_중복_없이_가져온다() {
        let html = """
            <img src="https://koreatech.ac.kr/a?b=1&amp;c=2"><img src="data:image/png;base64,AA=="><img>
            <p><img src="https://koreatech.ac.kr/b.png"></p><img src="https://koreatech.ac.kr/b.png">
            """

        #expect(NoticeTextExtractor().extractImageURLs(from: html).map(\.absoluteString) == [
            "https://koreatech.ac.kr/a?b=1&c=2", "https://koreatech.ac.kr/b.png"
        ])
    }

    @Test("이미지만 있는 공지도 요약할 수 있다", arguments: [
        ("<p>본문</p>", true),
        ("<img src=\"https://koreatech.ac.kr/a.png\">", true),
        ("<p> </p>", false)
    ])
    func 이미지만_있는_공지도_요약할_수_있다(html: String, expected: Bool) {
        #expect(NoticeTextExtractor().hasContent(in: html) == expected)
    }

    @Test("이미지는 세 장까지만 읽고, 작은 아이콘은 세지 않지만 받지 못한 이미지는 센다")
    func 이미지는_세_장까지만_읽는다() async throws {
        let images = [
            "https://test.invalid/icon.png": textImage("", size: CGSize(width: 50, height: 50)),
            "https://test.invalid/1.png": textImage("ALPHA"),
            "https://test.invalid/2.png": textImage("BRAVO"),
            "https://test.invalid/3.png": textImage("CHARLIE")
        ]
        for (url, image) in images { try? await ImageCache.default.store(image, forKey: url, toDisk: false) }
        defer { images.keys.forEach { ImageCache.default.removeImage(forKey: $0) } }
        let html = "<p>본문</p>" + ["icon", "failed", "1", "2", "3"].map { "<img src=\"https://test.invalid/\($0).png\">" }.joined()

        let text = try await NoticeTextExtractor().extractTextIncludingImages(from: html)

        // 글자 인식이 한두 글자 틀릴 수 있어 앞부분만 비교한다.
        #expect(text.hasPrefix("본문 ALPHA BRA"))
        #expect(!text.contains("CHAR"))
    }

    @Test("이미지를 받지 못하면 다른 글자가 있을 때만 요약을 이어간다")
    func 이미지를_받지_못하면_글자가_있을_때만_이어간다() async throws {
        let failedImage = "<img src=\"https://test.invalid/failed.png\">"

        #expect(try await NoticeTextExtractor().extractTextIncludingImages(from: "<p>본문</p>" + failedImage) == "본문")
        await #expect(throws: (any Error).self) {
            try await NoticeTextExtractor().extractTextIncludingImages(from: failedImage)
        }
    }

    @Test("글자가 없는 이미지만 있으면 오류 없이 빈 문자열이다")
    func 글자가_없는_이미지만_있으면_빈_문자열이다() async throws {
        let url = "https://test.invalid/blank.png"
        try await ImageCache.default.store(textImage(""), forKey: url, toDisk: false)
        defer { ImageCache.default.removeImage(forKey: url) }

        #expect(try await NoticeTextExtractor().extractTextIncludingImages(from: "<img src=\"\(url)\">").isEmpty)
    }

    private func textImage(_ text: String, size: CGSize = CGSize(width: 600, height: 200)) -> UIImage {
        UIGraphicsImageRenderer(size: size).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            (text as NSString).draw(at: CGPoint(x: 40, y: 50), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 80)])
        }
    }

    @Test("글자가 없는 이미지는 빈 문자열이다")
    func 글자가_없는_이미지는_빈_문자열이다() async throws {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 200, height: 200)).image { _ in }

        #expect(try await NoticeTextExtractor().recognizeText(in: image).isEmpty)
    }

    @Test("링크만 지우고 바로 뒤에 붙은 글자는 남긴다", arguments: [
        ("지원: https://jobs.jti.co.kr/a?b=1&c=%20 참고", "지원:  참고"),
        ("http://a.com에서 신청", "에서 신청"),
        ("https://a.com(12.1~12.5)", "(12.1~12.5)"),
        ("jobs.jti.com 접속", "jobs.jti.com 접속")
    ])
    func 링크만_지운다(text: String, expected: String) {
        #expect(NoticeTextExtractor().removeLinks(in: text) == expected)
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
        #expect(NoticeTextExtractor().expandTwoDigitYears(in: text) == expected)
    }

    @Test("긴 본문은 최대 길이로 자른다")
    func 긴_본문은_최대_길이로_자른다() {
        let html = "<p>\(String(repeating: "가", count: 5000))</p>"

        #expect(NoticeTextExtractor().extractText(from: html).count == NoticeTextExtractor().maxTextLength)
    }

    @Test("저장한 요약은 다시 불러오고, 다른 공지이거나 내용이 바뀌면 쓰지 않는다")
    func 저장한_요약은_내용이_같을_때만_불러온다() {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let items = [NoticeAISummaryItem(icon: "📅", text: "3월 2일까지 신청해요.")]
        let html = "<p>본문</p><img src=\"https://koreatech.ac.kr/a?p=1\">"

        NoticeSummaryCacher(directory: directory).save(items, noticeId: 1, title: "공지", html: html)

        let cacher = NoticeSummaryCacher(directory: directory)
        #expect(cacher.fetch(noticeId: 1, title: "공지", html: html) == items)
        #expect(cacher.fetch(noticeId: 1, title: "공지", html: html + "<script>var token = 2</script>") == items)
        #expect(cacher.fetch(noticeId: 2, title: "공지", html: html) == nil)
        #expect(cacher.fetch(noticeId: 1, title: "수정된 공지", html: html) == nil)
        #expect(cacher.fetch(noticeId: 1, title: "공지", html: html.replacingOccurrences(of: "p=1", with: "p=2")) == nil)
        #expect(cacher.fetch(noticeId: 1, title: "공지", html: "<p>수정</p>" + html) == nil)
    }

    @Test("요약에 성공했을 때만 저장한다", arguments: [
        (.success([NoticeAISummaryItem(icon: "📅", text: "신청")]), [NoticeAISummaryItem(icon: "📅", text: "신청")]),
        (.success([]), nil),
        (.failure(.failed), nil)
    ] as [(Result<[NoticeAISummaryItem], NoticeSummaryError>, [NoticeAISummaryItem]?)])
    func 요약에_성공했을_때만_저장한다(result: Result<[NoticeAISummaryItem], NoticeSummaryError>, expected: [NoticeAISummaryItem]?) {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let service = StubNoticeSummaryService(result: result)
        let cacher = NoticeSummaryCacher(directory: directory)
        let repository = DefaultNoticeSummaryRepository(service: service, cacher: cacher)
        let subscription = repository
            .summarizeNotice(noticeId: 1, title: "공지", html: "<p>본문</p>")
            .sink(receiveCompletion: { _ in }, receiveValue: { _ in })

        #expect(repository.fetchCachedSummary(noticeId: 1, title: "공지", html: "<p>본문</p>") == expected)
        subscription.cancel()
    }

    @Test("모델에 보낼 물결표는 붙임표로 바꾼다")
    func 물결표는_붙임표로_바꾼다() {
        #expect(NoticeTextExtractor().replaceTildes(in: "1. 5. 09시 ~ 18시, 3～4학년") == "1. 5. 09시 - 18시, 3-4학년")
    }

    @available(iOS 26.0, *)
    @Test("모델이 물결표 대신 쓴 기호만 되돌린다", arguments: [
        ("신청 기간: 2027.1.4´2027.1.20", "신청기간 2027.1.4 ~ 2027.1.20", "신청 기간: 2027.1.4 ~ 2027.1.20"),
        ("1월 4일(월) ± 1월 15일(금)", "1월 4일(월) ~ 1월 15일(금)", "1월 4일(월) ~ 1월 15일(금)"),
        ("1920×1080 크기로 제출", "1920×1080 크기", "1920×1080 크기로 제출"),
        ("1월 2일까지 신청해요.", "1월 2일까지", "1월 2일까지 신청해요.")
    ])
    func 물결표_대신_쓴_기호만_되돌린다(text: String, source: String, expected: String) {
        #expect(DefaultNoticeSummaryService.restoreTildes(in: text, source: source) == expected)
    }

    @available(iOS 26.0, *)
    @Test("빈 문장은 결과에서 제외한다")
    func 빈_문장은_결과에서_제외한다() {
        let items = DefaultNoticeSummaryService.makeSummaryItems(from: [("📅", "3월 2일까지 신청해요."), ("📍", " ")])

        #expect(items == [NoticeAISummaryItem(icon: "📅", text: "3월 2일까지 신청해요.")])
    }

    @available(iOS 26.0, *)
    @Test("사용할 수 없는 사유를 오류로 구분한다")
    func 사용할_수_없는_사유를_오류로_구분한다() {
        #expect(DefaultNoticeSummaryService.availabilityError(for: .deviceNotEligible) == .deviceNotSupported)
        #expect(DefaultNoticeSummaryService.availabilityError(for: .appleIntelligenceNotEnabled) == .appleIntelligenceDisabled)
        #expect(DefaultNoticeSummaryService.availabilityError(for: .modelNotReady) == .modelNotReady)
    }

    @available(iOS 26.0, *)
    @Test("잠시 후 풀리는 오류만 일시적 사용불가로 구분한다")
    func 잠시_후_풀리는_오류만_일시적_사용불가로_구분한다() {
        typealias GenerationError = LanguageModelSession.GenerationError
        let context = GenerationError.Context(debugDescription: "")

        #expect(DefaultNoticeSummaryService.generationError(for: GenerationError.rateLimited(context)) == .temporarilyUnavailable)
        #expect(DefaultNoticeSummaryService.generationError(for: GenerationError.concurrentRequests(context)) == .temporarilyUnavailable)
        #expect(DefaultNoticeSummaryService.generationError(for: GenerationError.assetsUnavailable(context)) == .temporarilyUnavailable)
        #expect(DefaultNoticeSummaryService.generationError(for: GenerationError.guardrailViolation(context)) == .failed)
        #expect(DefaultNoticeSummaryService.generationError(for: GenerationError.exceededContextWindowSize(context)) == .failed)
    }

    #if compiler(>=6.4)
    @available(iOS 27.0, *)
    @Test("iOS 27 오류 타입도 같은 기준으로 구분한다")
    func iOS_27_오류_타입도_같은_기준으로_구분한다() {
        let rateLimited = LanguageModelError.rateLimited(.init(resetDate: nil, debugDescription: ""))
        let contextSizeExceeded = LanguageModelError.contextSizeExceeded(.init(contextSize: 0, tokenCount: 0, debugDescription: ""))

        #expect(DefaultNoticeSummaryService.generationError(for: rateLimited) == .temporarilyUnavailable)
        #expect(DefaultNoticeSummaryService.generationError(for: LanguageModelSession.Error.concurrentRequests) == .temporarilyUnavailable)
        #expect(DefaultNoticeSummaryService.generationError(for: contextSizeExceeded) == .failed)
    }
    #endif
}

private final class StubNoticeSummaryService: NoticeSummaryService {
    private let result: Result<[NoticeAISummaryItem], NoticeSummaryError>

    init(result: Result<[NoticeAISummaryItem], NoticeSummaryError>) {
        self.result = result
    }

    func checkAvailability() -> NoticeSummaryAvailability { .available }

    func summarizeNotice(title: String, html: String) -> AnyPublisher<[NoticeAISummaryItem], NoticeSummaryError> {
        result.publisher.eraseToAnyPublisher()
    }
}
