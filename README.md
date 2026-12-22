# MTV

> **Decommissioned 2026-12-22.** Not deployed anywhere; the checkout is in `~/archive/mtv`.
> Data snapshots and restore steps: `docs/decommissioned.md` in jmckible/drivetrain.

YouTube playlist player with mobile AirPlay support.

## Features

- Import YouTube playlists
- Metadata enrichment (album/director from YouTube descriptions + MusicBrainz)
- Server-side video processing with burned-in chyron overlay
- Mobile native player with AirPlay support
- Background job processing

## Requirements

- Ruby 3.x
- Rails 8
- SQLite
- ffmpeg

## Setup

    bundle install
    bin/rails db:migrate

## Development

Use tmux for a persistent dev server:

    # Start a named session
    tmux new -s mtv

    # Run the dev server (includes web + job worker)
    bin/dev

    # Detach (server keeps running): Ctrl-b, then d

    # Reattach later
    tmux attach -t mtv

Key tmux commands (prefix: Ctrl-b):
- `d` - detach
- `[` - scroll mode (q to exit)
- `c` - new window
- `n`/`p` - next/previous window

## Environment

Requires `YOUTUBE_API_KEY` for playlist import.
