local helper = require("spec.helper")
local Util = helper.load("Util.lua").Util

describe("Util.ItemID", function()
	it("reads item strings and numbers", function()
		assert.equals(6948, Util.ItemID("item:6948"))
		assert.equals(6948, Util.ItemID("6948"))
		assert.equals(6948, Util.ItemID(6948))
	end)

	it("returns nil for anything else", function()
		assert.is_nil(Util.ItemID("Hearthstone"))
		assert.is_nil(Util.ItemID(nil))
	end)
end)

describe("Util.SlotAngle", function()
	it("puts slots 1-4 on the compass points, clockwise from the top", function()
		assert.equals(90, Util.SlotAngle(1))
		assert.equals(0, Util.SlotAngle(2))
		assert.equals(-90, Util.SlotAngle(3))
		assert.equals(-180, Util.SlotAngle(4))
	end)

	it("puts slots 5-8 on the diagonals", function()
		assert.equals(45, Util.SlotAngle(5))
		assert.equals(-45, Util.SlotAngle(6))
		assert.equals(-135, Util.SlotAngle(7))
		assert.equals(-225, Util.SlotAngle(8))
	end)

	it("gives every slot its own direction", function()
		local seen = {}
		for n = 1, 8 do
			local a = Util.SlotAngle(n) % 360
			assert.is_nil(seen[a], "two slots at " .. a)
			seen[a] = true
		end
	end)
end)

describe("Util.AngleDistance", function()
	it("wraps around", function()
		assert.equals(20, Util.AngleDistance(170, -170))
		assert.equals(0, Util.AngleDistance(180, -180))
		assert.equals(90, Util.AngleDistance(0, 270))
	end)
end)

describe("Util.NearestSlot", function()
	local all = function() return true end

	it("picks the slot the stick points at", function()
		assert.equals(1, Util.NearestSlot(90, all))   -- up
		assert.equals(2, Util.NearestSlot(0, all))    -- right
		assert.equals(3, Util.NearestSlot(-90, all))  -- down
		assert.equals(4, Util.NearestSlot(180, all))  -- left
		assert.equals(5, Util.NearestSlot(40, all))   -- up-right
		assert.equals(8, Util.NearestSlot(130, all))  -- up-left
		assert.equals(7, Util.NearestSlot(-130, all)) -- down-left
	end)

	it("skips empty slots", function()
		local onlyDown = function(n) return n == 3 end
		assert.equals(3, Util.NearestSlot(90, onlyDown))
	end)

	it("returns nil for an empty ring", function()
		assert.is_nil(Util.NearestSlot(0, function() return false end))
	end)
end)

describe("Util.StickAngle", function()
	it("is nil inside the dead zone", function()
		assert.is_nil(Util.StickAngle(0.05, 0, 0.05))
		assert.is_nil(Util.StickAngle(nil, nil, nil))
	end)

	it("gives the direction in degrees", function()
		assert.near(90, Util.StickAngle(0, 1, 1), 1e-9)
		assert.near(0, Util.StickAngle(1, 0, 1), 1e-9)
		assert.near(180, Util.StickAngle(-1, 0, 1), 1e-9)
	end)
end)

describe("Util.ParseCombo", function()
	it("reads a button on its own", function()
		local layer, button, unitSlot = Util.ParseCombo("down")
		assert.same({ 0, 4, 4 }, { layer, button, unitSlot })
	end)

	it("reads the trigger layers", function()
		assert.equals(12, select(3, Util.ParseCombo("l2+down")))
		assert.equals(22, select(3, Util.ParseCombo("r2+triangle")))
		assert.equals(25, select(3, Util.ParseCombo("l2r2+left")))
	end)

	it("ignores case and spaces, and knows Xbox names", function()
		assert.equals(12, select(3, Util.ParseCombo(" L2 + Down ")))
		assert.equals(16, select(3, Util.ParseCombo("lt+a")))
		assert.equals(16, select(3, Util.ParseCombo("l2+cross")))
	end)

	it("returns the combo tidied up", function()
		assert.equals("l2+down", select(4, Util.ParseCombo(" L2 + Down ")))
	end)

	it("refuses what isn't a combo", function()
		assert.is_nil(Util.ParseCombo(""))
		assert.is_nil(Util.ParseCombo(nil))
		assert.is_nil(Util.ParseCombo("l2"))
		assert.is_nil(Util.ParseCombo("l1+down"))
		assert.is_nil(Util.ParseCombo("l2+start"))
	end)
end)
