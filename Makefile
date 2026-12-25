APP = .build/Pocket Bar.app
SPARKLE = .build/artifacts/sparkle/Sparkle
VERSION = $(shell plutil -extract CFBundleShortVersionString raw Info.plist)
DIST = .build/archive

.PHONY: app lint test verify check archive zip draft-notes notes github-notes
app:
	swift build -c release --product PocketBar -Xswiftc -warnings-as-errors -Xlinker -rpath -Xlinker @executable_path/../Frameworks
	mkdir -p "$(APP)"/Contents/MacOS "$(APP)"/Contents/Resources
	cp Info.plist "$(APP)"/Contents/
	plutil -insert PocketBarBuildTime -integer $(shell date +%s) "$(APP)"/Contents/Info.plist
	cp .build/release/PocketBar "$(APP)"/Contents/MacOS/
	cp AppIcon.icns AboutTray.png "$(APP)"/Contents/Resources/
	ditto .build/release/Sparkle.framework "$(APP)"/Contents/Frameworks/Sparkle.framework
	cp $(SPARKLE)/LICENSE "$(APP)"/Contents/Resources/Sparkle-LICENSE.txt
	codesign --force --sign - "$(APP)"

lint:
	swift format lint --strict --recursive Package.swift Sources Tests

test:
	swift test

verify:
	plutil -lint "$(APP)"/Contents/Info.plist
	codesign --verify --deep --strict --verbose "$(APP)"

check: app lint test verify

archive: check zip

zip:
	lipo -verify_arch arm64 "$(APP)"/Contents/MacOS/PocketBar
	mkdir -p "$(DIST)"
	ditto -c -k --norsrc --keepParent "$(APP)" "$(DIST)/PocketBar-$(VERSION)-arm64.zip"

draft-notes:
	@bash scripts/draft-notes.sh

notes:
	@awk -v version="[$(VERSION)]" '\
		/^## / { active = ($$2 == version && $$3 == "-"); next } \
		/^\[.*\]: / { active = 0 } \
		active && NF { if (found && blank) print ""; print; found = 1 } \
		{ blank = !NF } \
		END { if (!found) exit 1 }' CHANGELOG.md

github-notes: notes
	@awk -v ref="[$(VERSION)]:" -f scripts/github-notes.awk CHANGELOG.md README.md
