-- Pause (S13) and Asleep (S20), from wow_addon_notes templates/Pause.lua and research/OFF-SWITCH.md.
local SBS = SleepingBagShare

SBS.paused = false
SBS.awake = false
-- events a paused addon still takes: loading and saving
SBS.PAUSE_OK = { ADDON_LOADED = true, PLAYER_LOGIN = true, PLAYER_ENTERING_WORLD = true, PLAYER_LOGOUT = true }

-- every top-level window but the settings window; the main and log windows are the ones that keep the addon awake
SBS.PAUSE_WINDOWS = { "SleepingBagShareMain", "SleepingBagShareLogWindow", "SleepingBagShareAlert" }
SBS.AWAKE_WINDOWS = { "SleepingBagShareMain", "SleepingBagShareLogWindow" }

local held = {}
function SBS.SetPaused(on, quiet)
	on = on and true or false
	local db = SBS.DB()
	if db then db.paused = on end
	if SBS.paused == on then return end
	SBS.paused = on
	if on then
		if SBS.Sell and SBS.Sell.StopSharing then SBS.Sell.StopSharing("paused", true) end
		held = {}
		for _, name in ipairs(SBS.PAUSE_WINDOWS) do
			local f = _G[name]
			if f and f:IsShown() and not InCombatLockdown() then held[#held + 1] = f; f:Hide() end
		end
		SBS.UpdateAwake()
		if SBS.Queue then SBS.Queue.Apply() end
		SBS.Log("state", "paused")
		if not quiet then SBS.Print("paused: nothing runs and no window opens until Pause is unticked (the settings, or /sbs pause off).", true) end
	else
		for _, f in ipairs(held) do f:Show() end
		held = {}
		SBS.Log("state", "resumed")
		if not quiet then SBS.Print("resumed.", true) end
	end
	if SBS.Minimap and SBS.Minimap.Refresh then SBS.Minimap.Refresh() end
	if SBS.Settings and SBS.Settings.Refresh then SBS.Settings.Refresh() end
end

function SBS.PauseCommand(rest)
	local a = (rest or ""):lower():match("^%s*(%S*)")
	if a == "on" then SBS.SetPaused(true)
	elseif a == "off" then SBS.SetPaused(false)
	elseif a == "" then SBS.SetPaused(not SBS.paused)
	else SBS.Print("/sbs pause [on | off] (now " .. (SBS.paused and "paused" or "running") .. ")", true) end
end

-- awake: any of the addon's working windows is shown (collapsed counts); checked live a few times a second
function SBS.UpdateAwake()
	local awake = false
	if not SBS.paused then
		for _, name in ipairs(SBS.AWAKE_WINDOWS) do
			local f = _G[name]
			if f and f:IsShown() then awake = true break end
		end
	end
	if awake ~= SBS.awake then
		SBS.awake = awake
		SBS.Log("state", awake and "awake (a window is open)" or "asleep (every window closed): no adverts, wheel freed")
		if SBS.Queue then SBS.Queue.Apply() end
	end
	return awake
end
SBS.Every(0.25, function() SBS.UpdateAwake() end)

table.insert(SBS.OnLoaded, function(db) SBS.paused = db.paused and true or false end)

SBS.On("PLAYER_ENTERING_WORLD", function() -- (pause-exempt: tells the player it is paused)
	if SBS.paused then
		for _, name in ipairs(SBS.PAUSE_WINDOWS) do
			local f = _G[name]
			if f and f:IsShown() and not InCombatLockdown() then f:Hide() end
		end
		SBS.Print("is paused: nothing runs until Pause is unticked (the minimap button opens the settings; /sbs pause off).", true)
	end
end)
