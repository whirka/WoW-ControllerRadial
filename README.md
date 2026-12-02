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
| `CHANGELOG.md` | Release notes shown on CurseForge |

## Developing

Build and copy straight into the game:

```powershell
.\scripts\build.ps1 -InstallTo "I:\World of Warcraft\_forever_\Interface\AddOns"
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

Releases run the tests too. Logic that's testable outside the game goes in `Util.lua`, which uses no game API. The TOC's `@project-version@` becomes the git version in the build.

## Releasing to CurseForge

One-time setup:

1. The CurseForge project's ID is in the TOC (`## X-Curse-Project-ID: 1847184`).
2. Push this repository to GitHub.
3. Create a CurseForge API token (https://authors.curseforge.com/account/api-tokens) and add it as the repository secret `CFAPIKey`.

Each release:

1. Add the notes to `CHANGELOG.md` and commit.
2. Tag and push the tag:
   ```
   git tag v0.4.1
   git push origin v0.4.1
   ```
   The workflow builds `ControllerRadial-v0.4.1.zip`, uploads it to CurseForge, and attaches it to a GitHub release.
   Tags like `v0.5.0-beta1` go up as beta and `-alpha` tags as alpha.

Without GitHub, `.\scripts\build.ps1` makes the same zip in `.release\`, which can be uploaded by hand on the project's Files page.
