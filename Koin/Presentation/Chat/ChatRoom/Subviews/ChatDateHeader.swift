//
//  ChatDateHeader.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import SwiftUI

struct ChatDateHeader: View {
    let date: Date

    var body: some View {
        Text(date.formatDateToYYYY년M월D일())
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
