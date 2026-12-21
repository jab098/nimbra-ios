import Foundation
import Testing
@testable import Nimbra

struct ToastAlignmentTests {
    @Test func theCoverBalancesItsSystemInset() {
        let alignment = ToastAlignment.window(leadingInset: 0, trailingInset: 84)
        #expect(alignment.leading == 84)
        #expect(alignment.trailing == 0)
        #expect((382 + alignment.leading - alignment.trailing) / 2 == 233)
    }

    @Test func theOtherSideBalancesToo() {
        let alignment = ToastAlignment.window(leadingInset: 84, trailingInset: 0)
        #expect(alignment.leading == 0)
        #expect(alignment.trailing == 84)
    }

    @Test func symmetricInsetsKeepTheToastCentred() {
        #expect(ToastAlignment.window(leadingInset: 16, trailingInset: 16) == ToastAlignment())
    }

    @Test func duoLandscapeUsesTheReaderUntilInboxZero() {
        let columns = RegularColumnWidths(available: 867, isLandscape: true, trailingInset: 84)
        let reader = columns.toastAlignment(sidebarDocked: false, inboxZero: false, fullScreen: false)
        #expect(reader.leading == columns.list + 1)
        #expect(reader.trailing == 0)
        let zero = columns.toastAlignment(sidebarDocked: false, inboxZero: true, fullScreen: false)
        #expect(zero.leading == 84)
        #expect((867 + zero.leading - zero.trailing) / 2 == 475.5)
        // The reader alone is centred in the safe area, as its actions are.
        #expect(columns.toastAlignment(sidebarDocked: false, inboxZero: false, fullScreen: true) == ToastAlignment())
    }

    @Test func dockedIPadUsesTheArtworkBesideTheSidebarAtInboxZero() {
        let columns = RegularColumnWidths(available: 1210, isLandscape: true)
        let reader = columns.toastAlignment(sidebarDocked: true, inboxZero: false, fullScreen: false)
        #expect(reader.leading == 713)
        let zero = columns.toastAlignment(sidebarDocked: true, inboxZero: true, fullScreen: false)
        #expect(zero.leading == 336)
        #expect((1210 + zero.leading - zero.trailing) / 2 == 773)
    }

    @Test func hidingTheSidebarOrReadingFullScreenUsesTheVisibleRegion() {
        let columns = RegularColumnWidths(available: 1210, isLandscape: true)
        #expect(columns.toastAlignment(sidebarDocked: false, inboxZero: false, fullScreen: false).leading == 385)
        #expect(columns.toastAlignment(sidebarDocked: false, inboxZero: true, fullScreen: false) == ToastAlignment())
        #expect(columns.toastAlignment(sidebarDocked: true, inboxZero: false, fullScreen: true) == ToastAlignment())
    }

    @Test func regularPortraitCentresAcrossTheScreen() {
        let columns = RegularColumnWidths(available: 1032, isLandscape: false)
        #expect(columns.toastAlignment(sidebarDocked: false, inboxZero: false, fullScreen: false) == ToastAlignment())
        #expect(columns.toastAlignment(sidebarDocked: false, inboxZero: true, fullScreen: false) == ToastAlignment())
    }
}
