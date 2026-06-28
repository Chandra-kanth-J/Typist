#!/bin/sh
set -eu

swift build -c debug

APP_DIR=".build/app/Typist.app"
LEGACY_APP_DIR=".build/app/VoiceSnippet.app"
CONTENTS="$APP_DIR/Contents"
MACOS="$CONTENTS/MacOS"
RESOURCES="$CONTENTS/Resources"
SIGNING_IDENTITY="${CODE_SIGN_IDENTITY:-}"

if [ -z "$SIGNING_IDENTITY" ] && [ -f ".local-signing-identity" ]; then
    SIGNING_IDENTITY="$(cat .local-signing-identity)"
fi

rm -rf "$APP_DIR" "$LEGACY_APP_DIR"
mkdir -p "$MACOS" "$RESOURCES"
cp ".build/debug/Typist" "$MACOS/Typist"
cp "Resources/Info.plist" "$CONTENTS/Info.plist"

if [ -n "$SIGNING_IDENTITY" ] && security find-identity -v -p codesigning | grep -Fq "\"$SIGNING_IDENTITY\""; then
    codesign \
        --force \
        --deep \
        --sign "$SIGNING_IDENTITY" \
        --identifier "local.typist.app" \
        "$APP_DIR"
else
    echo "Warning: local signing identity not found; using an ad-hoc signature."
    codesign \
        --force \
        --deep \
        --sign - \
        --identifier "local.typist.app" \
        "$APP_DIR"
fi

echo "Built $APP_DIR"
