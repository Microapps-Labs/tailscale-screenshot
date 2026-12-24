# Deployment and extension reference

See the [README](../README.md) for a local server example and the Aquifer deployment settings.

## How it works

```mermaid
sequenceDiagram
    actor You
    participant Ext as Browser popup
    participant Srv as Rust server (on your tailnet)
    You->>You: screenshot to clipboard
    You->>Ext: Ctrl+Shift+U
    Ext->>Srv: POST /upload (image bytes)
    Srv->>Srv: save as <id>.png
    Srv-->>Ext: { "url": "http://host.ts.net:7777/s/<id>.png" }
    Ext->>You: write URL to clipboard
    You->>You: paste anywhere
```

The popup reads the clipboard, posts the bytes, gets a URL back, and writes
that URL to the clipboard. The server gives the file a short random id and
serves it from disk with the right `Content-Type`.

## Server

### Release Binary

The tagged-release workflow is configured to produce a Linux arm64 server binary:

```
tailscale-screenshot-linux-arm64
```

On the target Linux arm64 machine:

```
install -m 755 tailscale-screenshot-linux-arm64 ~/.local/bin/tailscale-screenshot
PORT=7777 DATA_DIR=$HOME/.local/share/tailscale-screenshot PASSWORD=change-this \
  ~/.local/bin/tailscale-screenshot
```

The workflow builds for `aarch64-unknown-linux-musl` and checks static linking. This review did not build or run that release target.

## Extension

One MV3 codebase, two browsers. `extension/src/` holds the shared popup;
`manifest.chrome.json` and `manifest.firefox.json` are the per-browser
manifests. The build copies the shared files plus the right manifest into
`extension/build/<browser>/`, and packaging zips that up into
`extension/dist/`.

```
make ext-build            # unpacked dirs in build/ AND packages in dist/:
                          #   dist/tailscale-screenshot.xpi        (firefox)
                          #   dist/tailscale-screenshot-chrome.zip (chrome)
make ext-unpacked         # only the unpacked dirs (fast; skips packaging)
```

You need `node`/`npm` (for `web-ext`, pulled on demand via `npx`).

### Chrome

1. `make ext-build-chrome`  (or `make ext-unpacked-chrome` for just the dir)
2. Go to `chrome://extensions`, flip on Developer mode.
3. Load unpacked, pick `extension/build/chrome`.
4. Pin it from the puzzle-piece menu so the shortcut works without the popup hidden.
5. Open the popup, click the gear, paste your server URL, click off the field.
6. If `Ctrl+Shift+U` collides with something, rebind it at `chrome://extensions/shortcuts`.

### Firefox (Developer Edition)

For day-to-day work, just live-dev it — this launches Firefox Developer
Edition with the extension loaded and reloads on every save:

```
make ext-watch
```

(Override the binary with `FIREFOX_BIN=/path/to/firefox make ext-watch` if it
isn't at `/Applications/Firefox Developer Edition.app`.)

To produce the installable `.xpi`:

```
make ext-build-firefox        # one-off  -> extension/dist/tailscale-screenshot.xpi
make ext-watch-xpi            # rebuild the .xpi on every source change
```

Installing the `.xpi` in Developer Edition:

- **Temporary** (gone on restart, no signing): `about:debugging#/runtime/this-firefox`
  → *Load Temporary Add-on* → pick the `.xpi` (or `extension/build/firefox/manifest.json`).
- **Persistent unsigned install**:
  1. Open Firefox Developer Edition.
  2. Go to `about:config`.
  3. Set `xpinstall.signatures.required` to `false`.
  4. Go to `about:addons`, open the gear menu, choose *Install Add-on From File*,
     and select `tailscale-screenshot.xpi`.

That preference is intentionally available in Firefox Developer Edition,
Firefox Nightly, and unbranded builds. Regular Firefox release builds still
require signed add-ons for persistent installs.

The keyboard shortcut lives at `about:addons` → gear → *Manage Extension
Shortcuts* if `Ctrl+Shift+U` is taken.

### GitHub Release Flow

CI is configured for pushes to `dev` and `main`, and pull requests. It checks:

```
cargo fmt --manifest-path server/Cargo.toml -- --check
cargo clippy --manifest-path server/Cargo.toml --all-targets -- -D warnings
cargo test --manifest-path server/Cargo.toml
cargo build --manifest-path server/Cargo.toml --release --target aarch64-unknown-linux-musl
web-ext lint
make ext-build-firefox
make ext-build-chrome
```

Create a release by pushing a version tag:

```
git tag v0.1.0
git push origin v0.1.0
```

The release workflow publishes:

```
tailscale-screenshot.xpi              # Firefox Developer Edition package
tailscale-screenshot-chrome.zip       # Chrome package
tailscale-screenshot-linux-arm64      # static Linux arm64 server binary
```

Download `tailscale-screenshot.xpi` from the GitHub release, apply the
Developer Edition preference above, and install it from `about:addons`.

## Auth

`POST /upload` requires the password in an `X-Password` header. The password comes from the `PASSWORD`
env var and defaults to the deliberately-insecure `changeme` so it works out of
the box — set `PASSWORD` to something real, especially if the server is exposed
beyond your tailnet.

Set the same password in the extension (gear → Password). Reads (`GET /s/<id>`)
stay public so the URLs you paste remain fetchable by whatever consumes them.

## API

In case you want to script around it:

```
POST /upload                          (requires password)
  X-Password: <password>
  Content-Type: image/{png,jpeg,gif,webp}
  body: raw image bytes (10 MB cap)
  -> 200 { "url": "...", "id": "..." }
  -> 401 if the password is wrong/missing

GET  /s/<id>.<ext>     the image, with the right Content-Type (public)
GET  /healthz          "ok" (public)
```

`curl` example:

```
curl -H 'X-Password: local-example-only' -X POST -H 'Content-Type: image/png' \
     --data-binary @shot.png \
     http://localhost:7777/upload
```

## Config

All optional, all env vars:

| var        | default                                | what it does                              |
|------------|----------------------------------------|-------------------------------------------|
| `PORT`     | `7777`                                 | port to listen on                         |
| `DATA_DIR` | `./screenshots`                        | where files are written                   |
| `PASSWORD` | `changeme`                             | password for `/upload` (`X-Password`)     |
| `BASE_URL` | derived per-request from `Host`/`X-Forwarded-*` | pin the advertised URL instead   |

`BASE_URL` is optional: when unset, each upload response advertises a URL
built from how the request arrived (scheme + host), so links are correct whether
you hit the server over the tailnet (`http://host:7777`) or a public HTTPS proxy
(`https://...`). Set `BASE_URL` only to force one fixed value.

## Layout

```
server/                    Axum HTTP server
extension/
  src/                     shared MV3 popup (html/js/css)
  manifest.chrome.json     chrome manifest
  manifest.firefox.json    firefox manifest (gecko id, min version)
  scripts/                 build / package / dev-run helpers
  build/  dist/            generated (gitignored)
Makefile                   server build and extension wrappers
```

## Things it deliberately doesn't do

No signed URLs, no expiry, no garbage collection, no upload history, no drag
and drop. Auth is a single shared password, not per-user tokens, and reads are
unauthenticated by design. These features are not implemented.
