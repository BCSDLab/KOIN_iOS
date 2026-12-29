//
//  NoticeTextExtractor.swift
//  koin
//
//  Created by 이은지 on 12/28/26.
//

import Foundation
import SwiftSoup
import UIKit
import Vision
import Kingfisher

/// 공지 본문 HTML과 이미지에서 요약에 쓸 글자를 꺼낸다.
struct NoticeTextExtractor {
    
    let maxTextLength = 2500
    private let maxImageCount = 3
    private let minImageLength: CGFloat = 100
    
    // MARK: - 요약할 글자 모으기
    
    func hasContent(in html: String) -> Bool {
        !extractText(from: html).isEmpty || !extractImageURLs(from: html).isEmpty
    }
    
    /// 받거나 읽지 못한 이미지가 있어도 다른 글자가 있으면 그 글자를 돌려주고, 하나도 없으면 오류를 던진다.
    func extractTextIncludingImages(from html: String) async throws -> String {
        var text = extractText(from: html)
        var triedImageCount = 0
        var imageError: Error?
        
        for url in extractImageURLs(from: html) {
            guard triedImageCount < maxImageCount, text.count < maxTextLength, !Task.isCancelled else { break }
            
            do {
                let image = try await downloadImage(from: url)
                if isIcon(image) { continue }
                text += " " + (try await recognizeText(in: image))
            } catch {
                imageError = error
            }
            triedImageCount += 1
        }
        
        text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty, let imageError { throw imageError }
        return String(text.prefix(maxTextLength))
    }
    
    // MARK: - HTML 읽기 (SwiftSoup)
    
    func extractText(from html: String) -> String {
        guard let body = try? SwiftSoup.parse(html).body() else { return "" }
        
        let text = spacedText(of: body).split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return String(text.prefix(maxTextLength))
    }
    
    func extractImageURLs(from html: String) -> [URL] {
        guard let images = try? SwiftSoup.parse(html).select("img").array() else { return [] }
        
        var urls: [URL] = []
        for image in images {
            guard let url = downloadableURL(of: image), !urls.contains(url) else { continue }
            urls.append(url)
        }
        return urls
    }
    
    private func downloadableURL(of image: Element) -> URL? {
        guard let source = try? image.attr("src"),
              let url = URL(string: source),
              ["http", "https"].contains(url.scheme?.lowercased()) else { return nil }
        
        return url
    }
    
    /// SwiftSoup의 text()는 "추진내용추진일정"처럼 표의 셀이나 문단을 붙일 때가 있어 직접 띄어 준다.
    private func spacedText(of node: Node) -> String {
        if let textNode = node as? TextNode { return textNode.getWholeText() }
        
        let childrenText = node.getChildNodes().map { spacedText(of: $0) }.joined()
        return isSeparated(node) ? " \(childrenText) " : childrenText
    }
    
    /// 문단, 표의 셀, <br>처럼 앞뒤 글자와 떨어져 보이는 태그인지 확인한다.
    private func isSeparated(_ node: Node) -> Bool {
        guard let element = node as? Element else { return false }
        return element.isBlock() || element.tagName() == "br"
    }
    
    // MARK: - 이미지 읽기 (Kingfisher, Vision)
    
    private func downloadImage(from url: URL) async throws -> UIImage {
        try await KingfisherManager.shared.retrieveImage(with: url).image
    }
    
    func recognizeText(in image: UIImage) async throws -> String {
        guard let cgImage = image.cgImage else { throw NoticeSummaryError.failed }
        
        var request = RecognizeTextRequest()
        request.recognitionLanguages = [Locale.Language(identifier: "ko-KR"), Locale.Language(identifier: "en-US")]
        let observations = try await request.perform(on: cgImage)
        return observations.compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
    }
    
    private func isIcon(_ image: UIImage) -> Bool {
        min(image.size.width, image.size.height) < minImageLength
    }
    
    // MARK: - 모델에 보낼 글자 다듬기
    
    func expandTwoDigitYears(in text: String) -> String {
        text.replacingOccurrences(
            of: #"(?<![\d.]|\.\s)(2\d)(?=\.\s?(?:1[0-2]|0?[1-9])\.\s?(?:3[01]|[12]\d|0?[1-9])(?!\d))"#,
            with: "20$1",
            options: .regularExpression
        )
    }
    
    /// 모델이 물결표를 쓰려다 다른 기호를 반복하는 문제가 있어 붙임표로 바꿔 전달한다.
    func replaceTildes(in text: String) -> String {
        text.replacingOccurrences(of: "[~∼～〜–]", with: "-", options: .regularExpression)
    }
}
