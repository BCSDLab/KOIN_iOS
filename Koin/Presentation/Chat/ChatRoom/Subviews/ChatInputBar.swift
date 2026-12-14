//
//  ChatInputBar.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import SwiftUI
import UIKit

struct ChatInputBar: View {
    @Binding var text: String
    let pickImage: () -> Void
    let sendText: (String) -> Void

    private let maxLength = 1500

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Button(action: pickImage) {
                Image.appImage(asset: .callVanSendImage)
                    .frame(width: 32, height: 32)
                    .background(Color.appColor(.neutral0))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)

            TextField(
                "메시지 보내기",
                text: $text,
                prompt: Text("메시지 보내기").foregroundStyle(Color.appColor(.neutral500)),
                axis: .vertical
            )
            .font(.appFont(.pretendardRegular, size: 12))
            .foregroundStyle(Color.appColor(.neutral800))
            .linespacing(fontSize: 12, percent: 160)
            .onChange(of: text) { _, newValue in
                if newValue.count > maxLength { text = String(newValue.prefix(maxLength)) }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, (32 - UIFont.appFont(.pretendardRegular, size: 12).lineHeight) / 2)
            .frame(maxWidth: .infinity, minHeight: 32)
            .background(Color.appColor(.neutral0), in: RoundedRectangle(cornerRadius: 12))

            Button {
                guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    return
                }
                sendText(text)
                text = ""
            } label: {
                Image.appImage(asset: .callVanSendMessage)
                    .frame(width: 32, height: 32)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 8)
        .background(Color.appColor(.neutral100).ignoresSafeArea(edges: .bottom))
    }
}
