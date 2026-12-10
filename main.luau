-- CLI entry point.
--   lune run main.luau -- demo
--   lune run main.luau -- session <file>
local process = require("@lune/process")
local fs = require("@lune/fs")
local API = require("./ai/api")

local function demo(api)
	api:createPart("Ground", { 0, -0.5, 0 }, { 20, 1, 20 }, { 90, 140, 90 })
	api:createPart("Tower", { -3, 2, 0 }, { 2, 5, 2 }, { 200, 120, 60 })
	api:createPart("Roof", { 2, 1, -2 }, { 4, 2, 4 }, { 180, 60, 60 })
	api:setCamera({ 6, 7, 12 }, { 0, 1, 0 }, 60)
	print(api:screenshot(320, 240).image)
end

-- Session lines: one command per line. Vectors are written like [1,2,3].
local function parseVec(s)
	if not s then
		return nil
	end
	local nums = {}
	for n in string.gmatch(s, "[-%d%.]+") do
		table.insert(nums, tonumber(n))
	end
	return nums
end

local function parseNum(s)
	return tonumber(s)
end

local function session(api, file)
	for line in string.gmatch(fs.readFile(file), "[^\r\n]+") do
		if not string.find(line, "^%s*#") and string.find(line, "%S") then
			local args = {}
			for tok in string.gmatch(line, "%S+") do
				table.insert(args, tok)
			end
			local cmd = table.remove(args, 1)
			local out
			if cmd == "tree" then
				out = api:queryTree()
			elseif cmd == "part" then
				out = api:createPart(args[1], parseVec(args[2]), parseVec(args[3]), parseVec(args[4]))
			elseif cmd == "set" then
				out = api:setProperty(args[1], args[2], parseVec(args[3]) or parseNum(args[3]))
			elseif cmd == "camera" then
				out = api:setCamera(parseVec(args[1]), parseVec(args[2]), parseNum(args[3]))
			elseif cmd == "shot" then
				out = api:screenshot(parseNum(args[1]), parseNum(args[2]))
			elseif cmd == "destroy" then
				out = api:destroy(args[1])
			elseif cmd == "input" then
				out = api:queueInput({
					kind = args[1],
					x = parseNum(args[2]),
					y = parseNum(args[3]),
					key = args[2],
					button = args[3],
				})
			elseif cmd == "step" then
				out = api:stepInput()
			elseif cmd == "run" then
				out = api:runScript(args[1])
			else
				out = { ok = false, error = "unknown command " .. tostring(cmd) }
			end
			print(cmd, out.ok and "ok" or "error", out.image or out.error or "")
		end
	end
end

local mode = process.args[1]
local api = API.new()
if mode == "demo" then
	demo(api)
elseif mode == "session" and process.args[2] then
	session(api, process.args[2])
else
	print("usage: lune run main.luau -- demo | session <file>")
end
