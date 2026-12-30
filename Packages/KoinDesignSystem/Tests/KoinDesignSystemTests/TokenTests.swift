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
