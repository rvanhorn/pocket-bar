APP = .build/Pocket Bar.app
SPARKLE = .build/artifacts/sparkle/Sparkle
VERSION = $(shell plutil -extract CFBundleShortVersionString raw Info.plist)
DIST = .build/archive

.PHONY: app check archive notes github-notes
app:
	swift build -c release --product PocketBar -Xswiftc -warnings-as-errors -Xlinker -rpath -Xlinker @executable_path/../Frameworks
	mkdir -p "$(APP)"/Contents/MacOS "$(APP)"/Contents/Resources
	cp Info.plist "$(APP)"/Contents/
	plutil -insert PocketBarBuildTime -integer $(shell date +%s) "$(APP)"/Contents/Info.plist
	cp .build/release/PocketBar "$(APP)"/Contents/MacOS/
	cp AppIcon.icns "$(APP)"/Contents/Resources/
	ditto .build/release/Sparkle.framework "$(APP)"/Contents/Frameworks/Sparkle.framework
	cp $(SPARKLE)/LICENSE "$(APP)"/Contents/Resources/Sparkle-LICENSE.txt
	codesign --force --sign - "$(APP)"

check: app
	swift format lint --strict --recursive Package.swift Sources Tests
	swift test
	plutil -lint "$(APP)"/Contents/Info.plist
	codesign --verify --deep --strict --verbose "$(APP)"

archive: check
	lipo -verify_arch arm64 "$(APP)"/Contents/MacOS/PocketBar
	mkdir -p "$(DIST)"
	ditto -c -k --norsrc --keepParent "$(APP)" "$(DIST)/PocketBar-$(VERSION)-arm64.zip"

notes:
	@awk -v version="[$(VERSION)]" '\
		/^## / { active = ($$2 == version && $$3 == "-"); next } \
		/^\[.*\]: / { active = 0 } \
		active && NF { if (found && blank) print ""; print; found = 1 } \
		{ blank = !NF } \
		END { if (!found) exit 1 }' CHANGELOG.md

github-notes: notes
	@awk '\
		/^### Open Pocket Bar for the first time$$/ { active = 1; print ""; print; next } \
		active && /^#/ { exit } \
		active { print; if (index($$0, "Open Anyway")) found = 1 } \
		END { if (!found) exit 1 }' README.md
