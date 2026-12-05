<h1 align="center">ani-subdub</h1>

<p align="center">
  <b>Subbed video. Dubbed audio. One mpv window.</b><br>
  A tiny companion for <a href="https://github.com/pystardust/ani-cli">ani-cli</a> that streams the video and subtitles of the sub release together with the audio of the dub.
</p>

<p align="center">
  <img alt="License: GPL-3.0" src="https://img.shields.io/badge/license-GPL--3.0-blue">
  <img alt="POSIX sh" src="https://img.shields.io/badge/shell-POSIX%20sh-4EAA25">
  <img alt="Player: mpv" src="https://img.shields.io/badge/player-mpv-691F69">
</p>

---

## Why

Dub releases are often re-encoded, cropped or come without the full English subtitles,
and sub releases only carry Japanese audio. `ani-subdub` takes the best of both:

| From the **sub** release | From the **dub** release |
| ------------------------ | ------------------------ |
| video (in the quality you choose) | English audio |
| English subtitles | |

Nothing is downloaded. mpv streams everything, and both audio tracks remain
in the track menu, so you can switch back to Japanese at any time (`#` in mpv).

## Features

- **Streaming only.** No temporary files and no ffmpeg remuxing.
- **Smart dub matching.** It prefers the same server as the sub stream, then the same
  referer/origin, and among those the lightest stream, because only its audio is used.
- **Fake dub detection.** Some servers return the original-audio stream under "dub".
  Those streams are skipped.
- **Sync warning.** If the sub and dub streams differ in length, you get a warning.
  Fix the offset with `-a <seconds>` or live in mpv with `ctrl++` / `ctrl+-`.
- **Dub audio is selected by default**, even when your `mpv.conf` sets `alang=jpn`.
- **Shares ani-cli's history**, so `ani-cli -c` keeps working.
- **Graceful fallback.** Episodes without a dub play the plain sub version.
- The fzf, rofi and dmenu menus, episode ranges and the next/previous/replay loop work as in ani-cli.

## Requirements

- [ani-cli](https://github.com/pystardust/ani-cli) (tested with 5.2.1)
- [mpv](https://mpv.io) (tested with 0.42)
- `curl`, `sed`, `grep`, `awk`, and `fzf` (or `rofi` / `dmenu`)

## Installation

```sh
git clone https://github.com/<you>/ani-subdub.git
cd ani-subdub
ln -s "$PWD/ani-subdub" ~/.local/bin/ani-subdub
```

## Usage

```sh
ani-subdub frieren                         # search, pick a show and an episode
ani-subdub frieren -e 1                    # straight to episode 1
ani-subdub -S 1 -e 2-3 frieren             # first search result, episodes 2 to 3
ani-subdub -s HD-1 -q 720p blue lock -e 5  # preferred server and quality
ani-subdub -a 0.4 frieren -e 1             # shift the dub audio by 0.4 s
ani-subdub --debug -S 1 frieren -e 1       # print the chosen links, play nothing
```

| Option | Description |
| ------ | ----------- |
| `-e`, `--episode`, `-r`, `--range` | Episode, range (`5-8`), list (`"5 6"`) or `-1` for the latest |
| `-S`, `--select-nth <n>` | Take the n-th search result |
| `-q`, `--quality <q>` | `best` (default), `worst`, `1080p`, `720p`, ... |
| `-s`, `--server <name>` | Preferred server for the sub stream (`HD-1`, `VidPlay`, ...) |
| `-a`, `--audio-delay <sec>` | Shift the dub audio (negative values are allowed) |
| `--no-subs` | Don't load subtitles |
| `--no-detach` | Keep mpv in the foreground |
| `--no-history` | Don't write to ani-cli's history |
| `--rofi`, `--dmenu` | Use another menu instead of fzf |
| `--debug` | Show the chosen links instead of playing |

Environment variables: `ANI_CLI_PATH` (where ani-cli lives), plus ani-cli's own
`ANI_CLI_PLAYER_FLAGS`, `ANI_CLI_QUALITY`, `ANI_CLI_MENU`, `ANI_CLI_MENU_FLAGS`
and `ANI_CLI_HIST_DIR`.

## How it works

`ani-subdub` has no scraper of its own. At startup it loads the function definitions
from your installed `ani-cli` (the section from `# UI` to `# PLAYING`). When ani-cli
fixes its scraper, this tool gets the fix with the next ani-cli update.

```
miruro_media <ep> sub  ──►  video + subtitles ─┐
                                               ├──►  mpv --audio-file=<dub> --sub-file=<subs> <video>
miruro_media <ep> dub  ──►  audio only ────────┘
```

mpv sends one referer and origin for every file it opens. That is why the dub
stream is taken from the same host as the sub stream whenever possible.

## Limitations

- If the dub is only available as a full video stream, mpv also downloads its video
  segments (it uses only the audio). The lowest dub quality is used to keep this small.
- If the sub and dub streams sit on hosts that need different referers, the dub audio
  may fail to load. `ani-subdub` warns you, and `-s <server>` lets you choose another server.
- It depends on ani-cli's internal layout. If a future version changes it, you get
  a clear error message instead of a silent failure.

## Credits

All the scraping is done by [ani-cli](https://github.com/pystardust/ani-cli) and its
contributors. This project is not affiliated with ani-cli.

## License

[GPL-3.0-or-later](LICENSE), the same license as ani-cli.
