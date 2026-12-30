import SwiftUI
import UIKit

public extension UIColor {

    /// Figma 색 스타일과 1:1로 대응하는 색 토큰.
    enum Koin {

        // MARK: - Primary/main

        public static let primaryMain100 = UIColor(hex: 0xCFF1F9)
        public static let primaryMain200 = UIColor(hex: 0xA2DFF3)
        public static let primaryMain300 = UIColor(hex: 0x6DBBDD)
        public static let primaryMain400 = UIColor(hex: 0x4590BB)
        public static let primaryMain500 = UIColor(hex: 0x175C8E)
        public static let primaryMain600 = UIColor(hex: 0x10477A)
        public static let primaryMain700 = UIColor(hex: 0x0B3566)
        public static let primaryMain800 = UIColor(hex: 0x072552)
        public static let primaryMain900 = UIColor(hex: 0x041A44)

        // MARK: - New/main

        public static let newMain100 = UIColor(hex: 0xEAD3FE)
        public static let newMain200 = UIColor(hex: 0xDDB1FE)
        public static let newMain300 = UIColor(hex: 0xCE86FD)
        public static let newMain400 = UIColor(hex: 0xC358FC)
        public static let newMain500 = UIColor(hex: 0xB611F5)
        public static let newMain600 = UIColor(hex: 0x980AC9)
        public static let newMain700 = UIColor(hex: 0x7D08A4)
        public static let newMain800 = UIColor(hex: 0x600481)
        public static let newMain900 = UIColor(hex: 0x44025E)

        // MARK: - Sub

        public static let sub100 = UIColor(hex: 0xFEF2D1)
        public static let sub200 = UIColor(hex: 0xFEE1A4)
        public static let sub300 = UIColor(hex: 0xFCCC77)
        public static let sub400 = UIColor(hex: 0xFAB655)
        public static let sub500 = UIColor(hex: 0xF7941E)
        public static let sub600 = UIColor(hex: 0xD47415)
        public static let sub700 = UIColor(hex: 0xB1580F)
        public static let sub800 = UIColor(hex: 0x8F3F09)
        public static let sub900 = UIColor(hex: 0x762E05)

        // MARK: - Neutral

        public static let neutral0 = UIColor(hex: 0xFFFFFF)
        public static let neutral50 = UIColor(hex: 0xFAFAFA)
        public static let neutral100 = UIColor(hex: 0xF5F5F5)
        public static let neutral200 = UIColor(hex: 0xEEEEEE)
        public static let neutral300 = UIColor(hex: 0xE1E1E1)
        public static let neutral400 = UIColor(hex: 0xCACACA)
        public static let neutral500 = UIColor(hex: 0x727272)
        public static let neutral600 = UIColor(hex: 0x4B4B4B)
        public static let neutral700 = UIColor(hex: 0x1F1F1F)
        public static let neutral800 = UIColor(hex: 0x000000)

        // MARK: - Danger

        public static let danger50 = UIColor(hex: 0xFFFBFB)
        public static let danger100 = UIColor(hex: 0xFEF2F2)
        public static let danger200 = UIColor(hex: 0xFFEBEE)
        public static let danger300 = UIColor(hex: 0xFFCCD2)
        public static let danger400 = UIColor(hex: 0xF49898)
        public static let danger500 = UIColor(hex: 0xEB6F70)
        public static let danger600 = UIColor(hex: 0xF64C4C)
        public static let danger700 = UIColor(hex: 0xEC2D30)

        // MARK: - Warning

        public static let warning50 = UIColor(hex: 0xFFFDFA)
        public static let warning100 = UIColor(hex: 0xFFF9EE)
        public static let warning200 = UIColor(hex: 0xFFF7E1)
        public static let warning300 = UIColor(hex: 0xFFEAB3)
        public static let warning400 = UIColor(hex: 0xFFDD82)
        public static let warning500 = UIColor(hex: 0xFFC62B)
        public static let warning600 = UIColor(hex: 0xFFAD0D)
        public static let warning700 = UIColor(hex: 0xFE9B0E)

        // MARK: - Success

        public static let success50 = UIColor(hex: 0xFBFEFC)
        public static let success100 = UIColor(hex: 0xF2FAF6)
        public static let success200 = UIColor(hex: 0xE5F5EC)
        public static let success300 = UIColor(hex: 0xC0E5D1)
        public static let success400 = UIColor(hex: 0x97D4B4)
        public static let success500 = UIColor(hex: 0x6BC497)
        public static let success600 = UIColor(hex: 0x47B881)
        public static let success700 = UIColor(hex: 0x0C9D61)

        // MARK: - Info

        public static let info50 = UIColor(hex: 0xF8FCFF)
        public static let info100 = UIColor(hex: 0xF1F8FF)
        public static let info200 = UIColor(hex: 0xE4F2FF)
        public static let info300 = UIColor(hex: 0xBDDDFF)
        public static let info400 = UIColor(hex: 0x93C8FF)
        public static let info500 = UIColor(hex: 0x4BA1FF)
        public static let info600 = UIColor(hex: 0x3B82F6)
        public static let info700 = UIColor(hex: 0x3A70E2)
    }
}

public extension Color {

    /// `UIColor.Koin`을 SwiftUI에서 쓰기 위한 색 토큰.
    enum Koin {

        // MARK: - Primary/main

        public static let primaryMain100 = Color(uiColor: UIColor.Koin.primaryMain100)
        public static let primaryMain200 = Color(uiColor: UIColor.Koin.primaryMain200)
        public static let primaryMain300 = Color(uiColor: UIColor.Koin.primaryMain300)
        public static let primaryMain400 = Color(uiColor: UIColor.Koin.primaryMain400)
        public static let primaryMain500 = Color(uiColor: UIColor.Koin.primaryMain500)
        public static let primaryMain600 = Color(uiColor: UIColor.Koin.primaryMain600)
        public static let primaryMain700 = Color(uiColor: UIColor.Koin.primaryMain700)
        public static let primaryMain800 = Color(uiColor: UIColor.Koin.primaryMain800)
        public static let primaryMain900 = Color(uiColor: UIColor.Koin.primaryMain900)

        // MARK: - New/main

        public static let newMain100 = Color(uiColor: UIColor.Koin.newMain100)
        public static let newMain200 = Color(uiColor: UIColor.Koin.newMain200)
        public static let newMain300 = Color(uiColor: UIColor.Koin.newMain300)
        public static let newMain400 = Color(uiColor: UIColor.Koin.newMain400)
        public static let newMain500 = Color(uiColor: UIColor.Koin.newMain500)
        public static let newMain600 = Color(uiColor: UIColor.Koin.newMain600)
        public static let newMain700 = Color(uiColor: UIColor.Koin.newMain700)
        public static let newMain800 = Color(uiColor: UIColor.Koin.newMain800)
        public static let newMain900 = Color(uiColor: UIColor.Koin.newMain900)

        // MARK: - Sub

        public static let sub100 = Color(uiColor: UIColor.Koin.sub100)
        public static let sub200 = Color(uiColor: UIColor.Koin.sub200)
        public static let sub300 = Color(uiColor: UIColor.Koin.sub300)
        public static let sub400 = Color(uiColor: UIColor.Koin.sub400)
        public static let sub500 = Color(uiColor: UIColor.Koin.sub500)
        public static let sub600 = Color(uiColor: UIColor.Koin.sub600)
        public static let sub700 = Color(uiColor: UIColor.Koin.sub700)
        public static let sub800 = Color(uiColor: UIColor.Koin.sub800)
        public static let sub900 = Color(uiColor: UIColor.Koin.sub900)

        // MARK: - Neutral

        public static let neutral0 = Color(uiColor: UIColor.Koin.neutral0)
        public static let neutral50 = Color(uiColor: UIColor.Koin.neutral50)
        public static let neutral100 = Color(uiColor: UIColor.Koin.neutral100)
        public static let neutral200 = Color(uiColor: UIColor.Koin.neutral200)
        public static let neutral300 = Color(uiColor: UIColor.Koin.neutral300)
        public static let neutral400 = Color(uiColor: UIColor.Koin.neutral400)
        public static let neutral500 = Color(uiColor: UIColor.Koin.neutral500)
        public static let neutral600 = Color(uiColor: UIColor.Koin.neutral600)
        public static let neutral700 = Color(uiColor: UIColor.Koin.neutral700)
        public static let neutral800 = Color(uiColor: UIColor.Koin.neutral800)

        // MARK: - Danger

        public static let danger50 = Color(uiColor: UIColor.Koin.danger50)
        public static let danger100 = Color(uiColor: UIColor.Koin.danger100)
        public static let danger200 = Color(uiColor: UIColor.Koin.danger200)
        public static let danger300 = Color(uiColor: UIColor.Koin.danger300)
        public static let danger400 = Color(uiColor: UIColor.Koin.danger400)
        public static let danger500 = Color(uiColor: UIColor.Koin.danger500)
        public static let danger600 = Color(uiColor: UIColor.Koin.danger600)
        public static let danger700 = Color(uiColor: UIColor.Koin.danger700)

        // MARK: - Warning

        public static let warning50 = Color(uiColor: UIColor.Koin.warning50)
        public static let warning100 = Color(uiColor: UIColor.Koin.warning100)
        public static let warning200 = Color(uiColor: UIColor.Koin.warning200)
        public static let warning300 = Color(uiColor: UIColor.Koin.warning300)
        public static let warning400 = Color(uiColor: UIColor.Koin.warning400)
        public static let warning500 = Color(uiColor: UIColor.Koin.warning500)
        public static let warning600 = Color(uiColor: UIColor.Koin.warning600)
        public static let warning700 = Color(uiColor: UIColor.Koin.warning700)

        // MARK: - Success

        public static let success50 = Color(uiColor: UIColor.Koin.success50)
        public static let success100 = Color(uiColor: UIColor.Koin.success100)
        public static let success200 = Color(uiColor: UIColor.Koin.success200)
        public static let success300 = Color(uiColor: UIColor.Koin.success300)
        public static let success400 = Color(uiColor: UIColor.Koin.success400)
        public static let success500 = Color(uiColor: UIColor.Koin.success500)
        public static let success600 = Color(uiColor: UIColor.Koin.success600)
        public static let success700 = Color(uiColor: UIColor.Koin.success700)

        // MARK: - Info

        public static let info50 = Color(uiColor: UIColor.Koin.info50)
        public static let info100 = Color(uiColor: UIColor.Koin.info100)
        public static let info200 = Color(uiColor: UIColor.Koin.info200)
        public static let info300 = Color(uiColor: UIColor.Koin.info300)
        public static let info400 = Color(uiColor: UIColor.Koin.info400)
        public static let info500 = Color(uiColor: UIColor.Koin.info500)
        public static let info600 = Color(uiColor: UIColor.Koin.info600)
        public static let info700 = Color(uiColor: UIColor.Koin.info700)
    }
}

extension UIColor {

    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
