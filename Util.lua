-- Controller Radial: pure helpers, with no game API, so they can be unit
-- tested outside the game (spec/). Loaded before Core.lua.

local _, ns = ...
local Util = {}
ns.Util = Util

Util.NUM_SLOTS = 8

-- "item:6948", "6948" or 6948 -> 6948; anything else -> nil
function Util.ItemID(v)
	return tonumber(tostring(v):match("item:(%d+)") or v)
end

-- Where slot n sits on the ring, in degrees (0 = right, 90 = up), clockwise:
-- 1 = up, 2 = right, 3 = down, 4 = left on the compass points;
-- 5 = up-right, 6 = down-right, 7 = down-left, 8 = up-left on the diagonals.
function Util.SlotAngle(n)
	if n <= 4 then return 90 - (n - 1) * 90 end
	return 45 - (n - 5) * 90
end

-- Distance between two angles in degrees, 0-180
function Util.AngleDistance(a, b)
	local d = math.abs(a - b) % 360
	if d > 180 then d = 360 - d end
	return d
end

-- The usable slot nearest the angle the stick points at, or nil.
-- usable(n) says whether slot n holds something.
function Util.NearestSlot(angle, usable, numSlots)
	local best, bestDist
	for n = 1, numSlots or Util.NUM_SLOTS do
		if usable(n) then
			local d = Util.AngleDistance(angle, Util.SlotAngle(n))
			if not bestDist or d < bestDist then best, bestDist = n, d end
		end
	end
	return best
end

-- The stick's direction in degrees, or nil when it's within the dead zone
function Util.StickAngle(x, y, len, minLen)
	if not (x and y and len) or len < (minLen or 0.12) then return nil end
	return math.deg(math.atan2(y, x))
end

-- Crossbar combos, as typed after /radial place
local BUTTON_INDEX = {
	left = 1, up = 2, right = 3, down = 4,
	square = 5, x = 5, triangle = 6, y = 6, circle = 7, b = 7, cross = 8, a = 8,
}
local LAYER = { [""] = 0, l2 = 1, lt = 1, r2 = 2, rt = 2, l2r2 = 3, ltrt = 3, both = 3 }

-- "l2+down" -> layer 1, button 4, unit slot 12 (layer * 8 + button);
-- nil when it isn't a combo
function Util.ParseCombo(combo)
	combo = (combo or ""):lower():gsub("%s", "")
	local layer, button = combo:match("^(.-)%+?([a-z]+)$")
	if not button then return nil end
	layer = layer:gsub("%+", "")
	local bar, n = LAYER[layer], BUTTON_INDEX[button]
	if not (bar and n) then return nil end
	return bar, n, bar * Util.NUM_SLOTS + n, combo
end

return Util
