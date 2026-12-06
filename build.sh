#!/bin/bash
# Сборка OjHub.app для iOS-симулятора без Xcode-проекта.
# Использование:
#   ./build.sh            только собрать build/OjHub.app
#   ./build.sh run        собрать, поставить в симулятор, запустить
#   ./build.sh shot       сделать скриншот запущенного симулятора (build/shot.png)
#   ./build.sh log        стрим логов процесса OjHub
# Переменные: DEVICE="iPhone 15"  (имя симулятора, иначе первый доступный iPhone)
set -eu
cd "$(dirname "$0")"

APP=build/OjHub.app
BUNDLE_ID=xyz.objecthub.ojhub
SDK="$(xcrun --sdk iphonesimulator --show-sdk-path)"

case "$(uname -m)" in
	arm64) ARCH=arm64 ;;
	*)     ARCH=x86_64 ;;
esac

build() {
	rm -rf build
	mkdir -p "$APP"
	swiftc \
		-swift-version 5 \
		-target "$ARCH-apple-ios15.0-simulator" \
		-sdk "$SDK" \
		-import-objc-header OjHub-Bridging-Header.h \
		-o "$APP/OjHub" \
		Sources/OjHub/*.swift
	cp Info.plist "$APP/Info.plist"
	xcrun actool Sources/OjHub/Assets.xcassets \
		--compile "$APP" \
		--platform iphonesimulator \
		--minimum-deployment-target 15.0 \
		--target-device iphone \
		--app-icon AppIcon \
		--output-partial-info-plist build/assets-info.plist >/dev/null
	/usr/libexec/PlistBuddy -c "Merge build/assets-info.plist" "$APP/Info.plist"
	plutil -lint "$APP/Info.plist"
	echo "OK: $APP ($ARCH)"
}

# UDID симулятора: по имени из $DEVICE или первый доступный iPhone
pick_device() {
	local udid=""
	if [ -n "${DEVICE:-}" ]; then
		udid="$(xcrun simctl list devices available | grep -F "    $DEVICE (" | head -1 | grep -oE '[0-9A-F-]{36}' || true)"
	fi
	if [ -z "$udid" ]; then
		udid="$(xcrun simctl list devices available | grep -E '^ +iPhone ' | head -1 | grep -oE '[0-9A-F-]{36}' || true)"
	fi
	if [ -z "$udid" ]; then
		echo "Нет доступных iPhone-симуляторов: xcrun simctl list devices available" >&2
		exit 1
	fi
	echo "$udid"
}

run() {
	local udid
	udid="$(pick_device)"
	echo "Симулятор: $udid"
	xcrun simctl boot "$udid" 2>/dev/null || true
	xcrun simctl bootstatus "$udid" -b >/dev/null
	xcrun simctl uninstall "$udid" "$BUNDLE_ID" 2>/dev/null || true
	xcrun simctl install "$udid" "$APP"
	xcrun simctl launch --console-pty "$udid" "$BUNDLE_ID"
}

case "${1:-build}" in
	build) build ;;
	run)   build; run ;;
	shot)  xcrun simctl io booted screenshot build/shot.png; echo "build/shot.png" ;;
	log)   xcrun simctl spawn booted log stream --predicate 'process == "OjHub"' ;;
	*)     echo "build | run | shot | log" >&2; exit 1 ;;
esac
