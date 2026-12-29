# Instagram Desktop

A native Qt 6 Quick (QML + C++) Linux desktop client for Instagram built on top of the forked [`supreme-gg-gg/instagram-cli`](https://github.com/supreme-gg-gg/instagram-cli) TypeScript backend.

> Unofficial project — not affiliated with, authorized, or endorsed by Instagram or Meta. Use at your own risk.

## Architecture

- **Frontend (`desktop/`)**: C++17 + Qt 6 Quick / QML featuring a warm charcoal & terracotta palette, floating pill navigation, blurred atmospheric hero backdrops, vertical-bar section headers, live Omarchy theme & Hyprland rounding support, RTL mirroring, and offscreen test/screenshot support.
- **Backend (`source/rpc-server.ts`, `dist/rpc-server.js`)**: Line-delimited JSON-RPC 2.0 sidecar over stdio wrapping `InstagramClient` (Bloks CAA login, HTTP/2 TLS 1.3 transport, `instagram_mqtt` realtime) with an interactive `--mock` demo mode.
- **Android 460.0.0.45.74 baseline (via REA static inspection of the APKM)**:
  - `APP_VERSION`: `460.0.0.45.74`
  - `APP_VERSION_CODE`: `386614042`
  - `BLOKS_VERSION_ID`: `0f17aad0ab9ebf2e5ec66e1c2c92a45cf3966d5604cf15636c0826d23c1b500f`
  - `X-IG-Capabilities`: `3brTv10i`
  - Verified DM edit endpoint: `direct_v2/threads/%s/items/%s/edit/`

## Phase 1 Features

- **Auth**: Automatic session restore, credential login (CAA Bloks), 2FA / SMS / backup code flow, and built-in Demo Mode (`--mock`).
- **Feed**: Hero showcase banner, filter pills (`All`, `Photos`, `Videos`, `Saved`), Stories tray, post cards, carousels, double-click heart pop, like/unlike, save/unsave, comments sheet, and pagination.
- **Stories**: Stories grid and immersive story viewer overlay with keyboard navigation.
- **Direct Messages**: Two-pane inbox, user search, live MQTT status, replies, reactions, editing, unsending, and inline media/shared-post previews.
- **Profile & Saved**: Hero profile card, follow/unfollow toggle, 3-column post grid, saved posts tab, and post detail modal.

## Keyboard Shortcuts

| Key       | Action                                                     |
| --------- | ---------------------------------------------------------- |
| `1`–`5`   | Switch between Feed, Stories, Messages, Profile, and Saved |
| `R`       | Refresh current data                                       |
| `←` / `→` | Previous / next story in Story Viewer                      |
| `?`       | Show or hide shortcuts overlay                             |
| `Esc`     | Close overlay or cancel reply/edit                         |
| `Q`       | Quit                                                       |

## Build & Test

```bash
# Build the TypeScript JSON-RPC sidecar
npm ci && npm run build

# Build and test the native Qt 6 Quick desktop app
cd desktop
./bin/build
./bin/test

# Install locally into ~/.local (launcher entry + icon)
cmake --install build --prefix ~/.local
```
