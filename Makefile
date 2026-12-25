APP = .build/Pocket Bar.app

.PHONY: app check
app:
	swift build -c release --product PocketBar -Xswiftc -warnings-as-errors
	mkdir -p "$(APP)"/Contents/MacOS
	cp Info.plist "$(APP)"/Contents/
	plutil -insert PocketBarBuildTime -integer $(shell date +%s) "$(APP)"/Contents/Info.plist
	cp .build/release/PocketBar "$(APP)"/Contents/MacOS/
	codesign --force --sign - "$(APP)"

check: app
	swift format lint --strict --recursive Package.swift Sources Tests
	swift test
	plutil -lint "$(APP)"/Contents/Info.plist
	codesign --verify --strict --verbose "$(APP)"
