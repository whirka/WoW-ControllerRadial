-- luacheck settings: https://luacheck.readthedocs.io
-- Run with .\scripts\check.ps1 (or just `luacheck .` in this folder).
std = "lua51"
max_line_length = false
codes = true

exclude_files = { ".release/", ".luacheckrc" }

ignore = {
	"212/self", -- unused self in methods
	"212/_.*", -- arguments named _ or _x are unused on purpose
	"211/_.*",
	"432/self", -- secure snippets' "self" shadowing
}

-- The unit tests run under busted, outside the game
files["spec/"] = { std = "+busted" }

-- Globals this addon defines
globals = {
	"ControllerRadialCharDB", -- saved variables
	"ControllerRadialConfig",
	"BINDING_HEADER_CONTROLLERRADIAL",
	"SLASH_CONTROLLERRADIAL1",
	"SlashCmdList",
	"UISpecialFrames",
}

-- The game's API the addon reads (add new ones here as they're used)
read_globals = {
	-- Lua extras the game adds
	"date", "tinsert", "wipe", "strsplit", "strtrim", "issecretvalue",

	-- Namespaces
	"C_GamePad", "C_Item", "C_MountJournal", "C_Spell", "C_Texture", "C_Timer",
	"Settings", "SettingsPanel", "GamepadActionBarBindingUtil",

	-- Frames
	"CreateFrame", "UIParent", "GameTooltip", "GameTooltip_Hide", "HideUIPanel",
	"InterfaceOptions_AddCategory", "InterfaceOptionsFrame", "InterfaceOptionsFrame_OpenToCategory",
	"SecureHandlerWrapScript", "GamepadRadial",

	-- Bindings, input, combat
	"ClearOverrideBindings", "GetBindingAction", "GetBindingKey", "InCombatLockdown",
	"IsAltKeyDown", "IsControlKeyDown", "IsKeyDown", "IsShiftKeyDown",
	"GetCVar", "SetCVar", "GetTime",

	-- Actions, cursor, macros
	"GetActionInfo", "GetActionText", "HasAction",
	"ClearCursor", "GetCursorInfo", "PickupItem", "PickupMacro", "PickupSpell",
	"CreateMacro", "EditMacro", "GetMacroIndexByName", "GetMacroInfo", "GetNumMacros", "MAX_ACCOUNT_MACROS",

	-- Spells, items, mounts
	"GetSpellBookItemInfo", "GetSpellInfo", "GetSpellTexture",
	"GetItemIcon", "GetItemInfo", "GetCompanionInfo",
}
