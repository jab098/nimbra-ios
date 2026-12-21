import Foundation
import Testing
@testable import Nimbra

struct LinkConfirmationTests {
    @Test func shortLinksKeepTheirCompleteAddress() throws {
        let url = try #require(URL(string: "https://example.com/payouts/po_1"))
        let confirmation = LinkConfirmation(url: url, accessibility: false)
        #expect(confirmation.title == "example.com")
        #expect(confirmation.preview == url.absoluteString)
        #expect(!confirmation.isShortened)
        #expect(confirmation.url == url)
    }

    @Test func longPathsAndQueriesHaveABoundedPreviewAndKeepTheOriginalAddress() throws {
        let path = String(repeating: "a", count: 700)
        for address in ["https://click.example.com/r/\(path)?source=newsletter#details",
                        "https://click.example.com/?token=\(path)#details"] {
            let url = try #require(URL(string: address))
            let confirmation = LinkConfirmation(url: url, accessibility: false)
            #expect(confirmation.title == "click.\u{200B}example.\u{200B}com")
            #expect(confirmation.preview.hasPrefix("https://…/"))
            #expect(confirmation.preview.hasSuffix("…"))
            #expect(confirmation.preview.count <= 32)
            #expect(confirmation.isShortened)
            #expect(confirmation.url.absoluteString == address)
        }
    }

    @Test func aVeryLongHostShowsItsEndOnWholeLabelsAndCanBeInspected() throws {
        let host = "\(String(repeating: "a", count: 63)).\(String(repeating: "b", count: 63)).example.com"
        let url = try #require(URL(string: "https://\(host)"))
        for accessibility in [false, true] {
            let confirmation = LinkConfirmation(url: url, accessibility: accessibility)
            let title = confirmation.title.replacingOccurrences(of: "\u{200B}", with: "")
            #expect(title == "…example.com")
            #expect(confirmation.isShortened)
            #expect(confirmation.url.shownHost == host)
        }
    }

    @Test func aLookalikeHostKeepsItsRegistrableDomainVisibleAtAccessibilitySizes() throws {
        let url = try #require(URL(string: "https://www.paypal.com.secure-login-paypal.com/signin"))
        let confirmation = LinkConfirmation(url: url, accessibility: true)
        let title = confirmation.title.replacingOccurrences(of: "\u{200B}", with: "")
        #expect(title == "…com.secure-login-paypal.com")
        #expect(title.count <= 28)
        #expect(confirmation.isShortened)
        #expect(confirmation.url == url)
    }

    @Test func aHostThatFitsIsShownUnchanged() throws {
        let host = "www.paypal.com.secure-login.com"
        #expect(LinkConfirmation.shortened(host: host, limit: 48) == host)
        let url = try #require(URL(string: "https://mail.example.com/"))
        #expect(LinkConfirmation(url: url, accessibility: true).title == "mail.example.com")
    }

    @Test func wholeLabelsAreDroppedFromTheFront() {
        let host = "links.mail.notifications.accounts.example-bank.co"
        #expect(LinkConfirmation.shortened(host: host, limit: 28) == "…accounts.example-bank.co")
        #expect(LinkConfirmation.shortened(host: host, limit: 48) == "…mail.notifications.accounts.example-bank.co")
    }

    @Test func theLastTwoLabelsAreShownWholeEvenPastTheLimit() {
        let long = String(repeating: "b", count: 40)
        #expect(LinkConfirmation.shortened(host: "www.\(long).com", limit: 28) == "…\(long).com")
        // Nothing can be dropped without cutting the last two labels.
        #expect(LinkConfirmation.shortened(host: "\(long).com", limit: 28) == "\(long).com")
        #expect(LinkConfirmation.shortened(host: long, limit: 28) == long)
    }

    @Test func theHostRemainsTheActualDestinationEvenWithUserInfoAndAnIDN() throws {
        let deceptive = try #require(URL(string: "https://example.com@evil.test/"))
        let confirmation = LinkConfirmation(url: deceptive, accessibility: false)
        #expect(confirmation.title == "evil.test")
        #expect(confirmation.preview == deceptive.absoluteString)
        let lookalike = try #require(URL(string: "https://xn--pple-43d.com/\(String(repeating: "x", count: 100))"))
        let idn = LinkConfirmation(url: lookalike, accessibility: false)
        #expect(idn.title == "xn--pple-43d.\u{200B}com")
        #expect(idn.url.absoluteString == lookalike.absoluteString)
    }

    @Test func accessibilitySizesBoundEvenModeratelyLongPreviews() throws {
        let url = try #require(URL(string: "http://example.com/short-but-not-tiny"))
        let standard = LinkConfirmation(url: url, accessibility: false)
        let large = LinkConfirmation(url: url, accessibility: true)
        #expect(!standard.isShortened)
        #expect(large.isShortened)
        #expect(large.preview.count < standard.preview.count)
        #expect(large.preview.hasPrefix("http://…"))
        #expect(large.url == standard.url)
    }

    @Test func accessibilityTextOnShortDisplaysOpensTheFullAddressDirectly() throws {
        let url = try #require(URL(string: "https://example.com/" + String(repeating: "x", count: 300)))
        let short = try #require(URL(string: "https://example.com/"))
        #expect(LinkConfirmation(url: url, accessibility: true, availableHeight: 678).opensFullLinkDirectly)
        #expect(!LinkConfirmation(url: url, accessibility: true, availableHeight: 844).opensFullLinkDirectly)
        #expect(!LinkConfirmation(url: url, accessibility: false, availableHeight: 678).opensFullLinkDirectly)
        #expect(!LinkConfirmation(url: short, accessibility: true, availableHeight: 678).opensFullLinkDirectly)
    }
}
