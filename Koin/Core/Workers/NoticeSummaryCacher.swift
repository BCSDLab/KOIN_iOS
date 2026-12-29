//
//  NoticeSummaryCacher.swift
//  koin
//
//  Created by 이은지 on 12/28/26.
//

import Foundation

struct NoticeSummaryCacher {
    
    private let directory: URL
    
    init(directory: URL = .cachesDirectory.appending(path: "NoticeAISummary")) {
        self.directory = directory
    }
    
    func fetch(noticeId: Int, title: String, html: String) -> [NoticeAISummaryItem]? {
        let url = cacheURL(noticeId: noticeId, title: title, html: html)
        guard let data = try? Data(contentsOf: url) else { return nil }
        
        return try? JSONDecoder().decode([NoticeAISummaryItem].self, from: data)
    }
    
    func save(_ items: [NoticeAISummaryItem], noticeId: Int, title: String, html: String) {
        let url = cacheURL(noticeId: noticeId, title: title, html: html)
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try JSONEncoder().encode(items).write(to: url, options: .atomic)
        } catch {
            Log.make().error("AI 요약 저장 실패: \(error.localizedDescription)")
        }
    }
    
    private func cacheURL(noticeId: Int, title: String, html: String) -> URL {
        let textExtractor = NoticeTextExtractor()
        let text = textExtractor.extractText(from: html)
        let imageURLs = textExtractor.extractImageURLs(from: html).map(\.absoluteString)
        let content = ([title, text] + imageURLs).joined(separator: "\n")
        let hash = EncodingWorker().sha256(text: content)
        return directory.appending(path: "\(noticeId)-\(hash).json")
    }
}
