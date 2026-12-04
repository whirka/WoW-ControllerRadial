-- Ring editor (/radial edit): drop spells, macros, items or mounts on a slot;
-- click a filled slot to pick its action up (move it), right-click to clear.
-- Not secure: changes are applied out of combat.
--
-- Layout, top to bottom, each section in its own fixed band:
--   ring picker (< name >)  |  the ring  |  opener: status + two buttons  |
--   look: style, opacity / size, outline / camera, preview

local _, ns = ...
local Print = ns.Print

local SIZE, RADIUS = 44, 96
local WIDTH = 360
local PAD = 16
local current = 1

local editor = CreateFrame("Frame", "ControllerRadialEditor", UIParent, "BasicFrameTemplateWithInset")
editor:SetSize(WIDTH, 600)
editor:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
editor:SetFrameStrata("HIGH")
editor:SetMovable(true)
editor:EnableMouse(true)
editor:RegisterForDrag("LeftButton")
editor:SetScript("OnDragStart", editor.StartMoving)
editor:SetScript("OnDragStop", editor.StopMovingOrSizing)
editor:SetClampedToScreen(true)
editor:Hide()
tinsert(UISpecialFrames, "ControllerRadialEditor")

editor.title = editor:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
editor.title:SetPoint("TOP", editor, "TOP", 0, -6)
editor.title:SetText("Controller Radial")

-- A full-width band at a fixed distance from the top
local function Band(top, height)
	local band = CreateFrame("Frame", nil, editor)
	band:SetPoint("TOPLEFT", editor, "TOPLEFT", PAD, -top)
	band:SetPoint("TOPRIGHT", editor, "TOPRIGHT", -PAD, -top)
	band:SetHeight(height)
	return band
end

local function Button(parent, text, width)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(width, 22)
	b:SetText(text)
	return b
end

local function Heading(band, text)
	local h = band:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	h:SetPoint("TOPLEFT", band, "TOPLEFT", 0, 0)
	h:SetText(text)
	local line = band:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(1, 0.82, 0, 0.25)
	line:SetHeight(1)
	line:SetPoint("LEFT", h, "RIGHT", 8, 0)
	line:SetPoint("RIGHT", band, "RIGHT", 0, 0)
	return h
end

---------------------------------------------------------------------------
-- Ring picker (top band)
---------------------------------------------------------------------------
local pickBand = Band(30, 40)

local prev = Button(pickBand, "<", 28)
prev:SetPoint("TOPLEFT", pickBand, "TOPLEFT", 0, 0)
local nextBtn = Button(pickBand, ">", 28)
nextBtn:SetPoint("TOPRIGHT", pickBand, "TOPRIGHT", 0, 0)

local nameBox = CreateFrame("EditBox", nil, pickBand, "InputBoxTemplate")
nameBox:SetSize(170, 22)
nameBox:SetPoint("TOP", pickBand, "TOP", 0, 0)
nameBox:SetAutoFocus(false)
nameBox:SetJustifyH("CENTER")

local ringLabel = pickBand:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
ringLabel:SetPoint("TOP", nameBox, "BOTTOM", 0, -3)

---------------------------------------------------------------------------
-- The ring
---------------------------------------------------------------------------
local RING_SIZE = 2 * RADIUS + SIZE
local ringBand = Band(76, RING_SIZE)
local center = CreateFrame("Frame", nil, ringBand)
center:SetSize(RING_SIZE, RING_SIZE)
center:SetPoint("TOP", ringBand, "TOP", 0, 0)

local disc = center:CreateTexture(nil, "BACKGROUND")
disc:SetPoint("CENTER")
disc:SetSize(RING_SIZE - 8, RING_SIZE - 8)
disc:SetColorTexture(0, 0, 0, 0.35)
local discMask = center:CreateMaskTexture()
discMask:SetAllPoints(disc)
discMask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
disc:AddMaskTexture(discMask)

local hint = center:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
hint:SetPoint("CENTER")
hint:SetWidth(110)
hint:SetText("Drag spells, macros, items or mounts onto the slots")

---------------------------------------------------------------------------
-- Opener
---------------------------------------------------------------------------
local openTop = 76 + RING_SIZE + 14
local openBand = Band(openTop, 80)
Heading(openBand, "Opens from")

local opener = openBand:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
opener:SetPoint("TOPLEFT", openBand, "TOPLEFT", 0, -20)
opener:SetPoint("TOPRIGHT", openBand, "TOPRIGHT", 0, -20)
opener:SetJustifyH("LEFT")

local listenBtn = Button(openBand, "Set opener button", 160)
listenBtn:SetPoint("BOTTOMLEFT", openBand, "BOTTOMLEFT", 0, 0)
local macroBtn = Button(openBand, "Pick up macro", 160)
macroBtn:SetPoint("BOTTOMRIGHT", openBand, "BOTTOMRIGHT", 0, 0)

---------------------------------------------------------------------------
-- Look (all rings)
---------------------------------------------------------------------------
local lookTop = openTop + 80 + 14
local lookBand = Band(lookTop, 158)
Heading(lookBand, "Look (all rings)")

-- Row 1: background
local styleLabel = lookBand:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
styleLabel:SetPoint("TOPLEFT", lookBand, "TOPLEFT", 0, -26)
styleLabel:SetText("Background")
local styleBtn = Button(lookBand, "", 170)
styleBtn:SetPoint("TOPRIGHT", lookBand, "TOPRIGHT", 0, -21)

-- Row 2: how the aimed-at slot is highlighted
local highlightLabel = lookBand:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
highlightLabel:SetPoint("TOPLEFT", lookBand, "TOPLEFT", 0, -54)
highlightLabel:SetText("Highlight")
local highlightBtn = Button(lookBand, "", 170)
highlightBtn:SetPoint("TOPRIGHT", lookBand, "TOPRIGHT", 0, -49)

-- Row 3: opacity (left half) and size (right half)
local function Stepper(_label, anchorX)
	local text = lookBand:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	text:SetPoint("TOP", lookBand, "TOPLEFT", anchorX, -84)
	text:SetWidth(90)
	local down = Button(lookBand, "-", 24)
	down:SetPoint("RIGHT", text, "LEFT", -2, 0)
	local up = Button(lookBand, "+", 24)
	up:SetPoint("LEFT", text, "RIGHT", 2, 0)
	return text, down, up
end
local inner = WIDTH - 2 * PAD
local opacityText, opacityDown, opacityUp = Stepper("Opacity", inner * 0.25)
local sizeText, sizeDown, sizeUp = Stepper("Size", inner * 0.75)

-- Row 4: outline and camera
local function Check(label, x)
	local c = CreateFrame("CheckButton", nil, lookBand, "UICheckButtonTemplate")
	c:SetSize(24, 24)
	c:SetPoint("TOPLEFT", lookBand, "TOPLEFT", x, -104)
	local t = lookBand:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	t:SetPoint("LEFT", c, "RIGHT", 2, 1)
	t:SetText(label)
	return c
end
local outlineCheck = Check("Ring outline", 0)
local cameraCheck = Check("Lock camera while open", inner / 2 - 10)

-- Row 5: preview
local previewBtn = Button(lookBand, "Preview ring", 140)
previewBtn:SetPoint("BOTTOM", lookBand, "BOTTOM", 0, 0)

editor:SetHeight(lookTop + 158 + PAD)

---------------------------------------------------------------------------
-- What's on the cursor, as a ring entry
---------------------------------------------------------------------------
local function CursorEntry()
	local kind, a, b, c = GetCursorInfo()
	if not kind then return nil end
	if kind == "spell" then
		local id = c
		if not id and GetSpellBookItemInfo then
			local ok, _, spellID = pcall(GetSpellBookItemInfo, a, b)
			id = ok and spellID or nil
		end
		if id then return { type = "spell", value = id } end
	elseif kind == "macro" then
		local name = GetMacroInfo(a)
		if name then return { type = "macro", value = name } end
	elseif kind == "item" then
		return { type = "item", value = "item:" .. a }
	elseif kind == "mount" then
		local spellID = C_MountJournal and select(2, C_MountJournal.GetMountInfoByID(a))
		if spellID then return { type = "spell", value = spellID } end
	elseif kind == "companion" then
		local ok, _, _, spellID = pcall(GetCompanionInfo, b, a)
		if ok and spellID then return { type = "spell", value = spellID } end
	end
	return false, kind
end

local function Pickup(entry)
	if not entry then return end
	if entry.type == "spell" then
		local pickup = (C_Spell and C_Spell.PickupSpell) or PickupSpell
		pcall(pickup, entry.value)
	elseif entry.type == "item" then
		local pickup = (C_Item and C_Item.PickupItem) or PickupItem
		pcall(pickup, ns.ItemID(entry.value) or entry.value)
	elseif entry.type == "macro" then
		pcall(PickupMacro, entry.value)
	end
end

---------------------------------------------------------------------------
-- Slots
---------------------------------------------------------------------------
local slots = {}

local function Changed()
	if InCombatLockdown() then
		Print("changes are saved and take effect when combat ends.")
	end
	ns.ApplyAll()
	ns.RefreshEditor()
end

local function Drop(self)
	if InCombatLockdown() then return Print("rings can't change in combat.") end
	local ring = ns.Rings()[current]
	local entry, kind = CursorEntry()
	if entry == nil then
		-- Empty cursor: pick this slot's action up
		local old = ring.slots[self.index]
		if old then
			ring.slots[self.index] = nil
			Pickup(old)
			Changed()
		end
		return
	end
	if entry == false then
		ClearCursor()
		return Print("a %s can't go in a ring (spells, macros, items and mounts can).", tostring(kind))
	end
	local old = ring.slots[self.index]
	ring.slots[self.index] = entry
	ClearCursor()
	if old then Pickup(old) end
	Changed()
end

local function OnClick(self, button)
	if button == "RightButton" then
		if InCombatLockdown() then return Print("rings can't change in combat.") end
		ns.Rings()[current].slots[self.index] = nil
		Changed()
	else
		Drop(self)
	end
end

local function OnEnter(self)
	local entry = ns.Rings()[current].slots[self.index]
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	if entry and entry.type == "spell" and tonumber(entry.value) and GameTooltip.SetSpellByID then
		GameTooltip:SetSpellByID(tonumber(entry.value))
	elseif entry and entry.type == "item" then
		GameTooltip:SetHyperlink("item:" .. (ns.ItemID(entry.value) or 0))
	elseif entry then
		GameTooltip:SetText((ns.NameFor(entry)))
	else
		GameTooltip:SetText("Empty")
	end
	GameTooltip:AddLine("Drop an action here. Click: pick it up. Right-click: clear.", 0.7, 0.7, 0.7, true)
	GameTooltip:Show()
end

for s = 1, ns.NUM_SLOTS do
	local b = CreateFrame("Button", nil, center)
	b.index = s
	b:SetSize(SIZE, SIZE)
	local rad = math.rad(ns.SlotAngle(s))
	b:SetPoint("CENTER", center, "CENTER", math.cos(rad) * RADIUS, math.sin(rad) * RADIUS)
	b.bg = b:CreateTexture(nil, "BACKGROUND")
	b.bg:SetAllPoints()
	b.bg:SetTexture("Interface\\Buttons\\UI-EmptySlot-Disabled")
	b.bg:SetTexCoord(0.15, 0.85, 0.15, 0.85)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints()
	b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:RegisterForDrag("LeftButton")
	b:SetScript("OnClick", OnClick)
	b:SetScript("OnReceiveDrag", Drop)
	b:SetScript("OnDragStart", function(self)
		if GetCursorInfo() == nil then Drop(self) end
	end)
	b:SetScript("OnEnter", OnEnter)
	b:SetScript("OnLeave", GameTooltip_Hide)
	slots[s] = b
end

---------------------------------------------------------------------------
-- Look controls
---------------------------------------------------------------------------
local STYLE_ORDER = { "native", "simple", "none" }
local STYLE_NAME = { native = "Game wheel art", simple = "Dark disc", none = "None" }

local function RefreshLook()
	local look = ns.Look()
	styleBtn:SetText(STYLE_NAME[look.style] or look.style)
	highlightBtn:SetText(look.highlight == "classic" and "Game cursor (classic)" or "Thin ring (modern)")
	opacityText:SetText(("Opacity %d%%"):format(look.opacity * 100 + 0.5))
	sizeText:SetText(("Size %d%%"):format(look.scale * 100 + 0.5))
	outlineCheck:SetChecked(look.outline)
	cameraCheck:SetChecked(look.lockCamera)
end

styleBtn:SetScript("OnClick", function()
	local look, index = ns.Look(), 1
	for n, s in ipairs(STYLE_ORDER) do if s == look.style then index = n end end
	ns.SetLook("style", STYLE_ORDER[index % #STYLE_ORDER + 1])
	RefreshLook()
end)
highlightBtn:SetScript("OnClick", function()
	ns.SetLook("highlight", ns.Look().highlight == "classic" and "modern" or "classic")
	RefreshLook()
end)
local function Step(key, delta, low, high)
	return function()
		local v = ns.Look()[key] + delta
		ns.SetLook(key, math.floor(math.max(low, math.min(high, v)) * 100 + 0.5) / 100)
		RefreshLook()
	end
end
opacityDown:SetScript("OnClick", Step("opacity", -0.1, 0, 1))
opacityUp:SetScript("OnClick", Step("opacity", 0.1, 0, 1))
sizeDown:SetScript("OnClick", Step("scale", -0.1, 0.5, 2))
sizeUp:SetScript("OnClick", Step("scale", 0.1, 0.5, 2))
outlineCheck:SetScript("OnClick", function(self) ns.SetLook("outline", self:GetChecked() and true or false) end)
cameraCheck:SetScript("OnClick", function(self) ns.SetLook("lockCamera", self:GetChecked() and true or false) end)

-- Preview: shows the ring being edited while the editor is open
local previewing
local function StopPreview()
	if previewing and not InCombatLockdown() then previewing:Hide() end
	previewing = nil
	previewBtn:SetText("Preview ring")
end
previewBtn:SetScript("OnClick", function()
	if InCombatLockdown() then return Print("not in combat.") end
	local frame = _G["ControllerRadialRing" .. current .. "Frame"]
	if previewing == frame then return StopPreview() end
	StopPreview()
	if frame then
		frame:Show()
		previewing = frame
		previewBtn:SetText("Hide preview")
	end
end)

---------------------------------------------------------------------------
-- "Set opener button": the next controller press (D-pad or face button,
-- with L2 / R2 held or not) becomes where this ring opens from. The press
-- is swallowed, so it doesn't also jump or cast. Start / Options or the
-- button clicked again cancels; it gives up after 10 seconds.
---------------------------------------------------------------------------
local PAD_NAME = {
	PADDLEFT = "left", PADDUP = "up", PADDRIGHT = "right", PADDDOWN = "down",
	PAD3 = "square", PAD4 = "triangle", PAD2 = "circle", PAD1 = "cross",
}
local CANCEL = { PADFORWARD = true, PADBACK = true, PADSYSTEM = true }

local listener = CreateFrame("Frame", nil, UIParent)
listener:SetFrameStrata("FULLSCREEN_DIALOG")
listener:Hide()
local held, listenUntil = {}, 0

local function StopListening(msg)
	listener:Hide()
	if listener.EnableGamePadButton and not InCombatLockdown() then listener:EnableGamePadButton(false) end
	listenBtn:SetText("Set opener button")
	if msg then Print(msg) end
end

local function Held(key)
	return held[key] or (IsKeyDown and IsKeyDown(key)) or false
end

listener:SetScript("OnGamePadButtonDown", function(_, key)
	ns.Log("listener got %s (L1 %s, L2 %s, R1 %s, R2 %s)", key, tostring(Held("PADLSHOULDER")),
		tostring(Held("PADLTRIGGER")), tostring(Held("PADRSHOULDER")), tostring(Held("PADRTRIGGER")))
	if ns.SHOULDER_KEYS[key] then
		-- Two shoulders / triggers together (L1 + L2...) are the game's own
		-- combos: it runs them in frames addons can't see or change here.
		for other in pairs(ns.SHOULDER_KEYS) do
			if other ~= key and Held(other) then
				return StopListening("shoulder combos like L1 + L2 belong to the game (its wheels) and can't open a ring. "
					.. "Pick a D-pad or face button, with L2 / R2 held or not.")
			end
		end
		held[key] = true
		return
	end
	if CANCEL[key] then return StopListening("cancelled.") end
	local name = PAD_NAME[key]
	if not name then return end -- sticks: keep listening
	if Held("PADLSHOULDER") or Held("PADRSHOULDER") then
		return StopListening("L1 / R1 with a button is the game's targeting and can't open a ring. Try again.")
	end
	local l2, r2 = Held("PADLTRIGGER"), Held("PADRTRIGGER")
	local layer = (l2 and r2 and "l2r2+") or (l2 and "l2+") or (r2 and "r2+") or ""
	StopListening()
	ns.Place(current, layer .. name)
	ns.RefreshEditor()
end)
listener:SetScript("OnGamePadButtonUp", function(_, key) held[key] = nil end)
listener:SetScript("OnUpdate", function()
	if GetTime() > listenUntil then StopListening("no button pressed; try again.") end
end)

listenBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
listenBtn:SetScript("OnClick", function(_, mouse)
	if listener:IsShown() then return StopListening("cancelled.") end
	if mouse == "RightButton" then return end
	if InCombatLockdown() then return Print("not in combat.") end
	if not listener.EnableGamePadButton then return Print("this client can't listen for controller buttons; use /radial place.") end
	wipe(held)
	listener:EnableGamePadButton(true)
	listener:SetPropagateKeyboardInput(false)
	listenUntil = GetTime() + 10
	listener:Show()
	listenBtn:SetText("Press a combo... (10s)")
	Print("press the combo that should open ring %d (e.g. hold L2 and press D-Down). Start cancels.", current)
end)

macroBtn:SetScript("OnClick", function()
	if InCombatLockdown() then return Print("not in combat.") end
	if not ns.EnsureMacro(current) then return end
	PickupMacro(ns.MacroName(current))
	Print("drop \"%s\" on a crossbar slot.", ns.MacroName(current))
end)

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------
local LAYERS = { [0] = "", "L2 + ", "R2 + ", "L2 + R2 + " }
local KEY_NAME = {
	PADDLEFT = "D-Left", PADDUP = "D-Up", PADDRIGHT = "D-Right", PADDDOWN = "D-Down",
	PAD3 = "Square", PAD4 = "Triangle", PAD2 = "Circle", PAD1 = "Cross",
}

function ns.RefreshEditor()
	if not editor:IsShown() then return end
	local ring = ns.Rings()[current]
	RefreshLook()
	ringLabel:SetText(("Ring %d of %d"):format(current, ns.MAX_RINGS))
	if not nameBox:HasFocus() then nameBox:SetText(ring.name or "") end
	local empty = true
	for s, b in ipairs(slots) do
		local entry = ring.slots[s]
		if entry then
			empty = false
			b.icon:SetTexture(ns.IconFor(entry))
			b.icon:Show()
		else
			b.icon:Hide()
		end
	end
	hint:SetShown(empty)
	local key, unitSlot = ns.OpenerKey(current)
	local lines = {}
	if key then
		lines[#lines + 1] = ("|cff66ff66%s%s|r on the crossbar"):format(
			LAYERS[math.floor((unitSlot - 1) / ns.NUM_SLOTS)], KEY_NAME[key] or key)
	end
	if #lines == 0 then
		opener:SetText("|cffff8866Nothing opens this ring yet.|r Click Set opener button, then press a combo.")
	else
		opener:SetText(table.concat(lines, "\n"))
	end
end

function ns.OpenEditor(index)
	if index and index >= 1 and index <= ns.MAX_RINGS then current = index end
	-- (out of the Options page, if it was left there)
	if editor.embedded and ns.UnembedEditor then ns.UnembedEditor() end
	editor:Show()
	ns.RefreshEditor()
end

editor:SetScript("OnShow", function() ns.RefreshEditor() end)
editor:HookScript("OnHide", function()
	StopPreview()
	if listener:IsShown() then StopListening() end
end)

prev:SetScript("OnClick", function()
	StopPreview()
	current = current > 1 and current - 1 or ns.MAX_RINGS
	nameBox:ClearFocus()
	ns.RefreshEditor()
end)
nextBtn:SetScript("OnClick", function()
	StopPreview()
	current = current < ns.MAX_RINGS and current + 1 or 1
	nameBox:ClearFocus()
	ns.RefreshEditor()
end)

local function SaveName()
	local text = nameBox:GetText()
	if text and text ~= "" then
		ns.Rings()[current].name = text
		ns.ApplyAll()
	end
end
nameBox:SetScript("OnEnterPressed", function(self) SaveName() self:ClearFocus() end)
nameBox:SetScript("OnEditFocusLost", SaveName)
nameBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() ns.RefreshEditor() end)
