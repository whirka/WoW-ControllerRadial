-- Loads addon files the way the game does: each gets (addon name, shared ns).
local helper = {}

function helper.load(file, ns)
	ns = ns or {}
	local chunk = assert(loadfile(file))
	chunk("ControllerRadial", ns)
	return ns
end

-- The text of a [[ ... ]] secure snippet in Core.lua, by its variable name
function helper.snippet(name)
	local f = assert(io.open("Core.lua", "r"))
	local text = f:read("*a")
	f:close()
	local body = text:match("local " .. name .. " = %[%[(.-)%]%]")
	return assert(body, name .. " not found in Core.lua")
end

-- A secure snippet compiled as a function of (self, button, down), run with
-- only what restricted code gets: the given globals plus math / tonumber / type.
function helper.compileSnippet(body, globals)
	local fn = assert(loadstring("local self, button, down = ...\n" .. body))
	local env = { math = math, tonumber = tonumber, type = type, tostring = tostring }
	for k, v in pairs(globals or {}) do env[k] = v end
	setfenv(fn, env)
	return fn
end

-- A stand-in for a secure frame handle: attributes only
function helper.frame(attributes)
	local f = { attributes = attributes or {} }
	function f:GetAttribute(k) return self.attributes[k] end
	function f:SetAttribute(k, v) self.attributes[k] = v end
	return f
end

return helper
