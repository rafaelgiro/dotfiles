# Ghostty

Terminal config, replacing the previous wezterm setup.

Ghostty reads `~/.config/ghostty/config` on macOS, and this repo *is* `~/.config`,
so these files are live — no symlinking step.

## Prerequisites

**Mononoki Nerd Font Mono** must be installed, or the `font-family` lines fall back
to the default face:

```sh
brew install --cask font-mononoki-nerd-font
```

## Theme

Horizon-style palette (`#1c1e26` background, `#e95678` accent), defined inline in
`config` — no external theme file.

## Cursor shader

`config` sets `custom-shader = shaders/cursor_warp.glsl`. The path is relative to
the config file, so it resolves on any machine that clones this repo.

To switch effects, point `custom-shader` at any other file in `shaders/`
(`cursor_tail`, `cursor_sweep`, `ripple_cursor`, `sonic_boom_cursor`, …).
Setting `custom-shader-animation = always` keeps the shader running even when the
terminal is idle.

### Shader provenance

`shaders/` is **vendored** from
[sahaj-b/ghostty-cursor-shaders](https://github.com/sahaj-b/ghostty-cursor-shaders),
pinned at commit `0a274be` (2026-06-16), MIT licensed — see `shaders/LICENSE`.

It is vendored rather than tracked as a submodule because two shaders carry local
modifications, which a submodule could not preserve:

- `cursor_warp.glsl` — punch-hole uses `antialising(sdfCurrentCursor, BLUR)`
  instead of a hard `step()`, smoothing the cursor edge.
- `cursor_sweep.glsl` — the same fix, single-argument form.

Those two changes are recorded in `shaders/local-changes.patch`.

To pull upstream updates:

```sh
git clone https://github.com/sahaj-b/ghostty-cursor-shaders /tmp/ghostty-shaders
cp /tmp/ghostty-shaders/*.glsl shaders/
cd shaders && git apply local-changes.patch   # re-apply the antialiasing tweaks
```

Re-run the patch check afterwards — if upstream adopts the antialiasing fix
itself, the patch will no longer apply and can be dropped.
