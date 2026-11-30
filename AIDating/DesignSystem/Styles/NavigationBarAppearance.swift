import UIKit

/// Large navigation titles in the editorial serif (New York). SwiftUI has no API for
/// a nav bar title font, so this is the one UIKit touch. On iOS 26 both bar states stay
/// transparent so content passes under titles with the soft scroll-edge blur (no surface).
enum NavigationBarAppearance {
    static func configure() {
        let base = UIFont.preferredFont(forTextStyle: .largeTitle)
        let serif = base.fontDescriptor.withDesign(.serif).map { UIFont(descriptor: $0, size: 0) } ?? base
        let attributes: [NSAttributedString.Key: Any] = [
            .font: serif,
            .foregroundColor: UIColor(named: "labelPrimary") ?? .label,
        ]

        // Both appearances are needed: with a scroll view at the top the bar uses
        // `scrollEdgeAppearance`, which ignores the plain `largeTitleTextAttributes`.
        let standard = UINavigationBarAppearance()
        if #available(iOS 26, *) {
            // Transparent when scrolled too: the system soft scroll-edge blur does the work,
            // as on onboarding. A default background would put an opaque surface behind titles.
            standard.configureWithTransparentBackground()
        } else {
            // No scroll-edge blur before iOS 26, so keep the material bar for readability.
            standard.configureWithDefaultBackground()
        }
        standard.largeTitleTextAttributes = attributes

        let scrollEdge = UINavigationBarAppearance()
        scrollEdge.configureWithTransparentBackground()
        scrollEdge.largeTitleTextAttributes = attributes

        let bar = UINavigationBar.appearance()
        bar.standardAppearance = standard
        bar.compactAppearance = standard
        bar.scrollEdgeAppearance = scrollEdge
        bar.compactScrollEdgeAppearance = scrollEdge
    }
}
