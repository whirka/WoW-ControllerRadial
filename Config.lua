-- Controller Radial configuration.
-- Edit this file, then type /reload in game.
--
-- How it works:
--   1. /radial edit opens the ring editor: drop spells, macros, items or mounts
--      onto the slots (right-click clears one). Rings are saved per character.
--   2. Put the ring's opener macro ("Radial 1") on a crossbar slot:
--      /radial place 1 l2+down   (or the editor's "Pick up opener macro" button)
--   3. Press that crossbar button: the ring opens. Push the right stick toward
--      a slot (it lights up) and let go: that slot is used and the ring
--      closes. A D-pad direction or face button also uses its slot. Press the
--      opening button again to close without using anything.
--   /radial debug prints what each press does, if a slot doesn't fire.
--
-- `rings` below only fills a character's rings the first time; after that the
-- editor's contents are used.

ControllerRadialConfig = {
	-- Controller buttons that pick a slot while a ring is open, in slot order.
	-- These are Blizzard's built-in gamepad button names.
	slotKeys = {
		"PADDUP", "PADDRIGHT", "PADDDOWN", "PADDLEFT", -- slots 1-4: D-pad
		"PAD4", "PAD2", "PAD1", "PAD3",                -- slots 5-8: face buttons
	},

	-- Aim with the right stick and let go to use a slot.
	stickAim = true,
	-- Also let the D-pad / face buttons use a slot while a ring is open
	-- (Up/Right/Down/Left, then Triangle/Circle/Cross/Square clockwise from
	-- the top right). Off: with the stick there's nothing to learn.
	buttonSlots = false,

	-- Starting look (after the first login, change it in /radial edit or with
	-- /radial style|opacity|outline|size|camera; /radial look shows it).
	--   style: "native" (the game's own wheel art), "simple" (dark disc), "none"
	look = { style = "native", opacity = 0.85, outline = true, scale = 1, lockCamera = true },

	-- Size of the ring on screen.
	radius = 110,
	buttonSize = 48,

	rings = {
		[1] = {
			name = "Utility",
			slots = {
				{ type = "item", value = "item:6948" }, -- Hearthstone
			},
		},
	},
}
