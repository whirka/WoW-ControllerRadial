-- Controller Radial: rings of actions, aimed with the right stick.
--
-- A ring opens from a macro ("Radial 1"...) placed in a slot of the game's
-- gamepad crossbar, so it works with the Gamepad UI on. A crossbar press is a
-- single click, so the ring toggles: press to open, aim the right stick at a
-- slot and let go to use it (the ring closes). The D-pad / face buttons also
-- pick their slot, and the opening button pressed again closes the ring.
--
-- How a slot fires: the right stick's directions are made into buttons
-- (CVar GamePadStickAxisButtons). While the ring is open they, and the slot
-- buttons, are bound with priority (the Gamepad UI's own bindings win over
-- plain ones) to one secure button per ring. On the stick's release that
-- button reads the stick (GetGamePadState) in secure code, takes the nearest
-- filled slot, sets it on itself and casts it, so it works in combat.

local ADDON, ns = ...
local MAX_RINGS = 4
local NUM_SLOTS = 8
local QUESTION_MARK = 134400
ns.MAX_RINGS, ns.NUM_SLOTS = MAX_RINGS, NUM_SLOTS

local STICK_KEYS = { "PADRSTICKUP", "PADRSTICKDOWN", "PADRSTICKLEFT", "PADRSTICKRIGHT" }
-- Keys are bound with every modifier, so a held trigger doesn't stop them.
local MODIFIERS = { "", "SHIFT-", "CTRL-", "ALT-", "CTRL-SHIFT-" }

BINDING_HEADER_CONTROLLERRADIAL = "Controller Radial"
for i = 1, MAX_RINGS do
	_G["BINDING_NAME_CLICK ControllerRadialRing" .. i .. ":LeftButton"] = "Radial Ring " .. i
end

local function Print(msg, ...)
	if select("#", ...) > 0 then msg = msg:format(...) end
	print("|cff66ccffController Radial:|r " .. msg)
	-- The last 40 messages, saved (so they can be read after a /reload)
	local db = ControllerRadialCharDB
	if db then
		db.log = db.log or {}
		table.insert(db.log, date("%H:%M:%S ") .. msg)
		while #db.log > 150 do table.remove(db.log, 1) end
	end
end

-- Saved only, not printed
function ns.Log(msg, ...)
	if select("#", ...) > 0 then msg = msg:format(...) end
	local db = ControllerRadialCharDB
	if not db then return end
	db.log = db.log or {}
	table.insert(db.log, date("%H:%M:%S ") .. "(log) " .. msg)
	while #db.log > 150 do table.remove(db.log, 1) end
end
ns.Print = Print

-- Icons and names, tolerant of API differences between client versions ----------

local Util = ns.Util
local ItemID = Util.ItemID
ns.ItemID = ItemID

local function SpellIcon(v)
	if C_Spell and C_Spell.GetSpellTexture then return C_Spell.GetSpellTexture(v) end
	if GetSpellTexture then return GetSpellTexture(v) end
end

local function ItemIcon(v)
	local id = ItemID(v)
	if C_Item and C_Item.GetItemIconByID then return C_Item.GetItemIconByID(id or v) end
	if GetItemIcon and id then return GetItemIcon(id) end
end

local function MacroIcon(v)
	local _, icon = GetMacroInfo(v)
	return icon
end

local ICON_FOR = { spell = SpellIcon, item = ItemIcon, macro = MacroIcon }

local function IconFor(entry)
	local fn = entry and ICON_FOR[entry.type]
	local ok, icon = pcall(fn or function() end, entry and entry.value)
	return (ok and icon) or QUESTION_MARK
end
ns.IconFor = IconFor

local function NameFor(entry)
	if not entry then return nil end
	if entry.type == "spell" then
		local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(entry.value)
			or (GetSpellInfo and GetSpellInfo(entry.value))
		return name or tostring(entry.value)
	elseif entry.type == "item" then
		local id = ItemID(entry.value)
		local name = id and (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
			or (GetItemInfo and GetItemInfo(id)))
		if not name and id and C_Item and C_Item.RequestLoadItemDataByID then
			C_Item.RequestLoadItemDataByID(id) -- (ready by the next look)
		end
		return name or tostring(entry.value), not name
	end
	return tostring(entry.value)
end
ns.NameFor = NameFor

-- Ring contents: per character, first filled from Config.lua --------------------

local function Rings()
	ControllerRadialCharDB = ControllerRadialCharDB or {}
	local db = ControllerRadialCharDB
	if not db.rings then
		db.rings = {}
		local seed = ControllerRadialConfig.rings or {}
		for i = 1, MAX_RINGS do
			local ring = { name = (seed[i] and seed[i].name) or ("Ring " .. i), slots = {} }
			for s = 1, NUM_SLOTS do
				local e = seed[i] and seed[i].slots and seed[i].slots[s]
				if e then ring.slots[s] = { type = e.type, value = e.value } end
			end
			db.rings[i] = ring
		end
	end
	return db.rings
end
ns.Rings = Rings

local function RingHasSlots(i)
	local ring = Rings()[i]
	if not ring then return false end
	for s = 1, NUM_SLOTS do
		if ring.slots[s] then return true end
	end
	return false
end

-- The opener macros --------------------------------------------------------------

local function MacroName(i) return "Radial " .. i end
ns.MacroName = MacroName

local function MacroBody(i) return ("/click ControllerRadialRing%d Toggle"):format(i) end

-- Makes (or repairs) ring i's opener macro, an account macro. Out of combat.
local function EnsureMacro(i)
	if InCombatLockdown() then return nil end
	local name, body = MacroName(i), MacroBody(i)
	local index = GetMacroIndexByName(name)
	if index == 0 then
		local numGlobal = GetNumMacros()
		if numGlobal >= (MAX_ACCOUNT_MACROS or 120) then
			Print("no room for another account macro, so ring %d has no opener macro.", i)
			return nil
		end
		local first = Rings()[i] and Rings()[i].slots[1]
		index = CreateMacro(name, first and IconFor(first) or QUESTION_MARK, body, nil)
	else
		local _, _, current = GetMacroInfo(index)
		if current ~= body then EditMacro(index, name, nil, body) end
	end
	return index
end
ns.EnsureMacro = EnsureMacro

-- The game's crossbar -----------------------------------------------------------

local function Crossbar()
	local util, frame = _G.GamepadActionBarBindingUtil, _G.GamepadMainActionBarFrame
	local unit = frame and frame.PageUnit
	if not (util and unit and unit.GetCurrentPage) then return nil end
	return util, unit:GetCurrentPage()
end
ns.Crossbar = Crossbar

-- The controller button whose crossbar slot holds ring i's macro (its
-- GAMEPADACTIONBUTTON key, e.g. "PADDDOWN"), and that slot, or nil
local function OpenerKey(i)
	local util, page = Crossbar()
	if not util then return nil end
	local name = MacroName(i)
	local index = GetMacroIndexByName(name)
	if index == 0 then return nil end
	for unitSlot = 1, 4 * NUM_SLOTS do
		local ok, storage = pcall(util.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID, page, unitSlot)
		if ok and type(storage) == "number" then
			local kind, id = GetActionInfo(storage)
			if kind == "macro" and (id == index or GetActionText(storage) == name) then
				local n = (unitSlot - 1) % NUM_SLOTS + 1
				return (GetBindingKey("GAMEPADACTIONBUTTON" .. n)), unitSlot
			end
		end
	end
end
ns.OpenerKey = OpenerKey

-- Which entry of the pad state's sticks is the right stick (1-based)
local function RightStick()
	if ControllerRadialConfig.stick then return ControllerRadialConfig.stick end
	if C_GamePad and C_GamePad.StickIndexToConfigName then
		for i = 0, 5 do
			local name = C_GamePad.StickIndexToConfigName(i)
			if not name then break end
			if name == "Right" then return i + 1 end
		end
	end
	return 2
end

-- The stick, outside secure code (for the highlight and /radial debug)
local function StickState(index)
	if not C_GamePad then return nil end
	local id = C_GamePad.GetActiveDeviceID and C_GamePad.GetActiveDeviceID()
	local state = id and C_GamePad.GetDeviceMappedState and C_GamePad.GetDeviceMappedState(id)
	local stick = state and state.sticks and state.sticks[index]
	if stick then return stick.x, stick.y, stick.len end
end

-- Frames ------------------------------------------------------------------------

local rings = {} -- [i] = { button, frame, fire, slots }

local SlotAngle = Util.SlotAngle
ns.SlotAngle = SlotAngle

local function NearestSlot(ring, angle)
	return Util.NearestSlot(angle, function(s) return ring.slots[s] and ring.slots[s].usable end, #ring.slots)
end

-- Aims at the slot nearest the stick, reads the stick on its release, and
-- casts that slot. "Slot<n>" clicks (the D-pad / face buttons) cast slot n.
-- (Restricted code can't call addon functions: this repeats Util.NearestSlot
-- and Util.StickAngle; spec/fire_spec.lua checks the two agree.)
local FIRE_PRE = [[
	local ring = owner:GetFrameRef("ring")
	if not ring:IsShown() then return false end
	local index = button and tonumber(button:match("^Slot(%d)$"))
	if index then
		if down then return false end
	else
		local x, y, len
		local state = GetGamePadState()
		local stick = state and state.sticks and state.sticks[self:GetAttribute("stick") or 2]
		if stick then x, y, len = stick.x, stick.y, stick.len end
		local aimNow
		if len and len >= (self:GetAttribute("minLen") or 0.12) then
			local angle = math.deg(math.atan2(y, x))
			local best, bestDist
			for n = 1, 8 do
				if self:GetAttribute("kind" .. n) then
					local d = math.abs(angle - self:GetAttribute("angle" .. n)) % 360
					if d > 180 then d = 360 - d end
					if not bestDist or d < bestDist then
						best, bestDist = n, d
					end
				end
			end
			aimNow = best
		end
		if down or (len and len >= (self:GetAttribute("aimLen") or 0.5)) then
			if aimNow then self:SetAttribute("aim", aimNow) end
			return false
		end
		index = aimNow or self:GetAttribute("aim")
		self:SetAttribute("aim", nil)
		if not index then return false end
	end
	local kind = self:GetAttribute("kind" .. index)
	if not kind then return false end
	self:SetAttribute("spell", nil)
	self:SetAttribute("item", nil)
	self:SetAttribute("macro", nil)
	self:SetAttribute("typerelease", kind)
	self:SetAttribute(kind, self:GetAttribute("value" .. index))
	return "LeftButton", "fire"
]]

local FIRE_POST = [[
	if message == "fire" then
		self:SetAttribute("typerelease", nil)
		owner:ClearBindings()
		owner:GetFrameRef("ring"):Hide()
	end
]]

-- Look: background style, opacity, outline, size, camera lock ------------------------

local WHEEL_ATLAS = "gamepad-radial-menu-wheelbg"          -- the game's own wheel art
local CURSOR_ATLAS = "gamepad-radialgamemenu-cursorbg-neutral"
local STYLES = { native = true, simple = true, none = true }
local HIGHLIGHTS = { modern = true, classic = true }
local LOOK_DEFAULTS = { style = "native", opacity = 0.85, outline = true, scale = 1, lockCamera = true, highlight = "modern" }
local OUTLINE_SEGMENTS = 64

local function HasAtlas(name)
	return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil
end

local function Look()
	ControllerRadialCharDB = ControllerRadialCharDB or {}
	local look = ControllerRadialCharDB.look or {}
	ControllerRadialCharDB.look = look
	local cfg = ControllerRadialConfig.look or {}
	for k, v in pairs(LOOK_DEFAULTS) do
		if look[k] == nil then
			if cfg[k] ~= nil then look[k] = cfg[k] else look[k] = v end
		end
	end
	if not STYLES[look.style] then look.style = "native" end
	if not HIGHLIGHTS[look.highlight] then look.highlight = "modern" end
	return look
end
ns.Look = Look

local function CircleMask(owner, texture)
	local mask = owner:CreateMaskTexture()
	mask:SetAllPoints(texture)
	if HasAtlas("CircleMask") then
		mask:SetAtlas("CircleMask")
	else
		mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	end
	return mask
end

local HIGHLIGHT_COLOR = { 1, 0.82, 0.25 } -- gold
local GROW = 1.1 -- how much the aimed-at icon grows

-- A colour shape centred on the slot: a disc (masked) or a square
local function Shape(slot, layer, sublevel, size, alpha, round)
	local t = slot:CreateTexture(nil, layer, nil, sublevel)
	t:SetPoint("CENTER")
	t:SetSize(size, size)
	t:SetColorTexture(HIGHLIGHT_COLOR[1], HIGHLIGHT_COLOR[2], HIGHLIGHT_COLOR[3], alpha)
	if round then t:AddMaskTexture(CircleMask(slot, t)) end
	t:Hide()
	return t
end

-- Each slot is a secure action button holding the same action as the ring's
-- fire button, so a mouse click on it casts it (in combat too) and closes
-- the ring (SLOT_POST). Its textures are only resized, never the button: a
-- secure button can't be scaled in combat.
-- The game's secure buttons act on the press or the release of a click,
-- whichever the ActionButtonUseKeyDown setting says ("actOnDown", copied in
-- out of combat). The ring closes after that one, not the other, or the
-- release would land on a hidden button and nothing would be cast.
local SLOT_PRE = [[
	if (down and true or false) == (self:GetAttribute("actOnDown") and true or false) then
		return button, "slot"
	end
]]
local SLOT_POST = [[
	if message == "slot" then
		owner:ClearBindings()
		owner:GetFrameRef("ring"):Hide()
	end
]]

local function CreateSlot(parent, slotIndex, cfg, header)
	local size = cfg.buttonSize
	local slot = CreateFrame("Button", parent:GetName() .. "Slot" .. slotIndex, parent, "SecureActionButtonTemplate")
	slot:SetSize(size, size)
	slot:RegisterForClicks("AnyDown", "AnyUp")
	local rad = math.rad(SlotAngle(slotIndex))
	slot:SetPoint("CENTER", parent, "CENTER", math.cos(rad) * cfg.radius, math.sin(rad) * cfg.radius)
	slot.size = size
	if header and SecureHandlerWrapScript then
		SecureHandlerWrapScript(slot, "OnClick", header, SLOT_PRE, SLOT_POST)
	end

	-- "modern" highlight: a thin gold ring around the icon and a soft halo
	slot.halo = Shape(slot, "BACKGROUND", 0, size * GROW + 14, 0.18, true)
	slot.ring = Shape(slot, "BACKGROUND", 1, size * GROW + 5, 0.95, true)
	slot.halo2 = Shape(slot, "BACKGROUND", 0, size * GROW + 12, 0.18, false)
	slot.square = Shape(slot, "BACKGROUND", 1, size * GROW + 5, 0.95, false)
	-- "classic" highlight: the game's wheel cursor, smaller than it was
	slot.cursor = slot:CreateTexture(nil, "BACKGROUND", nil, 2)
	slot.cursor:SetPoint("CENTER")
	slot.cursor:SetSize(size * 1.35, size * 1.35)
	if HasAtlas(CURSOR_ATLAS) then
		slot.cursor:SetAtlas(CURSOR_ATLAS)
	else
		slot.cursor:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
		slot.cursor:SetBlendMode("ADD")
	end
	slot.cursor:Hide()

	slot.icon = slot:CreateTexture(nil, "ARTWORK")
	slot.icon:SetPoint("CENTER")
	slot.icon:SetSize(size, size)
	slot.iconMask = CircleMask(slot, slot.icon)
	slot.glow = slot:CreateTexture(nil, "OVERLAY")
	slot.glow:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
	slot.glow:SetBlendMode("ADD")
	slot.glow:SetAllPoints(slot.icon)
	slot.glow:Hide()
	return slot
end

local function SetLit(slot, on)
	local modern = Look().highlight ~= "classic"
	slot.halo:SetShown(on and modern and slot.round)
	slot.ring:SetShown(on and modern and slot.round)
	slot.halo2:SetShown(on and modern and not slot.round)
	slot.square:SetShown(on and modern and not slot.round)
	slot.cursor:SetShown(on and not modern)
	slot.glow:SetShown(on and not modern and not slot.round)
	local size = slot.size * (on and GROW or 1)
	slot.icon:SetSize(size, size)
end

-- Background pieces of a ring frame
local function CreateBackground(frame, size)
	local disc = size + 30
	frame.wheel = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
	frame.wheel:SetPoint("CENTER")
	frame.wheel:SetSize(disc + 40, disc + 40)

	frame.fill = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	frame.fill:SetPoint("CENTER")
	frame.fill:SetSize(disc, disc)
	frame.fill:SetColorTexture(0, 0, 0, 1)
	frame.fill:AddMaskTexture(CircleMask(frame, frame.fill))

	frame.lines = {}
	local r = disc / 2
	for n = 1, OUTLINE_SEGMENTS do
		local a1 = (n - 1) / OUTLINE_SEGMENTS * 2 * math.pi
		local a2 = n / OUTLINE_SEGMENTS * 2 * math.pi
		local line = frame:CreateLine(nil, "BORDER")
		line:SetThickness(3)
		line:SetColorTexture(0.62, 0.55, 0.40, 1)
		line:SetStartPoint("CENTER", frame, math.cos(a1) * r, math.sin(a1) * r)
		line:SetEndPoint("CENTER", frame, math.cos(a2) * r, math.sin(a2) * r)
		frame.lines[n] = line
	end
end

local function CreateRing(i, cfg)
	local size = cfg.radius * 2 + cfg.buttonSize
	local frame = CreateFrame("Frame", "ControllerRadialRing" .. i .. "Frame", UIParent, "SecureHandlerBaseTemplate")
	frame:SetSize(size, size)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("DIALOG")
	frame:Hide()
	CreateBackground(frame, size)

	frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	frame.title:SetPoint("CENTER")
	frame.title:SetWidth(cfg.radius * 1.3)

	-- What opens the ring. "Toggle" (the opener macro): open or close.
	-- "Close": the opener's own button pressed again. Anything else is a held
	-- key binding: the press opens, the release closes.
	local button = CreateFrame("Button", "ControllerRadialRing" .. i, UIParent, "SecureHandlerClickTemplate")
	button:RegisterForClicks("AnyDown", "AnyUp")
	button:SetFrameRef("ring", frame)

	local fire = CreateFrame("Button", "ControllerRadialRing" .. i .. "Fire", UIParent, "SecureActionButtonTemplate")
	fire:RegisterForClicks("AnyDown", "AnyUp")
	fire:SetAttribute("pressAndHoldAction", true)
	local stickIndex = RightStick()
	fire:SetAttribute("stick", stickIndex)
	fire:SetAttribute("minLen", 0.12)
	fire:SetAttribute("aimLen", 0.5)
	SecureHandlerWrapScript(fire, "OnClick", button, FIRE_PRE, FIRE_POST)
	button:SetFrameRef("fire", fire)

	-- (in an attribute, so the shoulder-combo handler can run it too)
	button:SetAttribute("_onclick", [[ self:RunAttribute("handle", button, down) ]])
	button:SetAttribute("handle", [[
		local button, down = ...
		local ring = self:GetFrameRef("ring")
		if button == "Close" then
			if down then
				self:ClearBindings()
				ring:Hide()
			end
			return
		end
		-- "Bind": a shoulder / trigger combo (L2 + L1...). Toggles on the
		-- press; its release is ignored (the stick's release fires).
		if button == "Bind" then
			if not down then return end
			button = "Toggle"
		end
		if button == "Toggle" then
			if ring:IsShown() then
				self:ClearBindings()
				ring:Hide()
				return
			end
		elseif not down then
			self:ClearBindings()
			ring:Hide()
			return
		end
		self:GetFrameRef("fire"):SetAttribute("aim", nil)
		ring:Show()
		for n = 1, self:GetAttribute("numBinds") or 0 do
			self:SetBindingClick(true, self:GetAttribute("bindKey" .. n), self:GetAttribute("bindTarget" .. n), self:GetAttribute("bindMouse" .. n))
		end
	]])

	local slots = {}
	local ring = { button = button, frame = frame, fire = fire, slots = slots, names = {} }
	for s = 1, NUM_SLOTS do
		local slot = CreateSlot(frame, s, cfg, button)
		-- The mouse over a slot lights it, like aiming at it
		slot:HookScript("OnEnter", function() ring.hover = s end)
		slot:HookScript("OnLeave", function() if ring.hover == s then ring.hover = nil end end)
		slots[s] = slot
	end

	-- Camera lock while the ring is open. Each frame the game sends the raw
	-- sticks (Left, Right, Gyro), then their twins (Movement, Camera, Look),
	-- and turns the camera from "Camera". The watcher sees the raw right
	-- stick pass, then raises the blocker to swallow only the Camera twin (it
	-- waits for Movement to pass first, so walking keeps working).
	local watcher = CreateFrame("Frame", nil, frame)
	local blocker = CreateFrame("Frame", nil, UIParent)
	blocker:SetFrameStrata("TOOLTIP")
	blocker:Hide()
	ring.watcher = watcher
	if watcher.EnableGamePadStick then
		watcher:SetPropagateKeyboardInput(true)
		watcher:EnableGamePadStick(true)
		blocker:SetPropagateKeyboardInput(false)
		blocker:EnableGamePadStick(true)
		local seenLeft, armed = false, false
		watcher:SetScript("OnGamePadStick", function(_, stick, x, y, len)
			if stick == "Right" then
				ring.stick = { x, y, len }
				if len and len > 0 and Look().lockCamera then
					if seenLeft then armed = true else blocker:Show() end
				end
			elseif stick == "Left" then
				seenLeft = true
			elseif stick == "Movement" and armed then
				armed = false
				blocker:Show()
			end
		end)
		watcher:SetScript("OnUpdate", function()
			seenLeft, armed = false, false
			if blocker:IsShown() then blocker:Hide() end
		end)
		blocker:SetScript("OnGamePadStick", function(_, stick)
			if stick == "Camera" or stick == "Look" then blocker:Hide() end
		end)
		watcher:SetScript("OnHide", function() blocker:Hide() end)
	end

	-- The highlight follows the stick (display only; the secure button decides).
	frame:SetScript("OnHide", function() ns.RingHidden() end)
	frame:SetScript("OnShow", function()
		ns.RingShown()
		ring.lit, ring.stick, ring.nameLoading, ring.hover = nil, nil, nil, nil
		for _, slot in ipairs(slots) do SetLit(slot, false) end
		frame.title:SetText(ring.title or "")
	end)
	frame:SetScript("OnUpdate", function()
		local x, y, len
		if ring.stick then
			x, y, len = ring.stick[1], ring.stick[2], ring.stick[3]
		else
			x, y, len = StickState(stickIndex)
		end
		local lit
		if len and len >= 0.12 then lit = NearestSlot(ring, math.deg(math.atan2(y, x))) end
		if not lit and ring.hover and slots[ring.hover].usable then lit = ring.hover end
		-- (the name is looked up now, and again while it's still loading: right
		-- after login an item's name may not be known yet)
		if lit == ring.lit and not ring.nameLoading then return end
		if lit ~= ring.lit then
			if ring.lit then SetLit(slots[ring.lit], false) end
			if lit then SetLit(slots[lit], true) end
			ring.lit = lit
		end
		local name, loading
		if lit then name, loading = NameFor(ring.names[lit]) end
		ring.nameLoading = loading
		frame.title:SetText(name or ring.title or "")
	end)

	rings[i] = ring
end

-- Applying contents (out of combat only) -------------------------------------------

local ATTR_FOR = { spell = "spell", item = "item", macro = "macro" }

-- Buttons that open (or close) ring i, modifiers stripped: a held binding's
-- key and the crossbar button holding its macro. Its slot button is skipped.
local function RingKeys(i)
	local keys = {}
	for _, key in ipairs({ GetBindingKey("CLICK ControllerRadialRing" .. i .. ":LeftButton") }) do
		keys[key:match("([^-]+)$")] = "held"
	end
	local opener = OpenerKey(i)
	if opener then keys[opener] = "crossbar" end
	return keys
end

local function ApplyRing(i, cfg)
	local ring = rings[i]
	local data = Rings()[i]
	local ringKeys = RingKeys(i)
	local binds = {}
	local function AddBind(key, target, mouse)
		for _, mod in ipairs(MODIFIERS) do
			binds[#binds + 1] = { mod .. key, target, mouse }
		end
	end

	ring.title = data and data.name or ""
	ring.frame.title:SetText(ring.title)
	wipe(ring.names)
	local fire, numUsable = ring.fire, 0

	for s, slot in ipairs(ring.slots) do
		local entry = data and data.slots[s]
		fire:SetAttribute("kind" .. s, nil)
		fire:SetAttribute("value" .. s, nil)
		fire:SetAttribute("angle" .. s, SlotAngle(s))
		-- (the slot button itself, for mouse clicks)
		slot:SetAttribute("actOnDown", GetCVar("ActionButtonUseKeyDown") == "1")
		slot:SetAttribute("type", nil)
		slot:SetAttribute("spell", nil)
		slot:SetAttribute("item", nil)
		slot:SetAttribute("macro", nil)
		slot.usable = false
		if entry and ATTR_FOR[entry.type] then
			fire:SetAttribute("kind" .. s, ATTR_FOR[entry.type])
			fire:SetAttribute("value" .. s, entry.value)
			slot:SetAttribute("type", ATTR_FOR[entry.type])
			slot:SetAttribute(ATTR_FOR[entry.type], entry.value)
			slot.icon:SetTexture(IconFor(entry))
			slot.icon:SetDesaturated(false)
			ring.names[s] = entry -- (its name is looked up when it's aimed at)
			slot:Show()
			slot.usable = true
			numUsable = numUsable + 1
			local key = cfg.slotKeys[s]
			if cfg.buttonSlots ~= false and key and not ringKeys[key] then
				AddBind(key, fire:GetName(), "Slot" .. s)
			end
		else
			slot:Hide()
		end
	end

	if cfg.stickAim ~= false then
		for _, key in ipairs(STICK_KEYS) do AddBind(key, fire:GetName(), "LeftButton") end
	end
	for key, how in pairs(ringKeys) do
		if how == "crossbar" then AddBind(key, ring.button:GetName(), "Close") end
	end

	for n, b in ipairs(binds) do
		ring.button:SetAttribute("bindKey" .. n, b[1])
		ring.button:SetAttribute("bindTarget" .. n, b[2])
		ring.button:SetAttribute("bindMouse" .. n, b[3])
	end
	ring.button:SetAttribute("numBinds", #binds)
	ring.numSlots = numUsable
	return numUsable
end

local function ApplyLook()
	local look = Look()
	for _, ring in ipairs(rings) do
		local f = ring.frame
		f:SetScale(look.scale)
		local native = look.style == "native" and HasAtlas(WHEEL_ATLAS)
		local simple = look.style == "simple" or (look.style == "native" and not native)
		if native then f.wheel:SetAtlas(WHEEL_ATLAS) end
		f.wheel:SetShown(native)
		f.wheel:SetAlpha(look.opacity)
		f.fill:SetShown(simple)
		f.fill:SetAlpha(look.opacity)
		for _, line in ipairs(f.lines) do line:SetShown(look.outline) end
		for _, slot in ipairs(ring.slots) do
			-- Round icons on the game's wheel art, square otherwise
			slot.round = native
			if native and not slot.masked then
				slot.icon:AddMaskTexture(slot.iconMask)
			elseif not native and slot.masked then
				slot.icon:RemoveMaskTexture(slot.iconMask)
			end
			slot.masked = native
		end
	end
	if ns.RefreshEditor then ns.RefreshEditor() end
end
ns.ApplyLook = ApplyLook

-- Shoulder / trigger combos (L1 + L2 ...): not possible here -----------------------
-- With the Gamepad UI on, L1, L2, R1 and R2 each go alone to the game's own
-- buttons (InputFunctionBindingButton_<KEY>), and the game runs its combos
-- (L1 + L2: the shapeshift wheel) in frames addons can't see: tested
-- 2026-12-02. A modifier-key binding never fires, wrapping those buttons does
-- nothing, wrapping GamepadRadial stops the game's wheel from showing, and
-- GamepadRadial isn't the shapeshift wheel. So rings open only from crossbar
-- slots (or a key binding).

local SHOULDER_KEYS = { PADLSHOULDER = true, PADRSHOULDER = true, PADLTRIGGER = true, PADRTRIGGER = true }
ns.SHOULDER_KEYS = SHOULDER_KEYS
local EMULATE = { { "GamePadEmulateShift", "SHIFT-" }, { "GamePadEmulateCtrl", "CTRL-" }, { "GamePadEmulateAlt", "ALT-" } }

function ns.Combo() return nil end
function ns.ComboProblem() return nil end
local function ApplyCombos()
	-- (a combo saved by an earlier version: dropped)
	if ControllerRadialCharDB then ControllerRadialCharDB.combos = nil end
end
local pendingApply = false
local lastSignature

local function Signature()
	local parts = {}
	for i = 1, MAX_RINGS do
		parts[i] = table.concat({ GetBindingKey("CLICK ControllerRadialRing" .. i .. ":LeftButton") }, ",")
			.. "|" .. tostring((OpenerKey(i)))
	end
	return table.concat(parts, ";")
end

-- The stick's directions as buttons: what the release is read from. Only on
-- while a ring is open: left on, the game's own wheels (L1 + L2's shapeshift
-- wheel) stop reading the right stick.
local STICK_CVAR = "GamePadStickAxisButtons"
local openRings = 0
local function SetStickButtons(on)
	if ControllerRadialConfig.stickAim == false then return end
	local db = ControllerRadialCharDB or {}
	if on then
		if GetCVar(STICK_CVAR) ~= "1" then
			db.stickCVarWas = GetCVar(STICK_CVAR)
			local ok = pcall(SetCVar, STICK_CVAR, "1")
			if not ok then ns.Log("couldn't turn %s on (in combat?)", STICK_CVAR) end
		end
	elseif db.stickCVarWas then
		local ok = pcall(SetCVar, STICK_CVAR, db.stickCVarWas)
		if ok then db.stickCVarWas = nil end
	end
end
ns.RingShown = function()
	openRings = openRings + 1
	SetStickButtons(true)
end
ns.RingHidden = function()
	openRings = math.max(0, openRings - 1)
	if openRings == 0 then SetStickButtons(false) end
end

-- At login: put back the setting if an earlier version (or a crash while a
-- ring was open) left it on.
local function EnsureStickButtons()
	local db = ControllerRadialCharDB or {}
	if openRings > 0 then return end
	if db.stickCVarWas then
		SetStickButtons(false)
	elseif not db.stickCVarFixed and GetCVar(STICK_CVAR) == "1" then
		-- (versions up to 0.4.0 turned it on for good; the game's default is off)
		pcall(SetCVar, STICK_CVAR, "0")
	end
	db.stickCVarFixed = true
end

local function ApplyAll()
	if not rings[1] then return end
	if InCombatLockdown() then
		pendingApply = true
		return
	end
	pendingApply = false
	EnsureStickButtons()
	local cfg = ControllerRadialConfig
	for i = 1, MAX_RINGS do
		if RingHasSlots(i) then EnsureMacro(i) end
	end
	for i = 1, MAX_RINGS do
		ClearOverrideBindings(rings[i].button)
		rings[i].frame:Hide()
		ApplyRing(i, cfg)
	end
	ApplyLook()
	ApplyCombos()
	lastSignature = Signature()
	if ns.RefreshEditor then ns.RefreshEditor() end
end
ns.ApplyAll = ApplyAll

-- Changes one look setting (from the editor or /radial); the ring's size
-- can't change in combat, so then it waits for combat to end.
local function SetLook(key, value)
	Look()[key] = value
	if InCombatLockdown() then
		pendingApply = true
		Print("saved; it shows once combat ends.")
	else
		ApplyLook()
	end
end
ns.SetLook = SetLook

-- Re-applies only when what opens a ring changed (our own override bindings
-- and macro edits fire these events too, so applying every time could loop).
local queued = false
local function CheckChanged()
	if queued then return end
	queued = true
	C_Timer.After(0.3, function()
		queued = false
		if not rings[1] or InCombatLockdown() then return end
		if Signature() ~= lastSignature then ApplyAll() else ApplyCombos() end
	end)
end

-- Putting the opener macro on the crossbar ------------------------------------------

-- "/radial place 1 l2+down" puts ring 1's opener on L2 + D-Down
local function Place(i, typed)
	if InCombatLockdown() then return Print("not in combat.") end
	local util, page = Crossbar()
	if not util then return Print("the game's crossbar isn't available (is the Gamepad UI on?).") end
	local _, _, unitSlot, combo = Util.ParseCombo(typed)
	if not unitSlot then
		return Print("usage: /radial place <ring> <combo>, e.g. |cffffff00/radial place 1 l2+down|r or |cffffff00r2+triangle|r.")
	end
	local ok, bindable = pcall(util.IsBindablePageUnitSlotID, unitSlot)
	if not (ok and bindable) then
		return Print("that press belongs to the game (Jump, Interact...) and can't hold a macro. Pick another.")
	end
	local storage = util.GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID(page, unitSlot)
	if not EnsureMacro(i) then return end
	local replaced = HasAction(storage) and GetActionText(storage) or nil
	if not replaced and HasAction(storage) then
		local kind, id = GetActionInfo(storage)
		replaced = kind == "spell" and NameFor({ type = "spell", value = id }) or kind
	end
	util.AssignActionToGamepadStandardSlot(storage, PickupMacro, MacroName(i))
	if GetCursorInfo() then ClearCursor() end
	Print("ring %d's opener is on %s%s.", i, combo, replaced and (" (it replaced " .. replaced .. ")") or "")
	ApplyAll()
	return true
end
ns.Place = Place

-- Diagnostics -------------------------------------------------------------------

local debugging = false
local hooked = {}
local padLog -- watches every controller press while debugging (passed on)

-- Debug lines go to chat and to ControllerRadialCharDB.debug (saved on /reload)
local function DPrint(msg, ...)
	if select("#", ...) > 0 then msg = msg:format(...) end
	Print(msg)
	local db = ControllerRadialCharDB
	if db and db.debug and #db.debug < 400 then
		db.debug[#db.debug + 1] = ("%.2f %s"):format(GetTime(), msg)
	end
end

local function ModPrefix()
	return (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "")
end

local function Debug()
	debugging = not debugging
	if debugging then ControllerRadialCharDB.debug = { date("%Y-%m-%d %H:%M:%S") } end
	DPrint("debug %s.", debugging and "on: open a ring, aim and let go, try your combos; /radial debug again, then /reload" or "off")
	if not debugging then
		if padLog and not InCombatLockdown() then padLog:EnableGamePadButton(false) end
		return
	end
	if not padLog then
		padLog = CreateFrame("Frame", nil, UIParent)
		padLog:SetPropagateKeyboardInput(true)
		padLog:SetScript("OnGamePadButtonDown", function(_, key)
			if not debugging then return end
			local full = ModPrefix() .. key
			DPrint("press %s -> %s", full, tostring(GetBindingAction(full, true)))
		end)
	end
	if padLog.EnableGamePadButton and not InCombatLockdown() then padLog:EnableGamePadButton(true) end
	DPrint("stick buttons CVar=%s, stick index=%s, ActionButtonUseKeyDown=%s",
		tostring(GetCVar("GamePadStickAxisButtons")), tostring(RightStick()),
		tostring(GetCVar("ActionButtonUseKeyDown")))
	for n = 1, 3 do
		local x, y, len = StickState(n)
		if len then DPrint("stick %d now: x=%.2f y=%.2f len=%.2f", n, x, y, len) end
	end
	for i, ring in ipairs(rings) do
		if not hooked[i] then
			hooked[i] = true
			ring.fire:HookScript("OnClick", function(self, mouse, down)
				if debugging then
					DPrint("ring %d fire click: %s down=%s aim=%s cast=%s %s", i, tostring(mouse), tostring(down),
						tostring(self:GetAttribute("aim")), tostring(self:GetAttribute("typerelease")),
						tostring(self:GetAttribute("spell") or self:GetAttribute("item") or self:GetAttribute("macro")))
				end
			end)
			ring.button:HookScript("OnClick", function(_, mouse, down)
				if debugging then DPrint("ring %d opener click: %s down=%s", i, tostring(mouse), tostring(down)) end
			end)
			for s, slot in ipairs(ring.slots) do
				slot:HookScript("OnClick", function(self, mouse, down)
					if debugging then
						DPrint("ring %d slot %d click: %s down=%s actOnDown=%s type=%s %s", i, s, tostring(mouse),
							tostring(down), tostring(self:GetAttribute("actOnDown")), tostring(self:GetAttribute("type")),
							tostring(self:GetAttribute("spell") or self:GetAttribute("item") or self:GetAttribute("macro")))
					end
				end)
			end
		end
	end
	for _, m in ipairs(EMULATE) do DPrint("%s = %s", m[1], tostring(GetCVar(m[1]))) end
	for _, key in ipairs({ "PADRSTICKUP", "PADLSHOULDER", "PADLTRIGGER", "SHIFT-PADLSHOULDER", "CTRL-PADLSHOULDER",
			"SHIFT-PADLTRIGGER" }) do
		DPrint("%s now runs: %s", key, tostring(GetBindingAction(key, true)))
	end
end

-- Events and slash command -----------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("UPDATE_BINDINGS")
events:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
events:RegisterEvent("UPDATE_MACROS")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
events:RegisterEvent("CVAR_UPDATE")

-- Items in the rings whose data the game hasn't loaded yet (right after
-- logging in): asked for, and the rings applied again once it arrives.
local waitingItems = {}
local function RequestItems()
	for _, ring in ipairs(Rings()) do
		for s = 1, NUM_SLOTS do
			local entry = ring.slots[s]
			local id = entry and entry.type == "item" and ItemID(entry.value)
			if id and not (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id))
				and not (GetItemInfo and GetItemInfo(id)) then
				waitingItems[id] = true
				if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
			end
		end
	end
end
ns.RequestItems = RequestItems

local itemTimer
events:SetScript("OnEvent", function(_, event, arg)
	if event == "ADDON_LOADED" then
		if arg == ADDON then Rings() end
	elseif event == "CVAR_UPDATE" then
		-- (the slots copy it: see SLOT_PRE)
		if arg == "ActionButtonUseKeyDown" or arg == "ACTION_BUTTON_USE_KEY_DOWN" then ApplyAll() end
	elseif event == "GET_ITEM_INFO_RECEIVED" then
		if waitingItems[arg] then
			waitingItems[arg] = nil
			-- (several arrive together: applied once, shortly after)
			if not itemTimer then
				itemTimer = C_Timer.NewTimer(0.5, function()
					itemTimer = nil
					ApplyAll()
					if ns.RefreshEditor then ns.RefreshEditor() end
				end)
			end
		end
	elseif event == "PLAYER_LOGIN" then
		local cfg = ControllerRadialConfig
		for i = 1, MAX_RINGS do CreateRing(i, cfg) end
		RequestItems()
		ApplyAll()
	elseif event == "PLAYER_REGEN_ENABLED" then
		if pendingApply then ApplyAll() end
	elseif event == "PLAYER_ENTERING_WORLD" then
		if rings[1] and not InCombatLockdown() then
			-- Recover if a loading screen swallowed a release.
			for i = 1, MAX_RINGS do
				ClearOverrideBindings(rings[i].button)
				rings[i].frame:Hide()
			end
			CheckChanged()
		end
	else
		CheckChanged()
	end
end)

local function Status()
	for i = 1, MAX_RINGS do
		if RingHasSlots(i) then
			local data, ring = Rings()[i], rings[i]
			local key, unitSlot = OpenerKey(i)
			local held = GetBindingKey("CLICK ControllerRadialRing" .. i .. ":LeftButton")
			local where
			if key then
				local layer = ({ [0] = "", "L2 + ", "R2 + ", "L2+R2 + " })[math.floor((unitSlot - 1) / NUM_SLOTS)]
				where = ("crossbar %s%s"):format(layer, key)
			elseif held then
				where = "held key " .. held
			else
				where = ("|cffff6666not on the crossbar yet|r - /radial place %d <combo>"):format(i)
			end
			Print("ring %d (%s): %d slot(s), opens from %s", i, data.name or "?", ring and ring.numSlots or 0, where)
		end
	end
	Print("|cffffff00/radial edit|r fills rings, |cffffff00/radial place 1 l2+down|r puts an opener on the crossbar, |cffffff00/radial debug|r shows what fires, |cffffff00/radial look|r shows the look settings.")
end

SLASH_CONTROLLERRADIAL1 = "/radial"
SlashCmdList.CONTROLLERRADIAL = function(msg)
	msg = (msg or ""):lower():match("^%s*(.-)%s*$")
	local cmd, rest = msg:match("^(%S*)%s*(.-)$")
	if cmd == "apply" then
		ApplyAll()
		Print("rings re-applied.")
	elseif cmd == "edit" then
		if ns.OpenEditor then ns.OpenEditor(tonumber(rest) or 1) end
	elseif cmd == "place" then
		local i, combo = rest:match("^(%d)%s+(.+)$")
		if i then Place(tonumber(i), combo) else Place(1, rest) end
	elseif cmd == "debug" then
		Debug()
	elseif cmd == "options" then
		if ns.OpenOptions then ns.OpenOptions() end
	elseif cmd == "style" and STYLES[rest] then
		SetLook("style", rest)
	elseif cmd == "highlight" and HIGHLIGHTS[rest] then
		SetLook("highlight", rest)
	elseif cmd == "opacity" and tonumber(rest) then
		SetLook("opacity", math.max(0, math.min(100, tonumber(rest))) / 100)
	elseif cmd == "size" and tonumber(rest) then
		SetLook("scale", math.max(50, math.min(200, tonumber(rest))) / 100)
	elseif (cmd == "outline" or cmd == "camera") and (rest == "on" or rest == "off") then
		SetLook(cmd == "outline" and "outline" or "lockCamera", rest == "on")
	elseif cmd == "look" then
		local look = Look()
		Print("style %s, highlight %s, opacity %d%%, outline %s, size %d%%, camera lock %s.", look.style, look.highlight,
			look.opacity * 100, look.outline and "on" or "off", look.scale * 100, look.lockCamera and "on" or "off")
		Print("change with /radial style native|simple|none, highlight modern|classic, opacity 0-100, outline on|off, "
			.. "size 50-200, camera on|off (or in /radial edit).")
	else
		Status()
	end
end
