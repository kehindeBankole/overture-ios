import ObjectiveC
import SwiftUI
import UIKit

// Edge-swipe back for the pre-iOS 26 glass fallback. Hiding the system back button (so
// `FallbackBackButton` can replace it) makes SwiftUI's navigation controller refuse the
// edge-swipe pop. SwiftUI has no API for this, so fallback screens install a small gesture
// delegate that allows it whenever there is a screen to go back to, unless that screen
// opted out with `swipeBackDisabled()` (e.g. onboarding steps with no way back). iOS 26+
// keeps the system back button and gesture, so none of this runs there.

/// Screens that must not be swiped away. Weak, so screens drop out when they're gone.
@MainActor
enum SwipeBackBlocklist {
    private static let screens = NSHashTable<UIViewController>.weakObjects()

    static func add(_ screen: UIViewController) { screens.add(screen) }
    static func remove(_ screen: UIViewController) { screens.remove(screen) }
    static func contains(_ screen: UIViewController) -> Bool { screens.contains(screen) }
}

/// Allows the pop gesture when the navigation controller has a screen to go back to.
private final class SwipeBackDelegate: NSObject, UIGestureRecognizerDelegate {
    weak var navigationController: UINavigationController?

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let navigationController, navigationController.viewControllers.count > 1,
              let top = navigationController.topViewController else { return false }
        return !SwipeBackBlocklist.contains(top)
    }
}

@MainActor private var swipeBackDelegateKey: UInt8 = 0

extension View {
    /// Turns off the edge-swipe back gesture on this screen (pre-iOS 26 fallback screens).
    func swipeBackDisabled(_ disabled: Bool = true) -> some View {
        background { if disabled { SwipeBackBlocker() } }
    }

    /// Installs the swipe-back delegate on this screen's navigation controller.
    func swipeBackEnabled() -> some View {
        background { SwipeBackInstaller() }
    }
}

/// The screen a hosted helper lives in: the child of the navigation controller.
private extension UIViewController {
    var enclosingScreen: UIViewController? {
        var current: UIViewController? = self
        while let candidate = current, !(candidate.parent is UINavigationController) {
            current = candidate.parent
        }
        return current
    }
}

private struct SwipeBackInstaller: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ uiViewController: Controller, context: Context) {}

    final class Controller: UIViewController {
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            guard let navigation = enclosingScreen?.parent as? UINavigationController,
                  let gesture = navigation.interactivePopGestureRecognizer else { return }
            let delegate = (objc_getAssociatedObject(navigation, &swipeBackDelegateKey) as? SwipeBackDelegate) ?? {
                let created = SwipeBackDelegate()
                created.navigationController = navigation
                // The gesture holds its delegate weakly; the navigation controller keeps it alive.
                objc_setAssociatedObject(navigation, &swipeBackDelegateKey, created, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
                return created
            }()
            gesture.delegate = delegate
            gesture.isEnabled = true
        }
    }
}

private struct SwipeBackBlocker: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ uiViewController: Controller, context: Context) {}

    final class Controller: UIViewController {
        private weak var screen: UIViewController?

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            screen = enclosingScreen
            if let screen { SwipeBackBlocklist.add(screen) }
        }

        override func viewDidDisappear(_ animated: Bool) {
            super.viewDidDisappear(animated)
            if let screen { SwipeBackBlocklist.remove(screen) }
        }
    }
}
