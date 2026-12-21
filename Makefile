.PHONY: build run install test
PREFIX ?= /Applications

build:
	@sh macos/build.sh

run: build
	open build/Workstation.app

install: build
	@mkdir -p "$(PREFIX)"
	@test ! -e "$(PREFIX)/Workstation.app" || { echo "Move the existing Workstation.app before installing."; exit 1; }
	ditto build/Workstation.app "$(PREFIX)/Workstation.app"

test:
	mkdir -p build
	swiftc -parse-as-library macos/Models.swift tests/ModelTests.swift -o build/ModelTests
	build/ModelTests
