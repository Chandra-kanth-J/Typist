#!/bin/sh
set -eu

APP_DIR=".build/app/Typist.app"
LEGACY_APP_DIR=".build/app/VoiceSnippet.app"
INSTALL_APP=0
OPEN_APP=0
INSTALL_DIR="${INSTALL_DIR:-$HOME/Applications}"
CONTENTS="$APP_DIR/Contents"
MACOS="$CONTENTS/MacOS"
RESOURCES="$CONTENTS/Resources"
FRAMEWORKS="$CONTENTS/Frameworks"
SIGNING_IDENTITY="${CODE_SIGN_IDENTITY:-}"

while [ "$#" -gt 0 ]; do
    case "$1" in
        --install)
            INSTALL_APP=1
            ;;
        --open)
            OPEN_APP=1
            ;;
        --install-dir)
            shift
            if [ "$#" -eq 0 ]; then
                echo "Error: --install-dir requires a path." >&2
                exit 1
            fi
            INSTALL_DIR="$1"
            ;;
        -h|--help)
            echo "Usage: $0 [--install] [--open] [--install-dir PATH]"
            exit 0
            ;;
        *)
            echo "Error: unknown option: $1" >&2
            echo "Usage: $0 [--install] [--open] [--install-dir PATH]" >&2
            exit 1
            ;;
    esac
    shift
done

if [ -z "$SIGNING_IDENTITY" ] && [ "${USE_LOCAL_SIGNING_IDENTITY:-0}" = "1" ] && [ -f ".local-signing-identity" ]; then
    SIGNING_IDENTITY="$(cat .local-signing-identity)"
fi

swift build -c debug

rm -rf "$APP_DIR" "$LEGACY_APP_DIR"
mkdir -p "$MACOS" "$RESOURCES" "$FRAMEWORKS"
cp ".build/debug/Typist" "$MACOS/Typist"
cp "Resources/Info.plist" "$CONTENTS/Info.plist"

WHISPER_FRAMEWORK="$(find .build/artifacts -type d -path '*/macos-arm64_x86_64/whisper.framework' -print -quit)"
if [ -z "$WHISPER_FRAMEWORK" ]; then
    echo "Error: whisper.framework was not found in SwiftPM artifacts." >&2
    exit 1
fi
cp -R "$WHISPER_FRAMEWORK" "$FRAMEWORKS/whisper.framework"

if ! otool -l "$MACOS/Typist" | grep -Fq '@executable_path/../Frameworks'; then
    install_name_tool -add_rpath '@executable_path/../Frameworks' "$MACOS/Typist"
fi

sign_ad_hoc() {
    echo "Warning: local signing identity not found or not trusted; using an ad-hoc signature."
    codesign \
        --force \
        --deep \
        --sign - \
        --identifier "local.typist.app" \
        "$APP_DIR"
}

if [ -n "$SIGNING_IDENTITY" ] && security find-identity -v -p codesigning | grep -Fq "\"$SIGNING_IDENTITY\""; then
    codesign \
        --force \
        --deep \
        --sign "$SIGNING_IDENTITY" \
        --identifier "local.typist.app" \
        "$APP_DIR"

    if ! codesign --verify --deep --strict --verbose=2 "$APP_DIR"; then
        sign_ad_hoc
    fi
else
    sign_ad_hoc
fi

codesign --verify --deep --strict --verbose=2 "$APP_DIR"

echo "Built $APP_DIR"

if [ "$INSTALL_APP" -eq 1 ]; then
    DEST_APP_DIR="$INSTALL_DIR/Typist.app"
    LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

    mkdir -p "$INSTALL_DIR"
    rm -rf "$DEST_APP_DIR"
    ditto "$APP_DIR" "$DEST_APP_DIR"

    if [ -x "$LSREGISTER" ]; then
        "$LSREGISTER" -f "$DEST_APP_DIR"
    fi

    echo "Installed and registered $DEST_APP_DIR"

    if [ "$OPEN_APP" -eq 1 ]; then
        open "$DEST_APP_DIR"
    fi
elif [ "$OPEN_APP" -eq 1 ]; then
    open "$APP_DIR"
fi
