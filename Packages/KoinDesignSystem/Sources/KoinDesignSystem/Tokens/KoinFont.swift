import SwiftUI
import UIKit

public enum KoinFont: CaseIterable, Sendable {

    case regular10
    case regular12
    case regular13
    case regular14
    case regular15
    case regular16
    case regular18

    case medium12
    case medium13
    case medium14
    case medium15
    case medium16
    case medium18

    case bold12
    case bold13
    case bold14
    case bold15
    case bold16
    case bold18
    case bold20
}

public extension KoinFont {

    var attributes: [NSAttributedString.Key: Any] {
        let font = uiFont
        let lineHeight = font.pointSize * Self.lineHeightMultiple
        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.minimumLineHeight = lineHeight
        paragraphStyle.maximumLineHeight = lineHeight

        return [
            .font: font,
            .paragraphStyle: paragraphStyle,
            .baselineOffset: (lineHeight - font.lineHeight) / 2
        ]
    }
}

public extension View {

    /// 위아래 여백이 함께 붙으므로 컨테이너가 아닌 텍스트에 직접 적용한다.
    func koinFont(_ font: KoinFont) -> some View {
        modifier(KoinFontModifier(font: font))
    }
}

private struct KoinFontModifier: ViewModifier {

    private let font: KoinFont
    @ScaledMetric private var lineSpacing: CGFloat

    init(font: KoinFont) {
        self.font = font
        _lineSpacing = ScaledMetric(wrappedValue: font.lineSpacing, relativeTo: font.textStyle.swiftUI)
    }

    func body(content: Content) -> some View {
        content
            .font(.custom(font.baseFont.fontName, size: font.size, relativeTo: font.textStyle.swiftUI))
            .lineSpacing(lineSpacing)
            .padding(.vertical, lineSpacing / 2)
    }
}

extension KoinFont {

    private static let lineHeightMultiple: CGFloat = 1.6

    var uiFont: UIFont {
        UIFontMetrics(forTextStyle: textStyle.uiKit).scaledFont(for: baseFont)
    }

    var pretendard: PretendardFont {
        switch self {
        case .regular10, .regular12, .regular13, .regular14, .regular15, .regular16, .regular18:
            return .regular
        case .medium12, .medium13, .medium14, .medium15, .medium16, .medium18:
            return .medium
        case .bold12, .bold13, .bold14, .bold15, .bold16, .bold18:
            return .semiBold
        case .bold20:
            return .bold
        }
    }

    var size: CGFloat {
        switch self {
        case .regular10: return 10
        case .regular12, .medium12, .bold12: return 12
        case .regular13, .medium13, .bold13: return 13
        case .regular14, .medium14, .bold14: return 14
        case .regular15, .medium15, .bold15: return 15
        case .regular16, .medium16, .bold16: return 16
        case .regular18, .medium18, .bold18: return 18
        case .bold20: return 20
        }
    }

    var textStyle: (swiftUI: Font.TextStyle, uiKit: UIFont.TextStyle) {
        switch self {
        case .regular10:
            return (.caption2, .caption2)
        case .regular12, .medium12, .bold12:
            return (.caption, .caption1)
        case .regular13, .medium13, .bold13:
            return (.footnote, .footnote)
        case .regular14, .medium14, .bold14, .regular15, .medium15, .bold15:
            return (.subheadline, .subheadline)
        case .regular16, .medium16, .bold16:
            return (.callout, .callout)
        case .regular18, .medium18, .bold18:
            return (.body, .body)
        case .bold20:
            return (.title3, .title3)
        }
    }

    var baseFont: UIFont {
        PretendardFont.ensureRegistered()
        return UIFont(name: pretendard.rawValue, size: size) ?? .systemFont(ofSize: size)
    }

    var lineSpacing: CGFloat {
        size * Self.lineHeightMultiple - baseFont.lineHeight
    }
}

#Preview {
    ScrollView {
        VStack(alignment: .leading) {
            ForEach(KoinFont.allCases, id: \.self) { font in
                Text("\(String(describing: font)) 다람쥐 헌 쳇바퀴에 타고파").koinFont(font)
            }
        }
        .padding()
    }
}
