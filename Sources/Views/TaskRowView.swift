import SwiftUI
import SwiftData

struct TaskRowView: View {
    @Environment(\.modelContext) private var context
    let task: TodoTask
    /// 상대 시간 계산 기준 시각. 부모 타이머가 1분마다 바꿔 행을 재렌더한다.
    var referenceDate: Date = Date()
    @State private var isHovering = false
    @State private var isEditing = false
    @State private var draftTitle = ""
    @FocusState private var isFieldFocused: Bool
    @State private var isAddingTag = false
    @State private var newTag = ""
    @FocusState private var isTagFieldFocused: Bool

    var body: some View {
        HStack(spacing: 10) {
            Button(action: { task.toggleDone() }) {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 16))
                    .foregroundStyle(task.isDone ? Color.accentColor : .secondary)
            }
            .buttonStyle(.plain)

            if isEditing {
                TextField("", text: $draftTitle)
                    .textFieldStyle(.plain)
                    .focused($isFieldFocused)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onSubmit(commitEdit)
                    .onChange(of: isFieldFocused) { _, focused in
                        if !focused { commitEdit() }
                    }
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title)
                        .strikethrough(task.isDone, color: .secondary)
                        .foregroundStyle(task.isDone ? .secondary : .primary)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            guard !task.isDone else { return }
                            beginEdit()
                        }

                    HStack(spacing: 6) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 4) {
                                ForEach(task.tags, id: \.self) { tag in
                                    TagChip(tag: tag, onRemove: tagsEditable ? { task.removeTag(tag) } : nil)
                                }
                                if isAddingTag {
                                    TextField("태그", text: $newTag)
                                        .textFieldStyle(.plain)
                                        .font(.caption2)
                                        .frame(width: 56)
                                        .focused($isTagFieldFocused)
                                        .onSubmit(commitNewTag)
                                        .onChange(of: isTagFieldFocused) { _, focused in
                                            if !focused { isAddingTag = false; newTag = "" }
                                        }
                                } else if isHovering {
                                    Button(action: beginAddTag) {
                                        Image(systemName: "plus.circle")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    .buttonStyle(.plain)
                                    .help("태그 추가")
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        Text(Self.dateLabel(for: task.createdAt, relativeTo: referenceDate))
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .fixedSize()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            if isHovering && !isEditing {
                Button(action: { context.delete(task) }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("삭제")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .onHover { isHovering = $0 }
    }

    private static let absoluteFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "yyyy.MM.dd HH:mm"
        return f
    }()

    /// 1시간 이내는 상대 시간("3분 전", "방금"), 1시간 1분부터는 절대 날짜로 표시
    static func dateLabel(for date: Date, relativeTo now: Date = Date()) -> String {
        let seconds = now.timeIntervalSince(date)
        if seconds < 60 {
            return "방금"
        } else if seconds <= 3600 {
            let minutes = Int(seconds / 60)
            return "\(minutes)분 전"
        } else {
            return absoluteFormatter.string(from: date)
        }
    }

    /// 호버 중이거나 태그 추가 중일 때 칩에 제거(✕) 버튼을 노출
    private var tagsEditable: Bool { isHovering || isAddingTag }

    private func beginAddTag() {
        newTag = ""
        isAddingTag = true
        isTagFieldFocused = true
    }

    private func commitNewTag() {
        let trimmed = newTag.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { isAddingTag = false; newTag = ""; return }
        task.addTag(trimmed)
        newTag = ""
        isTagFieldFocused = true // 연속 추가를 위해 포커스 유지
    }

    private func beginEdit() {
        draftTitle = task.title
        isEditing = true
        isFieldFocused = true
    }

    private func commitEdit() {
        guard isEditing else { return }
        task.rename(to: draftTitle)
        isEditing = false
    }
}
