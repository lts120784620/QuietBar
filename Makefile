.PHONY: build test package validate preview

build:
	./scripts/build.sh

test:
	./scripts/test.sh

package: test build
	./scripts/package.sh

validate: build
	.build/QuietBar.app/Contents/MacOS/QuietBar --validate

preview: build
	QUIETBAR_PREVIEWS="$(CURDIR)/docs" .build/QuietBar.app/Contents/MacOS/QuietBar --validate

.PHONY: icon
icon:
	mkdir -p .build/QuietBar.iconset
	xcrun swift scripts/Icon.swift
	iconutil -c icns .build/QuietBar.iconset -o Resources/QuietBar.icns
	cp .build/QuietBar.iconset/icon_128x128@2x.png docs/icon.png
