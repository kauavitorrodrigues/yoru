# Voice dictation

Yoru can show a live speech-to-text preview while you record, backed by [yoru-speech](https://github.com/kauavitorrodrigues/yoru-speech), a separate offline dictation daemon. The integration is optional and off by default. Back to the [documentation index](../README.md).

## What you see

- **Top bar:** while recording, the clock crossfades into a waveform indicator that follows your microphone, and a floating pill under the bar shows the live transcript (at most three lines, rolling back only the last few uncertain words as the daemon revises them). The pill only appears once there is real text.
- **Dynamic Island:** while recording the Island takes over with the waveform and, when `modules.island.showTranscript` is on, the live text next to it. See [Island](island.md).
- Whisper sometimes "hears" bracketed or parenthesized non-speech such as `[BLANK_AUDIO]` or `(music playing)` on quiet audio; Yoru strips those from the preview.
- The indicator stays in a "processing" state between the end of recording and the end of transcription, so it does not drop back to idle mid-transcription.

## Zero footprint when off

With `modules.speech.enabled` at `false` (the default) there is no IPC connection to the daemon and no transcript pill: both the daemon bridge (`SpeechController`) and the transcript pill are only created behind the flag. (The waveform indicator itself is always mounted in the top bar, because the clock and the indicator crossfade, but it sits invisible and idle with no daemon connected.)

## Enable it

1. Install and run `yoru-speech` separately (see its own repo for setup; model selection, language and everything else about transcription lives in *its* config, not Yoru's).
2. Turn it on in Settings > Voice dictation, or add a `speech` block under `modules` in `~/.config/yoru/settings.json`:

   ```json
   "modules": {
       "speech": {
           "enabled": true,
           "socketPath": ""
       }
   }
   ```

   - `enabled`: turns the whole integration on or off.
   - `socketPath`: path to the daemon's IPC socket. Leave empty to auto-detect `$XDG_RUNTIME_DIR/yoru-speech.sock`; only set it if you configured `yoru-speech` with a custom path.

Yoru connects to the socket, sends a `subscribe_events` request and reconnects every 2 seconds if the daemon is not there yet. Settings > Voice dictation edits the same keys and also has the `modules.island.showTranscript` switch.

## Microphone waveform config

The microphone waveform runs `cava` against your default input, using `~/.config/cava/configs/mic.conf` with an `@SOURCE@` placeholder that Yoru replaces with the output of `pactl get-default-source` at the start of each recording. `install.sh` (and `update.sh`) install this file from `.config/cava/mic.conf` in the repository; a different file already there is saved once as `mic.conf.bak`. To tune it, edit the repository copy and re-run `./update.sh --force`, or edit the installed file directly. The indicator samples every third bar of the first 50 (17 bars) and expects raw ASCII output, so keep these lines:

```ini
[general]
bars = 50

[input]
method = pipewire
source = @SOURCE@

[output]
method = raw
data_format = ascii
```

`pactl` comes with `pipewire-pulse`. Dictation has no Yoru IPC target, and Yoru never starts or stops a recording; it only reacts to the daemon's events.

## Tips

- Dictation is the largest optional memory consumer on small machines: prefer a `tiny` or `base` model and on-demand loading, see [system-level safety nets](../configuration.md#system-level-safety-nets).
- If the pill never shows text, check that `yoru-speech` is running and that its socket is at the path Yoru resolves.
