import SwiftUI

struct ToolbarView: View {
    @ObservedObject var tab: BrowserTab
    let tabCount: Int

    var onBack: () -> Void
    var onForward: () -> Void
    var onShare: () -> Void
    var onShowTabs: () -> Void
    var onShowMenu: () -> Void

    var body: some View {
        HStack {
            toolbarButton("chevron.left", enabled: tab.canGoBack, action: onBack)
            Spacer()
            toolbarButton("chevron.right", enabled: tab.canGoForward, action: onForward)
            Spacer()
            toolbarButton("square.and.arrow.up", enabled: tab.url != nil, action: onShare)
            Spacer()
            Button(action: onShowTabs) {
                ZStack {
                    RoundedRectangle(cornerRadius: 5)
                        .strokeBorder(.primary, lineWidth: 1.5)
                        .frame(width: 26, height: 22)
                    Text("\(tabCount)")
                        .font(.system(size: 12, weight: .semibold))
                }
            }
            Spacer()
            toolbarButton("ellipsis", enabled: true, action: onShowMenu)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 10)
    }

    private func toolbarButton(_ systemImage: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 18))
        }
        .disabled(!enabled)
        .foregroundStyle(enabled ? Color.primary : Color.secondary.opacity(0.4))
    }
}
