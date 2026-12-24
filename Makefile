APP = .build/Foldbar.app

.PHONY: app check
app:
	swift build -c release --product Foldbar -Xswiftc -warnings-as-errors
	mkdir -p $(APP)/Contents/MacOS
	cp Info.plist $(APP)/Contents/
	cp .build/release/Foldbar $(APP)/Contents/MacOS/
	codesign --force --sign - $(APP)

check: app
	swift format lint --strict --recursive Package.swift Sources Tests
	swift test
	plutil -lint $(APP)/Contents/Info.plist
	codesign --verify --strict --verbose $(APP)
