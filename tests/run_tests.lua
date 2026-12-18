-- Loads the addon the way the game does (every .toc file in order, each given the addon's name and a namespace),
-- fires ADDON_LOADED and PLAYER_LOGIN, then runs the test files. check(cond, text) prints ok or FAIL.
local ROOT = ROOT or "."
dofile(ROOT .. "/tests/wow_stub.lua")
local W = WOWSTUB
local failures, passes = 0, 0
function check(cond, text)
	if cond then passes = passes + 1 else failures = failures + 1; print("FAIL " .. text) end
end

local toc = io.open(ROOT .. "/SleepingBagShare/SleepingBagShare.toc"):read("*a")
W.version = toc:match("## Version:%s*(%S+)")
local ns = {}
for line in toc:gmatch("[^\r\n]+") do
	if not line:match("^##") and line:match("%.lua$") then
		local f = assert(loadfile(ROOT .. "/SleepingBagShare/" .. line))
		f("SleepingBagShare", ns)
	end
end
-- the whisper sound is never used (owner's rule)
for line in toc:gmatch("[^\r\n]+") do
	if line:match("%.lua$") then
		local src = io.open(ROOT .. "/SleepingBagShare/" .. line):read("*a")
		check(not src:find("TELL_MESSAGE"), line .. " never uses the whisper sound")
	end
end
W.fire("ADDON_LOADED", "SleepingBagShare")
W.fire("PLAYER_LOGIN")
W.fire("PLAYER_ENTERING_WORLD", true, false)
check(#W.dupNames == 0, "no two frames share a global name: " .. table.concat(W.dupNames, ", "))

for _, file in ipairs({ "selling_tests.lua", "windows_tests.lua" }) do
	print("== " .. file)
	dofile(ROOT .. "/tests/" .. file)
end
print(string.format("%d passed, %d failed", passes, failures))
TEST_FAILURES = failures
