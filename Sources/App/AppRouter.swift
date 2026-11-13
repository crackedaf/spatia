import Observation

/// Lets any screen ask the root to go somewhere, e.g. the seller flow jumping to the
/// product it just published. URLs from outside arrive through the same path.
@Observable
final class AppRouter {
    /// The next place to go; the root view consumes it.
    var pending: DeepLink?

    func open(_ link: DeepLink) {
        pending = link
    }
}
