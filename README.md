# Typist

Typist is an open-source macOS dictation app powered by local Whisper. Double-tap
`Fn`, speak, then double-tap `Fn` again. Typist stores the recording and
transcripts locally, copies the cleaned transcript, and attempts to paste it
into the text field that was active when recording began.

## Features

- Local transcription with whisper.cpp and `ggml-base.en`
- Compact floating recorder with live microphone levels
- Double-tap `Fn` to start and stop recording
- Persistent SQLite session history
- Original WAV recording retained for every dictation
- Raw and cleaned transcripts linked under one session ID
- Automatic paste with clipboard fallback
- Recording playback and Finder reveal from History
- No analytics or cloud sync

## Requirements

- macOS 13.3 or later
- Apple Silicon or Intel Mac with Swift 5.9 or later
- Microphone and Accessibility permissions
- Internet access for the one-time Whisper model download

## Build

```sh
git clone https://github.com/Chandra-kanth-J/Typist.git
cd Typist
./scripts/build-app.sh
open .build/app/Typist.app
```

To install Typist into your user Applications folder and register it with
macOS so it appears in Finder, Spotlight, Launchpad, and permission app
pickers, run:

```sh
./scripts/build-app.sh --install --open
```

By default this installs to `~/Applications/Typist.app`. To install somewhere
else, pass `--install-dir /path/to/Applications`.

SwiftPM downloads the pinned whisper.cpp XCFramework while building. On the
first recording attempt, Typist downloads and verifies `ggml-base.en.bin`.
After that, transcription runs locally without sending recordings to a
transcription service.

The build script uses ad-hoc signing by default. Developers with a local
code-signing identity can provide it with:

```sh
CODE_SIGN_IDENTITY="Your Signing Identity" ./scripts/build-app.sh
```

If you keep a personal identity name in `.local-signing-identity`, opt into it
explicitly:

```sh
USE_LOCAL_SIGNING_IDENTITY=1 ./scripts/build-app.sh
```

Accessibility approval can be invalidated when an ad-hoc-signed executable is
rebuilt. A persistent local or Apple Developer signing identity avoids repeated
approval prompts.

Run the storage and cleanup test harness with:

```sh
./scripts/run-tests.sh
```

## Usage

1. Place the cursor in any text field.
2. Double-tap `Fn` and speak.
3. Double-tap `Fn` again.
4. Typist transcribes locally, stores the session, and restores the original
   application before pasting.

If automatic paste is unavailable, the cleaned transcript remains on the
clipboard for manual `Cmd + V`.

To prevent macOS from opening Emoji & Symbols, set **System Settings > Keyboard
> Press Globe/Fn key to > Do Nothing**.

## Local Storage

Typist keeps its data under `~/Library/Application Support/Typist/`:

```text
Models/ggml-base.en.bin
Recordings/YYYY-MM-DD/<session-id>.wav
typist.sqlite
settings.json
```

The `dictation_sessions` SQLite table stores the session ID, timestamp, audio
path, raw transcript, cleaned transcript, engine and model, duration, source
application, paste status, and any error.

Use **Clear History** to permanently delete both database rows and their linked
recording files.

## Privacy

Recordings and transcripts stay on the Mac. Typist contacts the official
whisper.cpp model repository only to download the model when it is missing.
Audio is never stored as a database blob and is not uploaded for transcription.

## Contributing

Contributions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Typist is available under the [MIT License](LICENSE).
