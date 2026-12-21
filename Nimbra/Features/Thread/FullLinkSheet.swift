import SwiftUI

/// A shortened link's exact address, selectable and scrollable before leaving the app.
struct FullLinkSheet: View {
    let url: URL
    let open: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            SheetNavBar("Full Link", leading: .close) { dismiss() }
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(verbatim: url.shownHost)
                        .nimbraText(.headline)
                        .foregroundStyle(Color.textPrimary)
                        .textSelection(.enabled)
                    Text(verbatim: url.absoluteString)
                        .nimbraText(.mono)
                        .foregroundStyle(Color.textPrimary)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(Color.surfaceHover, in: .rect(cornerRadius: 14))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
            }
            VStack(spacing: 10) {
                Button {
                    UIPasteboard.general.url = url
                } label: {
                    Text("Copy Link")
                        .nimbraText(.headline)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
                PrimaryButton("Open Link") {
                    dismiss()
                    open()
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .background(Color.bgList)
        .presentationDetents([.large])
    }
}
