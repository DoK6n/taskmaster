import Foundation
import SwiftData
import UserNotifications

/// "알림" 태그가 붙은 미완료 태스크를 1시간마다 로컬 알림으로 리마인드한다.
/// 태스크 상태가 바뀔 때마다 sync(tasks:)를 호출하면 예약 알림을 현재 상태에 맞게 동기화한다.
final class ReminderScheduler: NSObject, UNUserNotificationCenterDelegate {
    static let shared = ReminderScheduler()
    /// 이 태그가 붙은 미완료 태스크만 리마인드 대상이 된다.
    static let reminderTag = "알림"
    /// 이 앱이 등록한 알림만 건드리기 위한 식별자 접두사
    private static let idPrefix = "tm-reminder-"
    /// 리마인드 반복 주기(1시간)
    private static let interval: TimeInterval = 3600

    private let center = UNUserNotificationCenter.current()

    /// 앱 시작 시 1회 호출: 델리게이트 연결 + 알림 권한 요청
    func setUp() {
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    /// 예약 알림을 현재 태스크 상태와 동기화한다.
    /// - 대상: 미완료이면서 "알림" 태그가 있는 태스크 → "{제목} 다 했어?" 1시간 반복 알림
    /// - 이미 같은 내용으로 예약된 알림은 그대로 두어 반복 타이머를 유지한다.
    /// - 완료/삭제/태그 제거된 태스크의 알림은 취소한다.
    func sync(tasks: [TodoTask]) {
        var desired: [String: String] = [:] // identifier → 알림 본문
        for task in tasks where !task.isDone && task.tags.contains(Self.reminderTag) {
            desired[Self.idPrefix + identifier(for: task)] = "\(task.title) 다 했어?"
        }

        center.getPendingNotificationRequests { [center] pending in
            var keep = Set<String>()
            var stale: [String] = []
            var existing = Set<String>() // 이번 sync 이전에 이미 예약돼 있던 식별자
            for request in pending where request.identifier.hasPrefix(Self.idPrefix) {
                existing.insert(request.identifier)
                if desired[request.identifier] == request.content.body {
                    keep.insert(request.identifier) // 동일 내용 → 타이머 유지
                } else {
                    stale.append(request.identifier) // 대상 아님/제목 변경 → 제거
                }
            }
            if !stale.isEmpty {
                center.removePendingNotificationRequests(withIdentifiers: stale)
            }
            for (id, body) in desired where !keep.contains(id) {
                let content = UNMutableNotificationContent()
                content.title = "TaskMaster"
                content.body = body
                content.sound = .default
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: Self.interval, repeats: true)
                center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))

                // 완전히 새로 등록된 리마인더(제목 변경 갱신이 아닌)라면 즉시 안내 알림을 1회 표시
                if !existing.contains(id) {
                    let intro = UNMutableNotificationContent()
                    intro.title = "TaskMaster"
                    intro.body = "1시간마다 다 했는지 체크할꺼임"
                    intro.sound = .default
                    center.add(UNNotificationRequest(identifier: id + "-intro", content: intro, trigger: nil))
                }
            }
        }
    }

    /// 태스크별 안정 식별자. persistentModelID는 같은 스토어 내에서 영속적으로 유지된다.
    private func identifier(for task: TodoTask) -> String {
        String(describing: task.persistentModelID)
    }

    // MARK: - UNUserNotificationCenterDelegate

    /// 앱이 활성 상태여도 배너와 사운드를 표시한다(메뉴바 앱은 포그라운드로 판정될 수 있음).
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
