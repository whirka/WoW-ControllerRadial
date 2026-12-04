**Summary (short description):**
Radial action rings for gamepad players. Open a ring from your crossbar, aim with the right stick, let go to cast.

---

# Controller Radial

Playing with a controller and running out of buttons? **Controller Radial** adds radial rings of actions on top of the game's own gamepad crossbar. It doesn't replace your setup: the Gamepad UI stays on, your crossbar keeps working, and a ring is just one more thing a crossbar slot can do.

## How it works

1. **Open a ring** from any crossbar slot: press that combo, e.g. hold L2 and press D-Down.
2. **Aim** with the right stick. The slot you point at lights up and its name shows in the middle.
3. **Let go** of the stick to use it. The ring closes.

Press the same combo again to close a ring without using anything. You can also click a slot with the mouse. Rings work in combat.

## Features

- **4 rings, 8 slots each.** Put spells, macros, items and mounts in them.
- **Drag-and-drop editor.** Type `/radial edit`, or go to Options > AddOns > Controller Radial, and drag actions from your spellbook, bags or macros onto the slots. Click a slot to pick its action up again; right-click clears it.
- **Pick the button by pressing it.** Click *Set opener button* and press the combo you want: a D-pad or face button, with L2 or R2 held or not. The ring is placed on that crossbar slot for you.
- **The camera stays still** while a ring is open, so aiming with the right stick doesn't spin your view. Walking with the left stick still works.
- **Looks at home with the game's UI:**
  - backgrounds: the game's own wheel art, a dark disc, or none;
  - a slim gold highlight on the slot you aim at, or the game's classic wheel cursor;
  - adjustable opacity and size;
  - an optional ring outline;
  - a live preview while you change them.
- **Rings are saved per character.**

## Commands

| Command | What it does |
| --- | --- |
| `/radial` | Shows each ring and where it opens from |
| `/radial edit [ring]` | Opens the ring editor |
| `/radial options` | Opens the settings page |
| `/radial place <ring> <combo>` | Puts a ring on a crossbar combo, e.g. `/radial place 1 l2+down` |
| `/radial look` | Shows the look settings (style, highlight, opacity, outline, size, camera lock) |
| `/radial debug` | Logs what each press does, for troubleshooting |

## Good to know

- **Requires the game's Gamepad UI and crossbar.** This addon builds on them.
- **Changes need to be out of combat.** Editing rings or moving where they open from can't happen in combat. Using rings works any time.
- **Shoulder combos like L1 + L2 can't open a ring.** The game keeps those for its own wheels and doesn't let addons take them over.
- **Some presses can't hold a ring.** Cross and Square pressed alone (Jump and Interact) belong to the game and can't hold a ring opener; pick another combo.

## Feedback

Found a bug or have an idea? Open an issue on [GitHub](https://github.com/whirka/WoW-ControllerRadial/issues).
