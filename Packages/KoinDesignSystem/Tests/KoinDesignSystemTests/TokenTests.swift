import SwiftUI
import Testing
import UIKit
@testable import KoinDesignSystem

@Test func hex가_RGB로_변환된다() {
    var red: CGFloat = 0
    var green: CGFloat = 0
    var blue: CGFloat = 0
    var alpha: CGFloat = 0

    UIColor(hex: 0x336699).getRed(&red, green: &green, blue: &blue, alpha: &alpha)

    #expect(Int((red * 255).rounded()) == 0x33)
    #expect(Int((green * 255).rounded()) == 0x66)
    #expect(Int((blue * 255).rounded()) == 0x99)
    #expect(alpha == 1)
}

@Test(arguments: KoinFont.allCases)
func 폰트가_등록된다(font: KoinFont) {
    #expect(font.baseFont.fontName == font.pretendard.rawValue)
}

@MainActor
@Test(arguments: KoinFont.allCases, [1, 3])
func SwiftUI_텍스트의_줄_높이는_160퍼센트다(font: KoinFont, lineCount: Int) {
    let text = Array(repeating: "가나다", count: lineCount).joined(separator: "\n")
    let view = Text(text).koinFont(font).dynamicTypeSize(.large)

    let height = UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: 1000, height: 1000)).height

    #expect(abs(height - font.size * 1.6 * CGFloat(lineCount)) <= 1)
}
