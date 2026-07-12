#!/bin/sh
set -eu

OUTPUT="${TMPDIR:-/tmp}/typist-tests"

swiftc \
    Sources/Typist/Models/Snippet.swift \
    Sources/Typist/Models/DictationSession.swift \
    Sources/Typist/Services/AppPaths.swift \
    Sources/Typist/Services/AudioStorageService.swift \
    Sources/Typist/Services/DictationSessionStore.swift \
    Sources/Typist/Services/TranscriptCleanupService.swift \
    Sources/Typist/Services/TranscriptRewriteService.swift \
    Sources/Typist/Services/TypistError.swift \
    Tests/TypistTests/TestRunner.swift \
    -lsqlite3 \
    -o "$OUTPUT"

"$OUTPUT"
