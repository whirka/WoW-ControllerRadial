-- The ring's secure "fire" snippet (FIRE_PRE in Core.lua), run outside the
-- game with stand-ins for the stick and the button's attributes.
local helper = require("spec.helper")
local Util = helper.load("Util.lua").Util

-- A ring button whose slots hold the given entries ({ [n] = "spell" ... })
local function FireButton(kinds)
	local attrs = { minLen = 0.12, aimLen = 0.5, stick = 2 }
	for n = 1, 8 do
		attrs["angle" .. n] = Util.SlotAngle(n)
		if kinds[n] then
			attrs["kind" .. n] = kinds[n]
			attrs["value" .. n] = "value of slot " .. n
		end
	end
	return helper.frame(attrs)
end

-- Runs the snippet with the right stick at (x, y)
local function Press(fire, button, down, x, y, shown)
	local len = math.sqrt(x * x + y * y)
	local run = helper.compileSnippet(helper.snippet("FIRE_PRE"), {
		owner = { GetFrameRef = function() return { IsShown = function() return shown ~= false end } end },
		GetGamePadState = function() return { sticks = { [2] = { x = x, y = y, len = len } } } end,
	})
	return run(fire, button, down)
end

local FULL = { "spell", "spell", "item", "macro", "spell", "spell", "spell", "spell" }

describe("the fire snippet", function()
	it("aims while the stick is held out, and casts on release", function()
		local fire = FireButton(FULL)
		-- held up-right: aims at slot 5, casts nothing yet
		assert.is_false(Press(fire, "LeftButton", true, 0.7, 0.7))
		assert.equals(5, fire:GetAttribute("aim"))
		assert.is_nil(fire:GetAttribute("typerelease"))
		-- let go (stick back in the middle): casts slot 5
		local mouse, message = Press(fire, "LeftButton", false, 0, 0)
		assert.equals("LeftButton", mouse)
		assert.equals("fire", message)
		assert.equals("spell", fire:GetAttribute("typerelease"))
		assert.equals("value of slot 5", fire:GetAttribute("spell"))
		assert.is_nil(fire:GetAttribute("aim"))
	end)

	it("sets the right attribute for items and macros", function()
		local fire = FireButton(FULL)
		Press(fire, "LeftButton", true, 0, -1) -- down: slot 3, an item
		Press(fire, "LeftButton", false, 0, 0)
		assert.equals("item", fire:GetAttribute("typerelease"))
		assert.equals("value of slot 3", fire:GetAttribute("item"))
		assert.is_nil(fire:GetAttribute("spell"))
	end)

	it("does nothing when released without aiming", function()
		local fire = FireButton(FULL)
		assert.is_false(Press(fire, "LeftButton", false, 0, 0))
		assert.is_nil(fire:GetAttribute("typerelease"))
	end)

	it("does nothing while the ring is closed", function()
		local fire = FireButton(FULL)
		assert.is_false(Press(fire, "LeftButton", true, 0, 1, false))
		assert.is_nil(fire:GetAttribute("aim"))
	end)

	it("casts a slot button's slot on release", function()
		local fire = FireButton(FULL)
		assert.is_false(Press(fire, "Slot4", true, 0, 0))
		assert.equals("fire", select(2, Press(fire, "Slot4", false, 0, 0)))
		assert.equals("value of slot 4", fire:GetAttribute("macro"))
	end)

	it("ignores an empty slot button", function()
		local fire = FireButton({ "spell" })
		assert.is_false(Press(fire, "Slot2", false, 0, 0))
	end)

	it("picks the same slot as Util.NearestSlot, all the way round", function()
		local layouts = {
			FULL,
			{ "spell", nil, "spell" },
			{ nil, nil, nil, nil, "spell", nil, nil, "spell" },
		}
		for _, kinds in ipairs(layouts) do
			local usable = function(n) return kinds[n] ~= nil end
			for deg = -180, 179, 7 do
				local fire = FireButton(kinds)
				local x, y = math.cos(math.rad(deg)), math.sin(math.rad(deg))
				Press(fire, "LeftButton", true, x, y)
				assert.equals(Util.NearestSlot(deg, usable), fire:GetAttribute("aim"),
					"different slot at " .. deg .. " degrees")
			end
		end
	end)
end)
