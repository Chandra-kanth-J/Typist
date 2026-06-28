# Typist

Typist is an open-source macOS dictation app. Double-tap `Fn`, speak, then
double-tap `Fn` again. Typist transcribes the recording with Apple Speech,
copies it to the clipboard, and attempts to paste it into the text field that
was active when recording began.

## Features

- Compact floating recorder with live microphone levels
- Double-tap `Fn` to start and stop recording
- Apple Speech transcription
- Automatic paste with clipboard fallback
- Local transcript history
- No analytics or cloud sync

## Requirements

- macOS 13 or later
- Apple Silicon or Intel Mac with Swift 5.9 or later
- Microphone, Speech Recognition, and Accessibility permissions

## Build

```sh
git clone https://github.com/Chandra-kanth-J/Typist.git
cd typist
./scripts/build-app.sh
open .build/app/Typist.app
```

The build script uses ad-hoc signing by default. Developers who have a local
code-signing identity can provide it with:

```sh
CODE_SIGN_IDENTITY="Your Signing Identity" ./scripts/build-app.sh
```

Accessibility approval can be invalidated when an ad-hoc-signed executable is
rebuilt. A persistent local or Apple Developer signing identity avoids repeated
approval prompts.

## Usage

1. Place the cursor in any text field.
2. Double-tap `Fn` and speak.
3. Double-tap `Fn` again.
4. Typist restores the original application and pastes the transcript.

If automatic paste is unavailable, the transcript remains on the clipboard for
manual `Cmd + V`.

To prevent macOS from opening Emoji & Symbols, set **System Settings > Keyboard
> Press Globe/Fn key to > Do Nothing**.

## Privacy

Typist uses Apple's Speech framework. Audio is used for transcription and then
deleted. Transcript history is stored locally only when history is enabled.

## Contributing

Contributions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Typist is available under the [MIT License](LICENSE).
