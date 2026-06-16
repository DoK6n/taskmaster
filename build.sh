#!/usr/bin/env bash
set -euo pipefail

# TaskMaster build script — swiftc 직접 컴파일 + .app 번들 구성
# 산출물: ./build/TaskMaster.app

cd "$(dirname "$0")"

# SwiftData 매크로(@Model 등)는 전체 Xcode 툴체인의 매크로 플러그인이 필요하다.
# Command Line Tools에는 플러그인이 없으므로 전체 Xcode.app을 찾아 DEVELOPER_DIR로 지정한다.
resolve_developer_dir() {
    local current
    current="$(xcode-select -p 2>/dev/null || true)"
    # 현재 선택된 경로가 전체 Xcode이면 그대로 사용
    if [[ -d "${current}/Toolchains/XcodeDefault.xctoolchain/usr/lib/swift/host/plugins" ]]; then
        echo "${current}"; return
    fi
    # 후보: 표준 위치 → Spotlight 검색
    local candidate
    for candidate in "/Applications/Xcode.app/Contents/Developer" \
                     "${HOME}/Downloads/Xcode.app/Contents/Developer"; do
        if [[ -d "${candidate}/Toolchains/XcodeDefault.xctoolchain/usr/lib/swift/host/plugins" ]]; then
            echo "${candidate}"; return
        fi
    done
    local found
    found="$(mdfind "kMDItemCFBundleIdentifier == 'com.apple.dt.Xcode'" 2>/dev/null | head -1 || true)"
    if [[ -n "${found}" && -d "${found}/Contents/Developer" ]]; then
        echo "${found}/Contents/Developer"; return
    fi
    return 1
}

if DEV_DIR="$(resolve_developer_dir)"; then
    export DEVELOPER_DIR="${DEV_DIR}"
    echo "==> Using Xcode toolchain: ${DEVELOPER_DIR}"
else
    echo "❌ 전체 Xcode를 찾을 수 없습니다. SwiftData 매크로 컴파일에는 Xcode.app이 필요합니다."
    echo "   (Command Line Tools만으로는 빌드할 수 없습니다.)"
    exit 1
fi

APP_NAME="TaskMaster"
BUNDLE_ID="com.dokyun.taskmaster"
BUILD_DIR="build"
APP_DIR="${BUILD_DIR}/${APP_NAME}.app"
MACOS_DIR="${APP_DIR}/Contents/MacOS"
RESOURCES_DIR="${APP_DIR}/Contents/Resources"

echo "==> Cleaning previous build"
rm -rf "${BUILD_DIR}"
mkdir -p "${MACOS_DIR}" "${RESOURCES_DIR}"

echo "==> Collecting Swift sources"
SOURCES=()
while IFS= read -r -d '' f; do
    SOURCES+=("$f")
done < <(find Sources -name "*.swift" -print0)

echo "    Found ${#SOURCES[@]} Swift files:"
for s in "${SOURCES[@]}"; do echo "      - $s"; done

SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"
echo "==> SDK: ${SDK_PATH}"

echo "==> Compiling"
xcrun swiftc \
    -sdk "${SDK_PATH}" \
    -target arm64-apple-macos14.0 \
    -O \
    -parse-as-library \
    -module-name "${APP_NAME}" \
    -o "${MACOS_DIR}/${APP_NAME}" \
    "${SOURCES[@]}"

echo "==> Copying Info.plist"
cp Resources/Info.plist "${APP_DIR}/Contents/Info.plist"

echo "==> Setting bundle PkgInfo"
printf 'APPL????' > "${APP_DIR}/Contents/PkgInfo"

echo "==> Ad-hoc signing"
codesign --force --deep --sign - "${APP_DIR}"

echo ""
echo "✅ Build complete: ${APP_DIR}"
echo "   Run with: open ${APP_DIR}"
