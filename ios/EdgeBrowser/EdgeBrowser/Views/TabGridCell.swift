import SwiftUI
import UIKit

struct TabGridCell: View {
    @ObservedObject var tab: BrowserTab
    let isActive: Bool
    var onSelect: () -> Void
    var onClose: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(tab.title)
                    .font(.caption)
                    .lineLimit(1)
                    .padding(.leading, 8)
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.caption2)
                        .padding(6)
                }
            }
            .padding(.vertical, 4)
            .background(tab.isPrivate ? Color.purple.opacity(0.25) : Color(uiColor: .systemGray5))

            ZStack {
                Color(uiColor: .systemBackground)
                if let snapshotData = tab.snapshot, let image = UIImage(data: snapshotData) {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    Image(systemName: tab.isPrivate ? "eyeglasses" : "globe")
                        .font(.system(size: 32))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(height: 130)
            .clipped()
        }
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(isActive ? Color.accentColor : Color.clear, lineWidth: 2)
        )
        .onTapGesture(perform: onSelect)
    }
}
