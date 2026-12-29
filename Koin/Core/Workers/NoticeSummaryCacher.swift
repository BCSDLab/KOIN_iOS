//
//  NoticeSummaryCacher.swift
//  koin
//
//  Created by 이은지 on 12/28/26.
//

import Foundation

/// 공지 내용이 바뀌면 파일 이름도 달라져 예전 요약을 쓰지 않는다.
struct NoticeSummaryCacher {
    
    private let directory: URL
    
    init(directory: URL = .cachesDirectory.appending(path: "NoticeAISummary")) {
        self.directory = directory
    }
    
    func fetch(noticeId: Int, title: String, html: String) -> [NoticeAISummaryItem]? {
        guard let data = try? Data(contentsOf: cacheURL(noticeId: noticeId, title: title, html: html)) else { return nil }
        
        return try? JSONDecoder().decode([NoticeAISummaryItem].self, from: data)
    }
    
    func save(_ items: [NoticeAISummaryItem], noticeId: Int, title: String, html: String) {
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try JSONEncoder().encode(items).write(to: cacheURL(noticeId: noticeId, title: title, html: html), options: .atomic)
        } catch {
            debugPrint("AI 요약 저장 실패: \(error)")
        }
    }
    
    private func cacheURL(noticeId: Int, title: String, html: String) -> URL {
        let textExtractor = NoticeTextExtractor()
        let imageURLs = textExtractor.extractImageURLs(from: html).map(\.absoluteString)
        let content = ([title, textExtractor.extractText(from: html)] + imageURLs).joined(separator: "\n")
        let hash = EncodingWorker().sha256(text: content)
        return directory.appending(path: "\(noticeId)-\(hash).json")
    }
}
