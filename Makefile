APP = .build/Pocket Bar.app
SPARKLE = .build/artifacts/sparkle/Sparkle
VERSION = $(shell plutil -extract CFBundleShortVersionString raw Info.plist)
DIST = .build/PocketBar-$(VERSION)

.PHONY: app check release
app:
	swift build -c release --product PocketBar -Xswiftc -warnings-as-errors -Xlinker -rpath -Xlinker @executable_path/../Frameworks
	mkdir -p "$(APP)"/Contents/MacOS "$(APP)"/Contents/Resources
	cp Info.plist "$(APP)"/Contents/
	plutil -insert PocketBarBuildTime -integer $(shell date +%s) "$(APP)"/Contents/Info.plist
	cp .build/release/PocketBar "$(APP)"/Contents/MacOS/
	ditto .build/release/Sparkle.framework "$(APP)"/Contents/Frameworks/Sparkle.framework
	cp $(SPARKLE)/LICENSE "$(APP)"/Contents/Resources/Sparkle-LICENSE.txt
	codesign --force --sign - "$(APP)"

check: app
	swift format lint --strict --recursive Package.swift Sources Tests
	swift test
	plutil -lint "$(APP)"/Contents/Info.plist
	codesign --verify --deep --strict --verbose "$(APP)"

release: check
	lipo -verify_arch arm64 "$(APP)"/Contents/MacOS/PocketBar
	mkdir "$(DIST)"
	ditto -c -k --norsrc --keepParent "$(APP)" "$(DIST)/PocketBar-$(VERSION)-arm64.zip"
	$(SPARKLE)/bin/generate_appcast --account local.pocketbar.PocketBar --maximum-deltas 0 \
		--download-url-prefix "https://github.com/rvanhorn/pocket-bar/releases/download/v$(VERSION)/" "$(DIST)"
	xmllint --xpath '/rss/channel/item/enclosure/@*[local-name()="edSignature" and string-length(.) > 0]' "$(DIST)/appcast.xml"
