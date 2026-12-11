<h1 align="center">ani-subdub</h1>

<p align="center">
  <b>Dubbed episode. Full English subtitles. One mpv window.</b><br>
  A tiny companion for <a href="https://github.com/pystardust/ani-cli">ani-cli</a> that streams the dub release with the subtitles of the sub release.
</p>

<p align="center">
  <img alt="License: GPL-3.0" src="https://img.shields.io/badge/license-GPL--3.0-blue">
  <img alt="POSIX sh" src="https://img.shields.io/badge/shell-POSIX%20sh-4EAA25">
  <img alt="Player: mpv" src="https://img.shields.io/badge/player-mpv-691F69">
</p>

---

## why this?

Why not? It uses ani-cli under the hood. Dub releases usually come without the full
English subtitles (signs, songs, the original translation), and sub releases only carry
Japanese audio. `ani-subdub` plays the dub and adds the sub release's subtitles:

| From the **dub** release | From the **sub** release |
| ------------------------ | ------------------------ |
| video (in the quality you choose) | English subtitles |
| English audio | |

The picture and the voices come from the same release, so the dub is always in sync.
Only the subtitle file is downloaded (a few dozen KB); the video is streamed.

## Features

- **Lip sync is never off.** The dub's own video and audio are played together.
- **Subtitles from any host.** The subtitle file is fetched with the headers of the
  sub release's host, so it doesn't matter that mpv can send only one referer/origin.
  Its real format (ASS, VTT, SRT) is detected from the content, not the disguised
  file name.
- **Fake dub detection.** Some servers return the original-audio stream under "dub".
  Those streams are skipped.
- **Automatic subtitle sync.** The sub and dub releases are not always the same cut:
  a dub can start with a logo or have a few seconds added here and there. With ffmpeg
  installed, the offset is measured while you watch and the subtitles are shifted as
  it changes (see [Subtitle sync](#subtitle-sync)). Without ffmpeg you get a warning
  when the lengths differ. You can always fine-tune with `-d <seconds>` or `z` / `Z` in mpv.
- **The added subtitles are selected by default**, even when your `mpv.conf` sets `slang`.
- **Shares ani-cli's history**, so `ani-cli -c` keeps working.
- If an episode has no dub, the sub version is played with its own subtitles, and you
  get a warning.
- The fzf, rofi and dmenu menus, episode ranges and the next/previous/replay loop work as in ani-cli.

## Requirements

- [ani-cli](https://github.com/pystardust/ani-cli) (tested with 5.2.1)
- [mpv](https://mpv.io) (tested with 0.42)
- `curl`, `sed`, `grep`, `awk`, and `fzf` (or `rofi` / `dmenu`)
- optional: [ffmpeg](https://ffmpeg.org) for the automatic subtitle sync

## Installation

Install [ani-cli](https://github.com/pystardust/ani-cli#install) first, then:

```sh
curl -fsSL https://raw.githubusercontent.com/nazwasadfh/ani-subdub/main/install.sh | sh
```

No clone is needed. The installer:

1. stops with an error if ani-cli is not installed,
2. updates ani-cli with `sudo ani-cli -U`,
3. downloads `ani-subdub` into `/usr/local/bin`,
4. creates the **`anime`** shortcut, so you can just type `anime frieren`,
5. checks that your ani-cli version is compatible.

For installing ani-subdub itself, `sudo` is used only if you can't write to the target directory.
To install it somewhere else, e.g. into your home directory:

```sh
curl -fsSL https://raw.githubusercontent.com/nazwasadfh/ani-subdub/main/install.sh | BIN_DIR="$HOME/.local/bin" sh
```

The ani-cli update still uses `sudo`. To skip it (and install without root at all), add
`--skip-ani-cli-update`:

```sh
curl -fsSL https://raw.githubusercontent.com/nazwasadfh/ani-subdub/main/install.sh | BIN_DIR="$HOME/.local/bin" sh -s -- --skip-ani-cli-update
```

The installer never overwrites an existing `anime` command that isn't ani-subdub.

### Updating

```sh
anime -U
```

This runs `sudo ani-cli -U`, updates ani-subdub, then runs the compatibility check.

### Uninstalling

```sh
curl -fsSL https://raw.githubusercontent.com/nazwasadfh/ani-subdub/main/install.sh | sh -s -- --uninstall
```

This removes `ani-subdub` and the `anime` shortcut. ani-cli is left untouched.

> **Arch / AUR / distro packages:** if ani-cli comes from your package manager,
> `ani-cli -U` patches the packaged file in place. Your next system upgrade replaces
> it with the packaged version again. This is harmless, but `pacman -Qkk` will list
> the file as modified until then.

## Usage

`anime` and `ani-subdub` are the same command.

```sh
anime frieren                             # search, pick a show and an episode
anime frieren -e 1                        # straight to episode 1
anime -S 1 -e 2-3 frieren                 # first search result, episodes 2 to 3
anime -s HD-1 -q 720p blue lock -e 5      # preferred server and quality
anime -d 0.4 frieren -e 1                 # show the subtitles 0.4 s later
anime --debug -S 1 frieren -e 1           # print the chosen links and subtitle offsets, play nothing
```

| Option | Description |
| ------ | ----------- |
| `-e`, `--episode`, `-r`, `--range` | Episode, range (`5-8`), list (`"5 6"`) or `-1` for the latest |
| `-S`, `--select-nth <n>` | Take the n-th search result |
| `-q`, `--quality <q>` | `best` (default), `worst`, `1080p`, `720p`, ... |
| `-s`, `--server <name>` | Preferred server (`HD-1`, `VidPlay`, ...) |
| `-d`, `--sub-delay <sec>` | Shift the subtitles (negative values are allowed) |
| `--no-subs` | Don't load subtitles |
| `--no-sync` | Don't measure and correct the subtitle offset |
| `--no-detach` | Keep mpv in the foreground |
| `--no-history` | Don't write to ani-cli's history |
| `--rofi`, `--dmenu` | Use another menu instead of fzf |
| `--debug` | Show the chosen links and the measured subtitle offsets instead of playing |
| `--check` | Check compatibility with the installed ani-cli and exit |
| `-U`, `--update` | Update ani-cli and ani-subdub |
| `-V`, `--version` | Show the ani-subdub and ani-cli versions |

Environment variables: `ANI_CLI_PATH` (where ani-cli lives), plus ani-cli's own
`ANI_CLI_PLAYER_FLAGS`, `ANI_CLI_QUALITY`, `ANI_CLI_MENU`, `ANI_CLI_MENU_FLAGS`
and `ANI_CLI_HIST_DIR`.

## How it works

`ani-subdub` has no scraper of its own. At startup it loads the function definitions
from your installed `ani-cli` (the section from `# UI` to `# PLAYING`). When ani-cli
fixes its scraper, this tool gets the fix with the next ani-cli update.

```
miruro_media <ep> dub  ──►  video + audio ──────────────────────────┐
                                                                     ├──►  mpv --sub-file=<subs> <dub video>
miruro_media <ep> sub  ──►  subtitles ──► curl (sub host headers) ──┘
```

1. The dub streams are ranked by `-s` and `-q`, and the best one is played as it is.
2. The subtitles are taken from a sub stream, preferably on the same server as the dub
   (more likely the same cut). They are downloaded with that stream's referer/origin,
   which the hosts check, and saved in `~/.cache/ani-subdub` (deleted after a day).
3. A small Lua script selects the added subtitles and applies the measured offsets.

### Subtitle sync

The subtitles are timed for the sub release. That is not enough when the dub release
is a different cut. For example, a dub may begin with an 8-second logo and gain 2 more
seconds at a few scene changes, ending 15 seconds longer than the sub.

The music and sound effects are the same in both versions. With ffmpeg installed,
ani-subdub compares the loudness of the original audio with the dub's every two
minutes and finds the shift where they match. A shift is used only when two separate
measures (loudness and its rises) agree. Where the shift changes, the change is
narrowed down to about 20 seconds. The Lua script then sets mpv's subtitle delay as
the episode plays.

- If the lengths already differ, the offset at the start is measured before mpv
  starts (a few seconds longer startup). The rest is measured in the background.
- If the lengths match, the start, middle and end are checked, and that is all.
- Your own `-d` and `z` / `Z` adjustments are kept on top.
- `--debug` prints the measured offsets. `--no-sync` turns this off.

### Compatibility check

ani-cli's internals are not a stable API. Before it loads anything from ani-cli,
`ani-subdub` checks every part it relies on: the section markers, the function names,
the fields of the link lines (`quality server >video|referer|origin|hls|audio|subs`),
and a few more. If any of them changed after an
ani-cli update, it stops and tells you exactly what:

```
The installed ani-cli (5.3.0, /usr/bin/ani-cli) is not compatible with ani-subdub 0.5.0.
ani-cli changed its internals. What no longer matches:
  - [func] miruro_episodes()
  - [format] link line: <quality> <server> >video|referer|origin|hls|audio|subs (2/2)

Wait for an ani-subdub update that supports this ani-cli version, then run:
  ani-subdub -U
```

This prevents silent misbehaviour, such as wrong headers or missing subtitles.
Run `anime --check` at any time to verify your setup. `anime -U` works even when
the check fails.

## Limitations

- The picture is the dub release's. If it is a lower quality or a cropped encode,
  that is what you see.
- The Japanese audio is not loaded. Use `ani-cli` for the sub version.
- If the sub release has its subtitles burned into the video (no separate file),
  the dub's own subtitles are used if it has any, else none, with a warning.
- The subtitle sync corrects the change points to within about 20 seconds, so for a
  few seconds around a change the subtitles can still be off. It also downloads extra
  stream data in the background.
- It depends on ani-cli's internal layout. If a future version changes it, the
  compatibility check stops it with a clear message until ani-subdub is updated.

## Credits

All the scraping is done by [ani-cli](https://github.com/pystardust/ani-cli) and its
contributors. This project is not affiliated with ani-cli.

## License

[GPL-3.0-or-later](LICENSE), the same license as ani-cli.
