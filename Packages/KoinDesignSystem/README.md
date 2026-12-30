# KoinDesignSystem

KOIN 디자인 시스템(Figma)을 구현한 로컬 Swift 패키지입니다. iOS 18 이상에서 사용합니다.

## 이름 규칙

Figma 스타일 이름을 lowerCamelCase로 옮깁니다.

| 규칙 | Figma | iOS |
| --- | --- | --- |
| 그룹과 단계를 이어 붙인다 | `Neutral/600` | `neutral600` |
| 그룹 아래 이름이 있으면 함께 붙인다 | `Primary/main 500` | `primaryMain500` |
| 그룹과 이름이 같으면 한 번만 쓴다 | `Sub/sub 400` | `sub400` |
| 글씨체의 `pt`는 뺀다 | `Medium/12pt` | `medium12` |

## Color

[Figma – Color](https://www.figma.com/design/nWR22OUXmxHH86nYhDR7V2/KOIN-Design-System?node-id=5850-8130)

| Figma | iOS | 단계 |
| --- | --- | --- |
| `Primary/main 500` | `primaryMain500` | 100, 200, 300, 400, 500, 600, 700, 800, 900 |
| `New/main/500` | `newMain500` | 100, 200, 300, 400, 500, 600, 700, 800, 900 |
| `Sub/sub 500` | `sub500` | 100, 200, 300, 400, 500, 600, 700, 800, 900 |
| `Neutral/500` | `neutral500` | 0, 50, 100, 200, 300, 400, 500, 600, 700, 800 |
| `Danger/500` | `danger500` | 50, 100, 200, 300, 400, 500, 600, 700, 800 |
| `Warning/500` | `warning500` | 50, 100, 200, 300, 400, 500, 600, 700 |
| `Success/500` | `success500` | 50, 100, 200, 300, 400, 500, 600, 700 |
| `Info/500` | `info500` | 50, 100, 200, 300, 400, 500, 600, 700 |

```swift
Text("공지사항").foregroundStyle(Color.Koin.neutral600)   // SwiftUI
label.textColor = .Koin.neutral600                       // UIKit
```

## Typography

[Figma – Typography](https://www.figma.com/design/nWR22OUXmxHH86nYhDR7V2/KOIN-Design-System?node-id=5892-1178)

| Figma | iOS | 폰트 | 크기 |
| --- | --- | --- | --- |
| `Regular/12pt` | `regular12` | Pretendard Regular | 10, 12, 13, 14, 15, 16, 18 |
| `Medium/12pt` | `medium12` | Pretendard Medium | 12, 13, 14, 15, 16, 18 |
| `Bold/12pt` | `bold12` | Pretendard SemiBold | 12, 13, 14, 15, 16, 18 |
| `Bold/20pt` | `bold20` | Pretendard Bold | 20 |

행간은 모두 160%입니다.

```swift
Text("공지사항").koinFont(.medium14)   // SwiftUI

label.attributedText = NSAttributedString(   // UIKit
    string: "공지사항",
    attributes: KoinFont.medium14.attributes
)
```

`koinFont(_:)`는 위아래 여백을 함께 넣으므로 `VStack` 같은 컨테이너가 아닌 텍스트에 직접 적용합니다.
