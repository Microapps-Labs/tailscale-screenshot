# Local upload capture

Recorded on 23 October 2026 from the cleanup checkout. The commit containing these files identifies the reviewed source. Rust 1.96.0 on Linux aarch64 built the locked server.

```sh
cargo test --locked --manifest-path server/Cargo.toml
cargo build --locked --manifest-path server/Cargo.toml
make ext-unpacked
```

The test command reported zero tests. The extension build only assembled unpacked directories.

`example.png` is fictional content created for this check. A temporary server used a separate data directory, a fixture password, an explicit loopback BASE_URL and a free port. The check requested health, rejected an upload without a password, accepted the same PNG with the password, fetched the returned URL without authentication, and compared its bytes and Content-Type with the input.

`output.txt` is actual check output. `upload.png` combines that transcript with the actual image bytes returned by the server. The server stopped after the check. No Tailscale lookup was needed because BASE_URL was explicit. No real screenshot, clipboard, account, service installation or remote deployment was used.

The root README reproduces the same HTTP workflow with port 7777 and the included fixture. The server binds all interfaces; this was a brief synthetic local check, not deployment qualification.
