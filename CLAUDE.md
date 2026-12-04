# Controller Radial

A WoW addon: radial rings of actions for gamepad players, opened from a slot of the game's crossbar and aimed with the right stick. Author name: Whirka.

- **Client:** "WoW Forever", interface `16001`, Lua 5.1. Its API is mostly retail's, but not all; check before assuming a retail function exists.
- **The player's setup:** PlayStation controller, **Gamepad UI on**, Blizzard's crossbar. The user has decided against ConsolePort and against turning the Gamepad UI off. Don't suggest either.

## Files

| File | What |
| --- | --- |
| `ControllerRadial.toc` | Load order: Config, Util, Core, Editor, Options. `Bindings.xml` is loaded by the game automatically: keep it out of the TOC, or the game warns about it. |
| `Config.lua` | Defaults: slot keys, look settings, the seed ring. |
| `Util.lua` | Pure logic with **no game API**, unit-tested: item IDs, slot angles, nearest slot, combo parsing. Put new testable logic here. |
| `Core.lua` | Rings: secure buttons, bindings, firing, look, camera lock, events, `/radial` commands, debug. |
| `Editor.lua` | The drag-and-drop editor (`/radial edit`) and the "Set opener button" listener. |
| `Options.lua` | Embeds the editor in Options → AddOns → Controller Radial. |
| `spec/` | busted tests. `fire_spec.lua` runs Core's `FIRE_PRE` snippet text with stand-ins. |

Saved data is per character, in `ControllerRadialCharDB`: `rings`, `look`, `log`, `debug`.

## Commands

```powershell
.\scripts\check.ps1   # luacheck, must report 0 warnings
.\scripts\test.ps1    # busted under Lua 5.1, through WSL
.\scripts\build.ps1 -InstallTo "<game folder>\Interface\AddOns"   # build and install into the game
```

Machine-specific paths (the game folder, the account and character folders) are in `CLAUDE.local.md`, which isn't committed. Keep personal details out of committed files: the repo is on GitHub.

- **Edit this repo, never the installed copy** in the game folder. Install with `build.ps1 -InstallTo`.
- **Reloading:** `/reload` picks up changed files. Adding a file or changing the TOC needs a full game restart; tell the user which one applies.
- **New game functions:** add each one the addon starts using to `read_globals` in `.luacheckrc`.
- **Releasing:** see [RELEASING.md](RELEASING.md). Tags `v*` release to CurseForge. Only tag or push when the user asks.

## How the game behaves (learned by testing; don't re-try what failed)

**Bindings**
- With the Gamepad UI on, the game puts **priority override bindings** on every pad key (`CLICK InputFunctionBindingButton_<KEY>`). Plain bindings and non-priority overrides never fire. Anything that binds a pad key must use a priority override: `SetOverrideBindingClick(owner, true, ...)`, or `self:SetBindingClick(true, ...)` in restricted code.
- A binding's click only reaches a button registered for both `"AnyDown"` and `"AnyUp"`.
- L1 and R1 do targeting. L2 and R2 page the crossbar. Pressed alone on the crossbar, Cross = Jump, Square = Interact, Circle = cancel; those slots can't hold a macro.

**L1 + L2 and other shoulder/trigger pairs belong to the game and can't be taken over by an addon.** Tried and failed on 2026-12-02:
- The Gamepad UI never sends modifier keys: L1 and L2 arrive bare, so `SHIFT-PADLSHOULDER` bindings never fire.
- Wrapping `InputFunctionBindingButton_*` installs, but the wrapper never runs.
- **Secure-wrapping `GamepadRadial`'s OnShow broke the game's own wheel entirely.** Never secure-wrap or hook the game's frames.
- `GamepadRadial` isn't the shapeshift wheel: it stays hidden while that wheel is up. The real wheel isn't visible to addons.

The editor's listener refuses shoulder pairs for this reason.

**Other client quirks**
- **Secret values:** some calls (e.g. `IsVisible` on some frames) return secret values. Testing one errors ("attempt to perform boolean test ... secret boolean value"). Guard with `issecretvalue(v)`.
- **`GamePadStickAxisButtons`:** this CVar makes the stick act as buttons, which ring aiming needs. **It must only be on while a ring is open**: left on, the game's own wheels stop reading the right stick. `ns.RingShown` / `ns.RingHidden` toggle it.
- **Items load late:** right after login, item names and data may not be loaded. Look names up when they're shown (`NameFor`, which also requests the data); don't store them at load.
- **Debug blocks the wheel:** while `/radial debug` is on, its press listener (`EnableGamePadButton`) stops the game's wheel from opening.

## How a ring works

- **Opening:** each ring has a macro `Radial N` (`/click ControllerRadialRingN Toggle`) that sits in a crossbar slot. A crossbar press is a single click, so the ring toggles.
- **While open:** the ring button's secure `handle` attribute sets priority bindings, including the `PADRSTICK*` keys, on the ring's **fire** button. Pressing the opener again closes the ring.
- **Firing:** the fire button is a SecureActionButton with `pressAndHoldAction` and `typerelease`. Its wrapped OnClick (`FIRE_PRE`) reads the stick with `GetGamePadState()` and remembers the aimed slot while the stick is held out. On release it sets the slot's spell, item or macro and casts it. That makes it work in combat.
- **Duplicated logic:** restricted code can't call addon functions, so `FIRE_PRE` repeats `Util.NearestSlot`'s maths. `spec/fire_spec.lua` checks the two agree; keep them in step.
- **Mouse clicks:** each slot is itself a SecureActionButton holding the same action, wrapped (`SLOT_PRE`/`SLOT_POST`) so a click casts and closes the ring. Secure buttons can't be scaled or shown in combat, so the highlight only resizes and shows textures, never the slot button.
- **Camera lock:** a watcher frame sees the raw "Right" stick and raises a TOOLTIP-strata blocker that swallows only the "Camera" twin, so walking still works.
- **Combat:** changes (bindings, attributes, macros) happen out of combat only; `ApplyAll` defers to `PLAYER_REGEN_ENABLED`.

## Debugging with the user

The user tests in the game, so most bugs here have come from game behaviour rather than logic. To find out what happened:
- **Saved files:** ask the user to `/reload`, then read the saved files. Nothing reaches disk until a `/reload` or logout.
  - Ring data, `log` (chat output plus `ns.Log` lines) and `debug` (`/radial debug`): `<game folder>\WTF\Account\<account>\<realm>\<character>\SavedVariables\ControllerRadial.lua`
  - Lua errors (BugSack): `<game folder>\WTF\Account\<account>\SavedVariables\!BugGrabber.lua`
  - The real paths are in `CLAUDE.local.md`.
- **Logging:** `ns.Log(...)` saves a line without printing it. Use it for diagnostics the user doesn't need to see.

## Conventions

- **Files:** UTF-8 without a BOM (the game and luacheck both choke on a BOM). Tabs for indentation in Lua.
- **Windows PowerShell 5.1 quirks:**
  - `Set-Content`/`Out-File` can add a BOM, so write files with `[IO.File]::WriteAllText(path, text, (New-Object Text.UTF8Encoding $false))` or the Write tool.
  - Multi-line `git commit -m` doesn't survive; write the message to a file and use `git commit -F`.
  - Embedded double quotes get mangled when passed to `wsl`; put WSL commands in a script file.
- **Commits:** end commit messages with the `Co-Authored-By` line. Don't push or tag unless asked.
- **Writing for the user:** write user-facing text (chat output, CHANGELOG, CurseForge description) for players, in plain language.
