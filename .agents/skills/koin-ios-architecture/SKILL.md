---
name: koin-ios-architecture
description: Use when adding or changing screens, features, or API flows in the KOIN iOS repo — UIKit ViewControllers, SwiftUI views hosted in UIHostingController, ViewModels (Combine `transform(with:)` or `@Observable` `execute(_:)`), API → Service → Repository → UseCase chains, design tokens, navigation through coordinators and DIContainer factories, or new Swift files. Triggers on 화면 추가, 기능 수정, 화면 이동, API 연결, HostingController, sendAction, ViewModel, SwiftUI, UIKit, Repository, UseCase, Coordinator, DIContainer, Factory.
version: 0.2.0
---

# KOIN iOS Architecture

Follow the patterns that exist in the nearest feature. This skill lists them; read the reference for the UI framework you touch.

- UIKit screen → `references/uikit.md`
- SwiftUI screen (or a UIKit screen that hosts SwiftUI) → `references/swiftui.md`
- Navigation in a domain with a coordinator, or a new `DIContainer` factory → `references/coordinator.md`

## Layers (shared by UIKit and SwiftUI)

```text
Presentation (ViewController / HostingController + View, ViewModel)
  → Domain/UseCase/<Feature>/Default…UseCase      (protocol + Default implementation)
  → Domain/Repository/<…>Repository                (protocol)
  → Data/Repository/Default…Repository
  → Data/Service/<Feature>Service.swift            (Default…Service, calls NetworkService.shared)
  → Data/Service/Network/API/<Feature>API.swift    (Router enum: path, method, headers, encoding)
  DTOs: Data/DTOs/Encodable (request), Data/DTOs/Decodable (response)
```

- `NetworkService` offers both Combine (`AnyPublisher<_, ErrorResponse>`) and `async throws` variants. Use the one the feature's service already uses.
- Map DTOs to domain models only where the feature already does.

## Wiring

- The screen that navigates builds the next screen's dependencies with local `let`s, then passes them in. Never construct use cases inline in initializer arguments.
- Some older ViewModels create their own use cases (`TimetableViewModel`). Keep that inside that feature; do not copy it to new code.
- Navigation is moving to coordinators one domain at a time (App, Home, Dining, Setting so far). Read `references/coordinator.md` before touching navigation in those domains.
- A screen reaches its coordinator through its own protocol (`<Screen>ViewControllerCoordinator`, declared at the top of the screen's file), injected in `init` and held `weak`. Cross-domain moves go through `AppCoordinator.show(_:)`.
- Coordinator-owned screens are built by `DIContainer`, one `…Factory` protocol per domain in `DIContainer+<Domain>.swift`. `DIContainer` only builds screens; it never pushes or presents.
- During the transition some screens keep `if let coordinator { …; return }` followed by the old navigation code, for paths that still create them without a coordinator. Keep both until the stage named in the screen's `// Coordinator 전환 중:` comment.
- Domains not migrated yet still build and navigate from ViewControllers / HostingControllers. Follow the feature's current pattern; do not migrate a domain inside feature work.

## Shared UI pieces

| Need | Use |
|---|---|
| Color | `UIColor.appColor(_:)` / `Color.appColor(_:)` with `ColorAsset`, or `UIColor.ColorSystem.*` / `Color.ColorSystem.*` (`Koin/Core/DesignSystem/Color/ColorSystem.swift`). Both exist; follow the surrounding code |
| Font | `UIFont.appFont(_:size:)` / `Font.appFont(_:size:)` with `FontAsset`, or `Typography` (`.Typography(.body1)` in SwiftUI) |
| Image | `UIImage.appImage(asset:)` / `Image.appImage(asset:)` with `ImageAsset`. Never string names |
| Toast | `showToastMessage(message:intent:)`, `showToastMessageWithButton(...)` on `UIViewController` |
| Modal / sheet | `KoinModalViewController`, `presentBottomSheet(_:configuration:)` (`KoinBottomSheet`). The sheet attaches to `navigationController ?? tabBarController ?? self`, so its dim covers the navigation bar and tab bar. A push while such a sheet is open closes the sheet first (`CustomNavigationController`). Sheet buttons that navigate still call `dismiss(completion:)` |
| Back navigation logging | `PopLoggable` + `CustomNavigationController` (see the logging skill) |

Reusable UIKit views live in `Koin/Core/View/UIKit`, extensions in `Koin/Core/Extensions/{UIKit,SwiftUI,Common}`, protocols in `Koin/Core/Protocol`.

## Before finishing

- New files are registered in `koin.xcodeproj/project.pbxproj` with the right target.
- Naming matches siblings (`Default…UseCase`, `Default…Repository`, `…ViewModel`, `…HostingController`, `Subviews/`).
- No UI or business flow changed beyond the request.
