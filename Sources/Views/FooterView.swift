import SwiftUI
import SwiftData

struct FooterView: View {
    @Environment(\.modelContext) private var context
    @Query private var tasks: [TodoTask]
    @AppStorage("hideCompleted") var hideCompleted: Bool = false

    private var pendingCount: Int { tasks.filter { !$0.isDone }.count }
    private var completedCount: Int { tasks.filter { $0.isDone }.count }
    private var totalCount: Int { tasks.count }

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Toggle(isOn: $hideCompleted) {
                    Text("완료 항목 숨기기")
                        .font(.system(size: 12))
                }
                .toggleStyle(.switch)
                .controlSize(.small)
                Spacer()
                Text("\(pendingCount) / \(totalCount)")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            Button(action: clearCompleted) {
                HStack {
                    Image(systemName: "trash")
                    Text("완료 항목 모두 지우기")
                    Spacer()
                }
                .font(.system(size: 12))
                .padding(.vertical, 4)
            }
            .buttonStyle(.plain)
            .disabled(completedCount == 0)
            .foregroundStyle(completedCount == 0 ? .secondary : .primary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private func clearCompleted() {
        for task in tasks where task.isDone {
            context.delete(task)
        }
    }
}
