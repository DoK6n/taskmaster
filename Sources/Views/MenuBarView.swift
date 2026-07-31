import SwiftUI
import SwiftData

struct MenuBarView: View {
    @Query(sort: \TodoTask.createdAt, order: .reverse) private var tasks: [TodoTask]
    @AppStorage("hideCompleted") var hideCompleted: Bool = false

    /// 상대 시간 표시("N분 전") 갱신용. hasRecentTask일 때만 60초마다 now를 바꿔 재렌더한다.
    @State private var now = Date()
    private let ticker = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

    /// 생성된 지 1시간(3600초) 이내인 태스크가 하나라도 있는지
    private var hasRecentTask: Bool {
        tasks.contains { now.timeIntervalSince($0.createdAt) <= 3600 }
    }

    /// 리마인더 동기화 트리거용 시그니처. 완료 여부·제목·태그가 바뀌면 값이 달라진다.
    private var reminderSignature: String {
        tasks.map { "\($0.persistentModelID)|\($0.isDone)|\($0.title)|\($0.tags.joined(separator: ","))" }
            .joined(separator: "\n")
    }

    private var visibleTasks: [TodoTask] {
        if hideCompleted {
            return tasks.filter { !$0.isDone }
        } else {
            return tasks.sorted { lhs, rhs in
                if lhs.isDone != rhs.isDone { return !lhs.isDone }
                return lhs.createdAt > rhs.createdAt
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                HStack {
                    Text("TaskMaster")
                        .font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Button(action: { NSApp.terminate(nil) }) {
                        Image(systemName: "power")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("종료")
                }
                TaskInputView()
            }
            .padding(.horizontal, 12)
            .padding(.top, 12)
            .padding(.bottom, 8)

            Divider()

            if visibleTasks.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(visibleTasks) { task in
                            TaskRowView(task: task, referenceDate: now)
                            if task.id != visibleTasks.last?.id {
                                Divider().padding(.leading, 38)
                            }
                        }
                    }
                }
                .frame(maxHeight: 360)
            }

            Divider()
            FooterView()
        }
        .frame(width: 320)
        .onChange(of: reminderSignature) {
            ReminderScheduler.shared.sync(tasks: Array(tasks))
        }
        .onReceive(ticker) { tick in
            // 1시간 이내 항목이 있을 때만 갱신(재렌더 유발). 없으면 무시해 불필요한 갱신을 막는다.
            if hasRecentTask { now = tick }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: hideCompleted && !tasks.isEmpty ? "eye.slash" : "tray")
                .font(.system(size: 28))
                .foregroundStyle(.tertiary)
            Text(hideCompleted && !tasks.isEmpty ? "모든 미완료 태스크를 마쳤습니다" : "태스크가 없습니다")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }
}
