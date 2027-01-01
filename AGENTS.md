# tailscale-screenshot

Run checks and builds on an owner-controlled Linux host. Install stable Rust with rustup, rustfmt and clippy, plus Node.js 22 or newer and npm.

## Verify locally

    cargo fmt --manifest-path server/Cargo.toml -- --check
    cargo clippy --locked --manifest-path server/Cargo.toml --all-targets -- -D warnings
    cargo test --locked --manifest-path server/Cargo.toml
    make ext-build
    npx --yes web-ext lint --source-dir extension/build/firefox
    test -s extension/dist/tailscale-screenshot.xpi
    test -s extension/dist/tailscale-screenshot-chrome.zip

Cargo currently discovers no tests. Smoke-test browser capture and upload locally before changes to that path.

## Release from the host

Build from a clean checkout of the intended release commit. Install the Rust aarch64-unknown-linux-musl target, rust-lld, file and binutils (readelf). The following build and inspection steps do not tag, publish or deploy:

    make release
    mkdir -p release
    install -m 755 server/target/aquifer-release/tailscale-screenshot release/tailscale-screenshot-linux-arm64
    file release/tailscale-screenshot-linux-arm64
    readelf -h release/tailscale-screenshot-linux-arm64
    readelf -l release/tailscale-screenshot-linux-arm64

Require an AArch64 static ELF with no INTERP segment. Run the extension checks above to produce both browser archives. The archives built by make are unsigned, as before; do not treat them as Mozilla-signed or Chrome Web Store packages. Browser-store distribution is a separate owner-authorized signing and submission step.

Only for an approved release: authenticate gh as an authorized maintainer of Microapps-Labs/tailscale-screenshot. Create an annotated vX.Y.Z tag at the verified commit (use a signed tag if required by repository policy), push just that tag, then upload the checked assets. Set TAG to the approved tag, and confirm the remote tag points at the commit just built:

    git push origin "refs/tags/$TAG"
    gh release create "$TAG" --repo Microapps-Labs/tailscale-screenshot --verify-tag --title "$TAG" --generate-notes release/tailscale-screenshot-linux-arm64 extension/dist/tailscale-screenshot.xpi extension/dist/tailscale-screenshot-chrome.zip

Aquifer deployment is separate; follow the README and use the staged server binary from make release. Do not build on the VM.
