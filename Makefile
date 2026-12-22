.PHONY: build test package validate preview

build:
	./macOS/scripts/build.sh

test:
	./macOS/scripts/test.sh

package: test build
	./macOS/scripts/package.sh

validate: build
	.build/QuietBar.app/Contents/MacOS/QuietBar --validate

preview: build
	QUIETBAR_PREVIEWS="$(CURDIR)/docs" .build/QuietBar.app/Contents/MacOS/QuietBar --validate

.PHONY: icon
icon:
	mkdir -p .build/QuietBar.iconset
	xcrun swift macOS/scripts/Icon.swift
	iconutil -c icns .build/QuietBar.iconset -o macOS/Resources/QuietBar.icns
	cp .build/QuietBar.iconset/icon_128x128@2x.png docs/icon.png
