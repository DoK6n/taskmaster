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

    /// 스와이프로 드러나는 삭제 버튼의 폭
    private let deleteWidth: CGFloat = 68
    /// 드래그가 끝나 확정된 가로 오프셋(0=닫힘, -deleteWidth=열림)
    @State private var offsetX: CGFloat = 0
    /// 드래그 진행 중의 실시간 이동량
    @GestureState private var dragTranslation: CGFloat = 0

    /// 현재 콘텐츠 오프셋. 오른쪽으론 못 밀고(0) 왼쪽으론 삭제 버튼 폭까지만 허용
    private var currentOffset: CGFloat {
        min(0, max(-deleteWidth, offsetX + dragTranslation))
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            // 왼쪽 드래그로 콘텐츠가 비운 우측 공간을 붉은 삭제 버튼이 채운다.
            // 오프셋이 있을 때만 렌더링해 쉬는 상태(폭 0)에서 빨간색이 새어 보이지 않게 한다.
            if currentOffset < 0 {
                Button(action: delete) {
                    ZStack {
                        Color.red
                        Image(systemName: "trash.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(.white)
                    }
                }
                .buttonStyle(.plain)
                .frame(width: -currentOffset)
                .clipped()
                .help("삭제")
            }

            rowContent
                .offset(x: currentOffset)
        }
        .clipped()
        .contentShape(Rectangle())
        .onHover { isHovering = $0 }
        .gesture(swipeGesture)
    }

    private var rowContent: some View {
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
                            if currentOffset != 0 { closeSwipe(); return }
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

                        timerControls

                        Text(Self.dateLabel(for: task.createdAt, relativeTo: referenceDate))
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .fixedSize()
                    }
                    // 호버 시 나타나는 버튼(태그 ✕/＋, 타이머 ▶︎/↺)들이 줄 높이를
                    // 바꾸며 행이 덜컹거리지 않도록 두 번째 줄 높이를 고정한다.
                    .frame(height: 18)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }

    /// 작업 타이머 컨트롤. 진행 중이면 정지 버튼 + 초 단위 실시간 경과 시간,
    /// 아니면 누적 시간(있을 때)과 호버 시 시작 버튼을 노출해 평소 공간을 차지하지 않는다.
    @ViewBuilder
    private var timerControls: some View {
        if task.isRunning {
            if isHovering {
                resetButton
            }
            Button(action: { task.stopWork() }) {
                Image(systemName: "stop.circle.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.accentColor)
            }
            .buttonStyle(.plain)
            .help("작업 종료")

            // 진행 중인 행만 1초마다 재렌더해 실시간 경과 시간을 표시
            TimelineView(.periodic(from: .now, by: 1)) { timeline in
                Text(Self.durationLabel(task.elapsedSeconds(at: timeline.date)))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(Color.accentColor)
                    .fixedSize()
            }
        } else {
            if isHovering, !task.isDone {
                Button(action: { task.startWork() }) {
                    Image(systemName: "play.circle")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("작업 시작")
            }
            if isHovering, task.accumulatedSeconds >= 1 {
                resetButton
            }
            if task.accumulatedSeconds >= 1 {
                Text(Self.durationLabel(task.accumulatedSeconds))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.tertiary)
                    .fixedSize()
                    .help("누적 작업 시간")
            }
        }
    }

    /// 타이머 초기화 버튼. 진행 중 세션과 누적 시간을 모두 0으로 되돌린다.
    private var resetButton: some View {
        Button(action: { task.resetWork() }) {
            Image(systemName: "arrow.counterclockwise.circle")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .buttonStyle(.plain)
        .help("시간 초기화")
    }

    /// 작업 시간을 컴팩트하게 표시. 1시간 미만은 "M:SS", 이상은 "H:MM:SS"
    static func durationLabel(_ seconds: Double) -> String {
        let total = Int(seconds)
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        return h > 0
            ? String(format: "%d:%02d:%02d", h, m, s)
            : String(format: "%d:%02d", m, s)
    }

    /// 왼쪽으로 드래그하면 삭제 버튼을 드러내고, 절반 이상 끌면 열린 상태로 고정한다
    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 12)
            .updating($dragTranslation) { value, state, _ in
                state = value.translation.width
            }
            .onEnded { value in
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    offsetX = (offsetX + value.translation.width) < -deleteWidth / 2 ? -deleteWidth : 0
                }
            }
    }

    private func closeSwipe() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { offsetX = 0 }
    }

    private func delete() {
        withAnimation { context.delete(task) }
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
