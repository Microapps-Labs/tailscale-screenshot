# tailscale-screenshot

A Rust image-upload server and browser popup that turn a clipboard image into a shareable URL. You host the server; the extension reads the image, uploads it and copies the returned URL.

![Actual local HTTP upload checks and the fictional image returned by the server](docs/demo/upload.png)

The capture uses a disposable local server. It verifies password rejection, upload and byte-identical image readback, not a browser clipboard or tailnet connection. [Reproduce the check](docs/demo/README.md).

## Run a local server

Use Rust with Cargo:

```sh
git clone https://github.com/Microapps-Labs/tailscale-screenshot.git
cd tailscale-screenshot
cargo build --locked --manifest-path server/Cargo.toml
PORT=7777 DATA_DIR=./demo-images BASE_URL=http://localhost:7777 \
  PASSWORD=local-example-only server/target/debug/tailscale-screenshot
```

This example password is for a local check. The server binds to all network interfaces on the selected port. Use a private test machine or restrict network access when trying it.

In another terminal, upload a non-sensitive PNG:

```sh
curl --fail -H 'X-Password: local-example-only' \
  -H 'Content-Type: image/png' --data-binary @docs/demo/example.png \
  http://localhost:7777/upload
```

Open the `url` in the JSON response. Tailscale and a service manager are not required for this local check.

## Deploy

Deploys go through the Aquifer MCP server as app `tailscale-screenshot`. Build
with `make release` (Linux arm64, static musl), then follow Aquifer's `guide`.
Never build on the VM.

| Setting | Value |
| --- | --- |
| Release folder | `server/target/aquifer-release` |
| Start file | `tailscale-screenshot` at the release root |
| Health endpoint | `/healthz`. The live Aquifer health path is unset and currently probes `/`. |
| Port | `7777` |
| Required secret | `PASSWORD` |

## Load the extension

```sh
make ext-unpacked
```

This assembles Chrome and Firefox directories without packaging or installing them.

For Chrome, open `chrome://extensions`, enable **Developer mode**, select **Load unpacked**, and choose `extension/build/chrome`. In the popup settings, enter your server URL and its password. Then copy an image and use the popup or the configured `Ctrl+Shift+U` shortcut. Clipboard access and shortcut availability depend on the browser and permissions; those paths were not tested here.

For Firefox and packaged-extension workflows, see the [reference](docs/reference.md#extension).

## Access and storage

- `POST /upload` requires the shared `X-Password` header. It accepts PNG, JPEG, GIF and WebP content types with a 10 MiB body limit. The server selects the extension from the header; it does not verify or re-encode image contents.
- `GET /s/<id>.<ext>` is public to anyone who can reach the server and has the URL. It does not require the upload password.
- Files remain on disk until you remove them. There is no expiry, per-user access control or automatic cleanup.
- The server provides HTTP. Use an appropriately configured proxy for external HTTPS. A password alone is not a public-deployment security assessment.

| Setting | Default | Purpose |
| --- | --- | --- |
| `PORT` | `7777` | Listening port |
| `DATA_DIR` | `./screenshots` | Image directory |
| `PASSWORD` | `changeme` | Shared upload password; replace it |
| `BASE_URL` | Request headers | Advertised URL prefix; set explicitly when needed |

Without `BASE_URL`, the server uses Host and forwarded headers to build returned links. Configure trusted proxy behavior for your deployment. CORS response headers permit any origin.

## Checks and deployment

The locked Rust build and local HTTP round trip passed on Linux aarch64. `cargo test` passed but contains no tests, so it is not behavioral coverage. Both unpacked extension directories assembled. No installed extension, clipboard, browser signing, release binary, system service, tailnet or remote deployment was qualified.

See the [reference](docs/reference.md) for server configuration, browser setup and tagged release artifacts.

No standalone license file or package license declaration is present in this checkout. Confirm the intended license before redistribution.
