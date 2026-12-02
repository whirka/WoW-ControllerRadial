# Controller Radial

Radial rings for a gamepad in World of Warcraft, with the game's Gamepad UI left on.
A ring opens from a slot of the game's crossbar. Aim the right stick at a slot and let go to use it.
Fill rings by dragging spells, macros, items or mounts into `/radial edit`, which is also under Options > AddOns > Controller Radial.

## Layout

| Path | What |
| --- | --- |
| `ControllerRadial.toc`, `*.lua`, `Bindings.xml` | The addon (what ships) |
| `.pkgmeta` | BigWigs packager settings (what's left out of the zip, changelog) |
| `.github/workflows/release.yml` | Builds and uploads a release when a `v*` tag is pushed |
| `scripts/build.ps1` | Builds the same zip locally |
| `scripts/check.ps1`, `.luacheckrc` | Lint (luacheck) |
| `scripts/test.ps1`, `spec/`, `.busted` | Unit tests (busted, through WSL) |
| `CHANGELOG.md` | Release notes shown on CurseForge |
| `RELEASING.md` | How to release |
| `CLAUDE.md` | Notes for Claude Code: how the game behaves, and the rules that follow |
| `docs/`, `media/` | CurseForge project page text and logo |

## Developing

Build and copy straight into the game:

```powershell
.\scripts\build.ps1 -InstallTo "<game folder>\Interface\AddOns"
```

Then `/reload` in game.

Lint before building (needs [luacheck](https://github.com/lunarmodules/luacheck/releases) on the PATH):

```powershell
.\scripts\check.ps1
```

Settings are in `.luacheckrc`. When the addon starts using a new game function, add it to `read_globals` there. Releases run the same check and stop on any warning.

Unit tests (`spec/`) cover the logic that doesn't need the game: slot angles, picking the slot the stick points at, `/radial place` combos, item IDs, and the ring's secure fire snippet (run with stand-ins for the stick). They run with [busted](https://lunarmodules.github.io/busted/) under Lua 5.1, through WSL. One-time setup in the Ubuntu terminal:

```
sudo apt install lua5.1 luarocks
sudo luarocks install busted
```

Then:

```powershell
.\scripts\test.ps1
```

Releases run the tests too. Logic that's testable outside the game goes in `Util.lua`, which uses no game API.

## Releasing to CurseForge

Push a version tag (`git tag v0.4.2`, then `git push origin v0.4.2`). GitHub Actions lints, tests, builds and uploads it.
The full process, versioning, and what to do when a release fails are in [RELEASING.md](RELEASING.md).
