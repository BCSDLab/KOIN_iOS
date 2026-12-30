import CoreText
import Foundation

enum PretendardFont: String, CaseIterable {
    case regular = "Pretendard-Regular"
    case medium = "Pretendard-Medium"
    case semiBold = "Pretendard-SemiBold"
    case bold = "Pretendard-Bold"

    static func ensureRegistered() {
        _ = registerOnce
    }

    private static let registerOnce: Void = {
        for font in allCases {
            guard let url = Bundle.module.url(forResource: font.rawValue, withExtension: "otf") else {
                assertionFailure("\(font.rawValue).otf 파일을 찾을 수 없습니다.")
                continue
            }
            // 앱이 같은 폰트를 이미 등록했다면 실패하지만, 먼저 등록된 폰트를 쓰면 되므로 결과를 무시한다.
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }()
}
