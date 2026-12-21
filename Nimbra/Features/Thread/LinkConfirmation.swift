import Foundation

/// The address the reader shows before opening a web link. The original URL is kept
/// separately so the shortened preview can never change what is opened or copied.
nonisolated struct LinkConfirmation: Identifiable {
    let url: URL
    let title: String
    let preview: String
    let isShortened: Bool
    let opensFullLinkDirectly: Bool

    var id: URL { url }

    init(url: URL, accessibility: Bool, availableHeight: CGFloat = .infinity) {
        self.url = url
        let host = url.shownHost
        let hostLimit = accessibility ? 28 : 48
        let addressLimit = accessibility ? 32 : 64
        let shownHost = Self.shortened(host: host, limit: hostLimit)
        isShortened = host.count > hostLimit || url.absoluteString.count > addressLimit
        // The native dialog cannot scroll its actions into view on shorter displays
        // at accessibility sizes. The full-address sheet keeps those actions visible.
        opensFullLinkDirectly = isShortened && accessibility && availableHeight < 760
        // Give the compact dialog places to wrap the hostname without inserting hyphens.
        title = isShortened ? shownHost.replacingOccurrences(of: ".", with: ".\u{200B}") : shownHost
        if isShortened {
            // The hostname is in the title. Keep the beginning of the path, query or
            // fragment visible and indicate that the authority has been omitted.
            let tail = url.path(percentEncoded: true)
                + (url.query(percentEncoded: true).map { "?" + $0 } ?? "")
                + (url.fragment(percentEncoded: true).map { "#" + $0 } ?? "")
            let limit = accessibility ? 10 : 16
            preview = (url.scheme ?? "") + "://…" + String(tail.prefix(limit))
                + (tail.count > limit ? "…" : "")
        } else {
            preview = url.absoluteString
        }
    }

    /// A host that is too long keeps its end, where the registrable domain is, and
    /// drops whole labels from the front, so the cut always falls on a dot. The last
    /// two labels are always shown whole, even past the limit, and are never cut.
    static func shortened(host: String, limit: Int) -> String {
        guard host.count > limit else { return host }
        // A fully qualified host ("example.com.") keeps its trailing dot.
        let root = host.hasSuffix(".") ? "." : ""
        let labels = host.dropLast(root.count).split(separator: ".", omittingEmptySubsequences: false)
        guard labels.count > 2 else { return host }
        var shown = labels.suffix(2).joined(separator: ".") + root
        for label in labels.dropLast(2).reversed() {
            let candidate = String(label) + "." + shown
            // One character for the leading ellipsis.
            guard candidate.count + 1 <= limit else { break }
            shown = candidate
        }
        return "…" + shown
    }
}
