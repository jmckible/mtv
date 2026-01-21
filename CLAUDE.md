# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Development

```bash
bin/dev                  # Start web server (port 4000) + Solid Queue job worker
bin/rails test           # Run tests
bin/rubocop              # Lint Ruby
npx eslint app/javascript # Lint JavaScript
```

Requires `YOUTUBE_API_KEY` in credentials and `yt-dlp` + `ffmpeg` installed.

## Deployment

Local production deployment via Kamal to `dell.hummingbird-ostrich.ts.net:3300`.

```bash
kamal deploy             # Deploy latest committed code
kamal logs               # Tail production logs (follows forever, use Ctrl+C to stop)
kamal console            # Rails console in production
kamal shell              # Bash shell in container
```

To get a snapshot of recent logs without following:
```bash
ssh dell.hummingbird-ostrich.ts.net "docker logs mtv-web-latest --tail 100"
```

Kamal builds from the current branch's latest commit (uncommitted changes are ignored). Requires local Docker registry running on port 5555.

```bash
# Start registry (if not running)
docker run -d -p 5555:5000 --restart always --name kamal-docker-registry registry:2
```

## Code Style

After editing files, run the appropriate linter:
- Ruby: `bin/rubocop <file>`
- JavaScript: `npx eslint <file>` (auto-fix: `npx eslint --fix <file>`)
- HAML: `bundle exec haml-lint <file>`

### Ruby

- Prefer minimal, prose-like code - reduce visual noise wherever possible
- 2-space indentation
- No frozen string literals required
- Single quotes for non-interpolated strings
- Omit parentheses when unambiguous: `client.playlist youtube_playlist_id`
- `snake_case` for methods/variables, `CamelCase` for classes
- ActiveRecord: prefer range syntax over string substitution (`where(position: (n+1)..)` not `where('position > ?', n)`)
- Align control elements (`=`, `!=`, braces, block params) when consecutive lines share similar patterns

### JavaScript

- 2-space indentation
- Single quotes, no semicolons
- `const` by default, `let` when needed, never `var`
- Arrow functions preferred
- Template literals for interpolation

### HAML

- Single quotes for value strings (double quotes only for interpolation)
- Use underscores for hyphenated attributes (`aria_label:` not `'aria-label':`)
- Prefer array syntax for resource paths (`[:play, @playlist]` not `play_playlist_path(@playlist)`)

### Architecture Preferences

- No service objects pattern - use plain Ruby classes in `app/models/`
- Prefer model methods for domain operations (e.g., `video.process!`)
- Use concerns to organize large models
- Parsers and clients are standalone classes in `app/models/`

## Architecture

MTV is a YouTube playlist player that processes videos server-side to add chyron overlays (artist/title/album text burned into video).

### Video Pipeline

1. **Import** (`Playlist.import_from_youtube` / `playlist.sync`) - Fetches playlist from YouTube API via `YouTube::Client`, parses video titles via `VideoTitleParser` to extract artist/title
2. **Enrich** (`video.enrich!`) - Extracts album/director from YouTube descriptions, falls back to MusicBrainz lookup
3. **Process** (`video.process!`) - Downloads via `yt-dlp` (`YouTube::Stream`), burns chyron overlay with ffmpeg, stores in `public/videos/`
4. **Stream** (`StreamsController`) - Returns processed video or queues processing; pre-fetches next video in playlist

### Player Modes

`player_controller.js` has two playback modes:
- **Desktop**: YouTube iframe API embed
- **Mobile** (auto-detected): Native HTML5 video from processed streams, enables AirPlay

Mobile player polls `/streams/:id/status` while video processes, shows chyron overlay via CSS (in addition to burned-in chyron).

### Title Parsing

`VideoTitleParser` handles formats like:
- `Artist - Song Title`
- `Artist "Song Title" (Official Video)`

Fields support `*_overridden` flags to preserve manual edits during sync.

### Jobs

Solid Queue processes `ProcessVideoJob` and `EnrichVideoMetadataJob`. MusicBrainz jobs are staggered (1 second delay between) for rate limiting.
