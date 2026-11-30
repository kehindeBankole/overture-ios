import SwiftUI

extension EnvironmentValues {
    /// The viewer's own dating mode. "Why you're seeing {name}" shows only in Discovery and
    /// Agent mode.
    @Entry var viewerDatingMode: DatingMode?
}
