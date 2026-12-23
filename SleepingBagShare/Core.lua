-- Core: the namespace, saved settings, the event bus, timers, chat helpers and the slash command.
local ADDON_NAME = ...
local SBS = {}
_G.SleepingBagShare = SBS
SBS.NAME = ADDON_NAME or "SleepingBagShare"
SBS.TITLE = "Sleeping Bag Share"

SBS.DEFAULTS = {
	paused = false,
	showMinimap = true,
	minimapAngle = 220,
	-- the bag
	bagItem = "Cozy Sleeping Bag",
	bagSpell = "Unroll Bag",
	bagMinutes = 20,
	cooldownMinutes = 60,
	lastCallMinutes = 5,
	lastCallAdvert = true,
	standAfterPlacing = true,
	-- selling
	priceSilver = 30,
	seats = 4,
	spotAdjust = 0,
	tradeWait = 30,
	shortDelay = 2,
	refusePvp = true,
	waitBuyerAccept = true,
	inviteOnTrade = true,
	inviteReplyWhisper = "Please trade me and I'll invite you.",
	pvpWhisper = "Sorry for some reason being pvp flagged blocks sleeping bag shares with non pvp flagged players",
	shortWhisper = "30s to cozy up please, I'm not some cheap wh***",
	-- adverts
	saySeconds = 60,
	useYell = true,
	yellMinutes = 5,
	sayText = "Cozy Sleeping Bag by the fire: +3% XP for 2 hours. Trade me {price} for an invite. {spots} spots left.",
	yellText = "Sleeping bag rest for sale at my fire: +3% XP for 2 hours, {price}. Trade me for an invite!",
	demonExtra = true,
	demonText = "Free backrubs with bag purchase from {demon}!",
	lastCallText = "Last call: my sleeping bag closes in {minutes} min.",
	-- the two comeback buttons on the main window, said in /say on a click
	reply1Label = "Same as mage",
	reply1Text = "How is this different than Mages charging for free ports and water?",
	reply2Label = "Win win win",
	reply2Text = "Worst case scenario someone gets mad and starts offering a bag for free so its a win win win, more bags, I get paid sometimes, and someone gets to feel good about undercutting me.",
	-- removing buyers
	buffName = "Well-Rested",
	maxStacks = 3,
	graceMinutes = 1,
	restedMinutes = 5,
	neverRestedWarn = 7,
	neverRestedMinutes = 10,
	-- alerts
	alertWhispers = true,
	alertWords = "bot",
	alertSound = true,
	-- log
	logMax = 5000,
	-- windows
	windows = {},
	layouts = {},
	totalEarned = 0,
}

-- the shortest gaps the addon will use, whatever the settings say
SBS.MIN_SAY = 30
SBS.MIN_YELL = 2

local db
function SBS.DB() return db end

local function FillDefaults(t, defaults)
	for k, v in pairs(defaults) do
		if t[k] == nil then
			if type(v) == "table" then t[k] = {} else t[k] = v end
		end
	end
end

-- event bus: SBS.On(event, fn); every handler is skipped while paused unless the event is in PAUSE_OK
local handlers = {}
local ev = CreateFrame("Frame")
SBS.eventFrame = ev
ev:SetScript("OnEvent", function(_, event, ...)
	if SBS.paused and not (SBS.PAUSE_OK and SBS.PAUSE_OK[event]) then return end
	local list = handlers[event]
	if not list then return end
	for i = 1, #list do list[i](...) end
end)
function SBS.On(event, fn)
	if not handlers[event] then
		handlers[event] = {}
		ev:RegisterEvent(event)
	end
	table.insert(handlers[event], fn)
end

-- timers: SBS.Every(seconds, fn), run from one OnUpdate; skipped while paused
local timers = {}
function SBS.Every(seconds, fn) timers[#timers + 1] = { every = seconds, fn = fn, next = 0 } end
ev:SetScript("OnUpdate", function()
	if SBS.paused then return end
	local now = GetTime()
	for i = 1, #timers do
		local t = timers[i]
		if now >= t.next then t.next = now + t.every; t.fn(now) end
	end
end)

-- helpers
function SBS.Money(copper)
	copper = math.floor(tonumber(copper) or 0)
	local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
	local parts = {}
	if g > 0 then parts[#parts + 1] = g .. "g" end
	if s > 0 then parts[#parts + 1] = s .. "s" end
	if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
	return table.concat(parts, " ")
end

function SBS.Price() return math.floor((tonumber(db and db.priceSilver) or 30) * 100) end

function SBS.Clock(seconds)
	seconds = math.max(0, math.floor(seconds or 0))
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

function SBS.Accessible(v)
	if issecretvalue and issecretvalue(v) then return false end
	if canaccessvalue and not canaccessvalue(v) then return false end
	return true
end

-- Print: a line in the chat frame. Quiet while asleep (S20) unless it answers the player's own act this frame.
local askedAt = -1
function SBS.Asked() askedAt = GetTime() end
function SBS.Print(text, always)
	if not always and not SBS.awake and askedAt ~= GetTime() then return end
	DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Sleeping Bag Share|r: " .. tostring(text))
end

function SBS.Version()
	local get = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
	return (get and get(SBS.NAME, "Version")) or "?"
end

-- chat out: only ever called inside a wheel tick or key press (SendChatMessage needs a hardware event)
function SBS.Send(text, chatType, target)
	local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
	send(text, chatType, nil, target)
	SBS.Log("chatout", chatType .. (target and (" to " .. target) or "") .. ": " .. text)
end

SBS.On("ADDON_LOADED", function(name)
	if name ~= SBS.NAME then return end
	SleepingBagShareDB = SleepingBagShareDB or {}
	db = SleepingBagShareDB
	FillDefaults(db, SBS.DEFAULTS)
	db.settingsVersion = db.settingsVersion or 1
	if db.pvpWhisper == "Sorry, you are PvP flagged and flagged players cannot share my bag. Unflag and trade me again!" then db.pvpWhisper = SBS.DEFAULTS.pvpWhisper end -- 0.6.0's text, replaced by the owner's
	SleepingBagShareLog = SleepingBagShareLog or {}
	if SBS.OnLoaded then for _, fn in ipairs(SBS.OnLoaded) do fn(db) end end
end)
SBS.OnLoaded = {}

SBS.On("PLAYER_LOGIN", function()
	if SBS.OnLogin then for _, fn in ipairs(SBS.OnLogin) do fn(db) end end
end)
SBS.OnLogin = {}

-- the slash command
SLASH_SLEEPINGBAGSHARE1 = "/sbs"
SlashCmdList.SLEEPINGBAGSHARE = function(msg)
	SBS.Asked()
	local word, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
	word = (word or ""):lower()
	if SBS.paused and word ~= "pause" and word ~= "settings" and word ~= "version" and word ~= "help" and word ~= "log" then
		SBS.Settings.Open()
		SBS.Print("paused: untick Pause in the settings, or /sbs pause off.")
		return
	end
	if word == "" or word == "show" then SBS.Main.Toggle()
	elseif word == "settings" or word == "options" then SBS.Settings.Toggle()
	elseif word == "log" then SBS.LogWindow.Toggle()
	elseif word == "pause" then SBS.PauseCommand(rest)
	elseif word == "stop" then SBS.Sell.StopSharing("/sbs stop")
	elseif word == "tick" then SleepingBagShare_Tick()
	elseif word == "windows" then
		if rest == "minimize" then SBS.UI.MinimizeAll(true) elseif rest == "expand" then SBS.UI.MinimizeAll(false)
		else SBS.Print("/sbs windows minimize | expand") end
	elseif word == "layout" then SBS.UI.LayoutCommand(rest)
	elseif word == "version" then SBS.Print("version " .. SBS.Version())
	else
		SBS.Print("/sbs (main window), /sbs settings, /sbs log, /sbs pause [on|off], /sbs stop, /sbs windows minimize|expand, /sbs layout save|load|delete <name>, /sbs version")
	end
end
