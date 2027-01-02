# Coordinator and DIContainer

Navigation is moving to coordinators one domain at a time. This file describes the current, transitional state.

## Migrated so far

| Coordinator | File | Owns |
|---|---|---|
| `AppCoordinator` | `Koin/Presentation/App/AppCoordinator.swift` | Launch (Splash, force update, required-info notice), server error screen, `show(_: AppDestination)`, shared actions (`pop()`, `takePhoto(completion:)`) |
| `HomeCoordinator` | `Koin/Presentation/Home/HomeCoordinator.swift` | `HomeTabBarController` and its tabs (Home, Category, Profile), notification list |
| `DiningCoordinator` | `Koin/Presentation/Dining/DiningCoordinator.swift` | Dining screen, coop shop, sold-out notice sheet, report modal, camera, zoomed image |
| `SettingCoordinator` | `Koin/Presentation/Setting/SettingCoordinator.swift` | Settings, change profile, change password, notification settings, policy, revoke modal |

Other domains (Login, Notice, LostItem, Chat, Bus, Shop, …) and deep links / push (`SceneDelegate`) have no coordinator yet.

## Structure

- One `UINavigationController` for the whole app. `AppCoordinator` owns it and creates each domain coordinator lazily, passing the same navigation controller and itself.
- A domain coordinator conforms to `Coordinator` (`Koin/Presentation/App/Coordinator.swift`) and holds `private(set) weak var appCoordinator`. `Coordinator` provides default `pop()`, `dismissModal()`, `showZoomedImage(url:)`, and `takePhoto(completion:)` that forward to `AppCoordinator`. Put a move here when several coordinators need the same one.
- A domain coordinator that other domains can open declares `enum Route` and `start(_ route:)`. It is also added as a case of `AppDestination`. `start(_:)` only switches on the route and calls the matching `show…` method; the screen is built and pushed in that method.
- Moving to another domain goes through `appCoordinator?.show(.<domain>(.<route>))`. A coordinator does not hold or create another domain's coordinator.
- `AppCoordinator` presents the camera and the server error screen from `topPresenter` (the top-most presented controller), so they appear above open modals.
- Splash checks the version first and checks required info only when no force update is needed. The error screen's Home button (`showHome()`) closes an open nav-attached sheet, replaces the stack with Home without Splash, and starts Home with `checksLaunchRequirements: true`. Home runs the same checks and calls `presentForceUpdate()` / `presentForceModifyUser()` through its coordinator.

## Screen side

```swift
@MainActor
protocol SettingsViewControllerCoordinator: AnyObject {
    func showChangePassword()
    func showNotiSetting()
    …
}

final class SettingsViewController: UIViewController {
    private weak var coordinator: SettingsViewControllerCoordinator?
    …
}
```

- Each screen declares `<Screen>Coordinator` (`<Screen>ViewControllerCoordinator`, `<Screen>HostingControllerCoordinator`) at the top of its file, with only the moves that screen makes.
- The screen receives it in `init` and holds it `private weak`. The screen does not know which coordinator implements it.
- Logging stays in the screen, before the coordinator call.
- The coordinator conforms to screen protocols in extensions inside its own file, one `// MARK: - <Protocol>` per extension. Screens that share the same moves can share one extension.

## DIContainer

- `DIContainer.shared` builds screens only; it never pushes or presents.
- One `@MainActor protocol <Domain>Factory` per domain, in `DIContainer+<Domain>.swift` inside that domain's folder (`DIContainer.swift` and `DIContainer+App.swift` live in `Koin/Presentation/App/`).
- `make…ViewController(…, coordinator:)` builds dependencies with local `let`s and returns the screen. When one factory call builds several screens (the home tab bar), its `coordinator` parameter is the composition of their protocols.
- A coordinator holds `factory` typed as the factories it uses, e.g. `private let factory: DiningFactory = DIContainer.shared`.

## Transitional code

- Some screens are still created without a coordinator (the tab bar built after login, deep links and push in `SceneDelegate`). These screens keep the old navigation as a fallback:

```swift
if let coordinator {
    coordinator.showSetting()
    return
}
navigationController?.pushViewController(makeSettingsViewController(), animated: true)
```

- The `coordinator` property carries a `// Coordinator 전환 중: …` comment that names the paths still arriving without a coordinator and the stage that removes the fallback. Keep the comment accurate when those paths change.
- Moves into a domain that has no coordinator yet are temporary methods on `AppCoordinator` (`showManageNoticeKeyword()`, `showLostItemKeyword()`), which is why `AppCoordinator.factory` also includes `NoticeFactory` and `LostItemFactory`. They move into that domain's coordinator when it is migrated.
- Old `make…` helpers inside screens remain only for the fallback path. Do not call them from new code.
- Deep links and push still build their screens in `SceneDelegate`. Every entry point (cold and warm links in `SceneDelegate`, the push tap in `AppDelegate`) wraps its handler in `appCoordinator.handleDeepLink { … }`. While the app is launching, `AppCoordinator` keeps only the last one in `pendingDeepLink` and runs it after Home starts. A force update or the error screen's Home button drops it. A new entry point must go through `handleDeepLink`. The last stage replaces this with `DeepLinkParser`.

## When changing code

- A screen in a migrated domain: add the move to its coordinator protocol, implement it in the coordinator, and build the next screen in the factory.
- A new screen in a migrated domain: add a `make…` method to the domain's factory and a coordinator method that pushes or presents it.
- A domain not migrated yet: follow its current pattern. Do not migrate a domain inside feature work.
- Only simple push, pop, present, and dismiss are mechanical. Any other flow change (replacing the stack, closing several screens, moving between tabs) is decided with the user first.
