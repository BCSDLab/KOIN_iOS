//
//  ChatMessageBubble.swift
//  koin
//
//  Created by 홍기정 on 12/11/26.
//

import ExyteChat
import Kingfisher
import SwiftUI
import UIKit

struct ChatMessageBubble: View {

    // MARK: - Properties

    let message: ExyteChat.Message
    let showsProfile: Bool
    let showImage: (String) -> Void

    // MARK: - Body

    var body: some View {
        VStack(alignment: message.user.isCurrentUser ? .trailing : .leading, spacing: 8) {
            if !message.user.isCurrentUser, showsProfile {
                profile
            }
            HStack(alignment: .bottom, spacing: 8) {
                if message.user.isCurrentUser {
                    metadata
                }
                bubble
                if !message.user.isCurrentUser {
                    metadata
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: message.user.isCurrentUser ? .trailing : .leading)
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
    }
}

extension ChatMessageBubble {

    // MARK: - Subviews

    private var profile: some View {
        HStack(spacing: 8) {
            let asset = value(.profileImage, as: String.self).flatMap(ImageAsset.init(rawValue:)) ?? .callVanProfile0
            Image.appImage(asset: asset)
                .resizable()
                .frame(width: 32, height: 32)
            HStack(spacing: 4) {
                Text(message.user.name)
                    .font(.appFont(.pretendardRegular, size: 12))
                    .foregroundStyle(Color.appColor(.neutral600))
                if value(.isLeftUser, as: Bool.self) == true {
                    Text("(나간 사용자)")
                        .font(.appFont(.pretendardRegular, size: 10))
                        .foregroundStyle(Color.appColor(.new500))
                }
            }
        }
        .padding(.top, 8)
    }

    private var metadata: some View {
        VStack(alignment: message.user.isCurrentUser ? .trailing : .leading, spacing: 0) {
            if let unread = value(.unreadCount, as: String.self) {
                Text(unread).foregroundStyle(Color.appColor(.neutral700))
            }
            Text(value(.time, as: String.self) ?? "")
                .foregroundStyle(Color.appColor(.neutral500))
        }
        .font(.appFont(.pretendardRegular, size: 12))
        .fixedSize()
    }

    @ViewBuilder
    private var bubble: some View {
        if let image = value(.pendingImage, as: UIImage.self) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 168, height: 168)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .uploadingOverlay()
        } else if let attachment = message.attachments.first {
            Button {
                showImage(attachment.full.absoluteString)
            } label: {
                KFImage(attachment.thumbnail)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 168, height: 168)
                    .background(Color.appColor(.neutral100))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
        } else {
            MaxWidthLayout(maxWidth: UIScreen.main.bounds.width * 0.5) {
                Text(String(message.attributedText.characters))
                    .font(.appFont(.pretendardRegular, size: 12))
                    .foregroundStyle(Color.appColor(.neutral800))
                    .linespacing(fontSize: 12, percent: 160)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.appColor(.neutral100), in: RoundedRectangle(cornerRadius: 8))
        }
    }
}

// MARK: - Custom Data

extension ChatMessageBubble {

    private func value<T>(_ key: ChatMessageCustomKey, as type: T.Type) -> T? {
        message.customData[key.rawValue] as? T
    }
}

// MARK: - Layout

private struct MaxWidthLayout: Layout {
    let maxWidth: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let subview = subviews.first else {
            return .zero
        }
        let width = Swift.min(proposal.width ?? maxWidth, maxWidth)
        return subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(width: bounds.width, height: bounds.height))
    }
}

// MARK: - UploadingOverlay Modifier

private struct UploadingOverlay: ViewModifier {
    @State private var isRotating = false

    func body(content: Content) -> some View {
        content.overlay {
            ZStack {
                Circle()
                    .trim(from: 0, to: 0.75)
                    .stroke(.white, lineWidth: 2)
                    .frame(width: 38, height: 38)
                    .rotationEffect(.degrees(isRotating ? 360 : 0))
                    .animation(.linear(duration: 1).repeatForever(autoreverses: false), value: isRotating)
                    .onAppear {
                        isRotating = true
                    }
                    .onDisappear {
                        isRotating = false
                    }
                Image.appImage(asset: .chatImageUploading)
                    .resizable()
                    .frame(width: 20, height: 20)
            }
        }
    }
}

private extension View {
    func uploadingOverlay() -> some View {
        modifier(UploadingOverlay())
    }
}
