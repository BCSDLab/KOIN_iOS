//
//  ChatDateHeader.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import SwiftUI

struct ChatDateHeader: View {
    let date: Date

    private static let formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "yyyy년 M월 d일"
        return formatter
    }()

    var body: some View {
        Text(Self.formatter.string(from: date))
            .font(.appFont(.pretendardMedium, size: 12))
            .foregroundStyle(Color.appColor(.new600))
            .frame(height: 19)
            .padding(.vertical, 4)
            .padding(.horizontal, 12)
            .background(Color.appColor(.neutral100), in: Capsule())
            .frame(maxWidth: .infinity)
            .frame(height: 51)
    }
}
