import SwiftUI
import SwiftData

struct TaskInputView: View {
    @Environment(\.modelContext) private var context
    @State private var text: String = ""
    @State private var pendingTags: [String] = []
    @FocusState var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "plus.circle.fill")
                    .foregroundStyle(.secondary)
                TextField("새 태스크 입력... (#태그 + 스페이스)", text: $text)
                    .textFieldStyle(.plain)
                    .focused($isFocused)
                    .onChange(of: text) { _, _ in extractTags() }
                    .onSubmit(submit)
                if !text.isEmpty || !pendingTags.isEmpty {
                    Button(action: submit) {
                        Image(systemName: "return")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color(nsColor: .controlBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 8))

            if !pendingTags.isEmpty {
                TagScrollRow(tags: pendingTags) { tag in
                    pendingTags.removeAll { $0 == tag }
                }
                .padding(.horizontal, 4)
            }
        }
    }

    /// 입력 텍스트에서 "#태그 "(스페이스로 완성된) 토큰을 뽑아 pendingTags로 옮기고 텍스트에서 제거한다.
    private func extractTags() {
        let pattern = "#([^\\s#]+)\\s"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return }
        var working = text
        var changed = false
        while let match = regex.firstMatch(in: working, range: NSRange(working.startIndex..., in: working)),
              let fullRange = Range(match.range, in: working),
              let tagRange = Range(match.range(at: 1), in: working) {
            let tag = String(working[tagRange])
            if !pendingTags.contains(tag) { pendingTags.append(tag) }
            working.removeSubrange(fullRange)
            changed = true
        }
        if changed { text = working }
    }

    private func submit() {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        context.insert(TodoTask(title: trimmed, tags: pendingTags))
        text = ""
        pendingTags = []
        isFocused = true
    }
}
