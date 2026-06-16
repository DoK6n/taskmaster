import SwiftUI

/// 작은 태그 칩. onRemove가 있으면 우측에 ✕ 노출(입력 영역의 임시 태그용).
struct TagChip: View {
    let tag: String
    var onRemove: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 3) {
            Text("#\(tag)")
                .font(.caption2)
                .lineLimit(1)
            if let onRemove {
                Button(action: onRemove) {
                    Image(systemName: "xmark")
                        .font(.system(size: 8, weight: .bold))
                        .padding(3)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(Color.secondary.opacity(0.12))
        .clipShape(Capsule())
        .fixedSize()
    }
}

/// 태그들을 가로로 나열하고, 많아지면 가로 스크롤되는 행.
struct TagScrollRow: View {
    let tags: [String]
    var onRemove: ((String) -> Void)? = nil

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(tags, id: \.self) { tag in
                    TagChip(tag: tag, onRemove: onRemove.map { remove in { remove(tag) } })
                }
            }
        }
    }
}
