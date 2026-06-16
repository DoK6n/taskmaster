# TaskMaster

> macOS 메뉴바에 상주하는 초경량 To-Do 앱

SwiftUI `MenuBarExtra` 기반의 메뉴바 todo 앱입니다. Dock에 표시되지 않고 메뉴바에서 바로 태스크를 추가/완료/관리할 수 있습니다.

## 주요 기능

- ✅ **태스크 추가/완료/삭제** — 입력 후 Enter, 체크박스 토글, hover 시 ✕ 삭제
- 🏷️ **태그** — 입력 시 `#태그 ` (스페이스로 완성) 형태로 태그 부착, 행에서 추가/제거 가능
- 👁️ **완료 항목 숨기기** — 토글로 완료 항목 숨김 (데이터는 유지)
- 🧹 **완료 항목 모두 지우기** — 완료된 태스크 일괄 삭제
- 🔢 **카운터** — `미완료 / 전체` 표시, 메뉴바 아이콘이 미완료 유무에 따라 변경
- 🕒 **상대 시간 표시** — 생성 1시간 이내는 "N분 전", 이후는 절대 날짜
- 💾 **자동 영속화** — SwiftData로 저장, 앱 재실행 시 복원

## 기술 스택

| 영역 | 사용 |
|------|------|
| 언어/UI | Swift 6, SwiftUI |
| 메뉴바 | `MenuBarExtra(style: .window)` |
| 데이터 영속화 | **SwiftData** (`@Model` / `@Query`) |
| 최소 지원 | macOS 14.0+ |
| 외부 의존성 | 없음 (순수 SwiftUI / SwiftData / Foundation) |

## 빌드 & 실행

```bash
./build.sh
open build/TaskMaster.app
```

`build.sh`는 `swiftc`로 직접 컴파일 후 `build/TaskMaster.app` 번들을 생성하고 ad-hoc 서명까지 수행합니다.

### ⚠️ 빌드에는 전체 Xcode가 필요합니다

SwiftData의 `@Model` / `@Query` 매크로를 펼치려면 매크로 플러그인(`libSwiftDataMacros.dylib`)이 필요한데, 이는 **전체 Xcode.app에만 포함**되며 Command Line Tools에는 없습니다.

- `build.sh`는 전체 Xcode를 자동 탐지합니다 (`xcode-select` 경로 → `/Applications/Xcode.app` → `~/Downloads/Xcode.app` → Spotlight 순).
- 전체 Xcode가 없으면 빌드가 중단됩니다.
- 에디터(SourceKit)에서 매크로 관련 에러가 보이면 Xcode를 기본 툴체인으로 지정하세요:
  ```bash
  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
  ```

> 참고: **빌드된 `.app` 실행에는 Xcode가 필요 없습니다.** SwiftData는 macOS 14+에 기본 내장되어 있어, 최종 사용자는 Xcode 없이 실행만 하면 됩니다.

## 프로젝트 구조

```
taskmaster/
├── build.sh                          # swiftc 직접 컴파일 + .app 번들링
├── Resources/
│   └── Info.plist                    # LSUIElement = YES (Dock 미표시)
└── Sources/
    ├── TaskMasterApp.swift           # @main, MenuBarExtra + ModelContainer
    ├── Models/
    │   └── Task.swift                # @Model TodoTask + mutation 메서드
    ├── Stores/
    │   └── LegacyMigrator.swift      # 구 UserDefaults → SwiftData 1회성 이관
    └── Views/
        ├── MenuBarView.swift         # 팝오버 루트 뷰 (@Query)
        ├── TaskInputView.swift       # 상단 입력 + 태그 추출
        ├── TaskRowView.swift         # 개별 태스크 행
        ├── FooterView.swift          # 토글 / 카운터 / 지우기
        └── TagView.swift             # 태그 칩 / 가로 스크롤 행
```

## 데이터 저장

- **저장소**: SwiftData (SQLite 기반)
- **위치**: `~/Library/Application Support/default.store`
- **설정값**(`hideCompleted`)은 `@AppStorage`(UserDefaults)로 별도 관리

### 마이그레이션

이전 버전은 데이터를 UserDefaults(`taskmaster.tasks.v1` 키, JSON)에 저장했습니다.
`LegacyMigrator`가 앱 최초 실행 시 구 데이터를 SwiftData로 **1회성 이관**합니다.

- 이관 여부는 `taskmaster.migratedToSwiftData` 플래그로 기록 (중복 이관 방지)
- 구 UserDefaults 데이터는 롤백 대비로 삭제하지 않고 남겨둡니다

## 향후 확장 (out of scope)

글로벌 단축키, 우선순위/마감일, 드래그 정렬, iCloud 동기화, LaunchAtLogin, 코드 사이닝 + 공증 + DMG 배포 등.

## 라이선스

[MIT License](LICENSE) © 2026 dokyun.kim
