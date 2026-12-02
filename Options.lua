-- Options > AddOns > Controller Radial: the ring editor (/radial edit),
-- shown inside the game's settings window.

local ADDON, ns = ...

local panel = CreateFrame("Frame", "ControllerRadialOptionsPanel")
panel.name = "Controller Radial"

local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 16, -16)
title:SetText("Controller Radial")

local sub = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
sub:SetPoint("RIGHT", panel, "RIGHT", -16, 0)
sub:SetJustifyH("LEFT")
sub:SetText("Fill rings by dragging spells, macros, items or mounts onto the slots (open your spellbook alongside), "
	.. "pick the controller combo that opens each ring, and set how rings look. Same as /radial edit.")

local popOut = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
popOut:SetSize(180, 22)
popOut:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -16, -14)
popOut:SetText("Open in its own window")

-- The editor moves into the panel while it's shown, and back after.
local function Embed()
	local editor = _G.ControllerRadialEditor
	if not editor then return end
	editor.embedded = true
	editor:SetParent(panel)
	editor:SetFrameStrata(panel:GetFrameStrata())
	editor:SetFrameLevel(panel:GetFrameLevel() + 5)
	editor:ClearAllPoints()
	editor:SetPoint("TOP", panel, "TOP", 0, -64)
	editor:SetMovable(false)
	editor:SetScale(0.9) -- fits the settings window's page
	if editor.CloseButton then editor.CloseButton:Hide() end
	editor:Show()
	ns.RefreshEditor()
end

local function Unembed()
	local editor = _G.ControllerRadialEditor
	if not (editor and editor.embedded) then return end
	editor.embedded = nil
	editor:Hide()
	editor:SetParent(UIParent)
	editor:SetFrameStrata("HIGH")
	editor:SetMovable(true)
	editor:SetScale(1)
	if editor.CloseButton then editor.CloseButton:Show() end
	editor:ClearAllPoints()
	editor:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
end

ns.UnembedEditor = Unembed

panel:SetScript("OnShow", Embed)
panel:SetScript("OnHide", Unembed)

popOut:SetScript("OnClick", function()
	if SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
	if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then HideUIPanel(InterfaceOptionsFrame) end
	Unembed()
	ns.OpenEditor()
end)

if Settings and Settings.RegisterCanvasLayoutCategory then
	local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
	category.ID = panel.name
	Settings.RegisterAddOnCategory(category)
	ns.SettingsCategory = category
elseif InterfaceOptions_AddCategory then
	InterfaceOptions_AddCategory(panel)
end

-- /radial options opens this page
function ns.OpenOptions()
	if Settings and Settings.OpenToCategory and ns.SettingsCategory then
		Settings.OpenToCategory(ns.SettingsCategory:GetID())
	elseif InterfaceOptionsFrame_OpenToCategory then
		InterfaceOptionsFrame_OpenToCategory(panel)
	end
end
