-- Log: every thing into or out of the addon, one timed line per event (S25). Saved in SleepingBagShareLog.
local SBS = SleepingBagShare

SBS.LOG_KINDS = {
	{ key = "money",   label = "Money",    help = "Trades: who, how much, accepted or cancelled and why; money received and totals." },
	{ key = "chatout", label = "Chat out", help = "Every say, yell and whisper the addon sent." },
	{ key = "chatin",  label = "Chat in",  help = "Whispers to you, and says or yells that set off an alert." },
	{ key = "party",   label = "Party",    help = "Invites and their result, joins, leaves, removals and why." },
	{ key = "buff",    label = "Buff",     help = "Each buyer's Well-Rested stacks as they change." },
	{ key = "bag",     label = "Bag",      help = "Placed, last call, gone, cooldown ready." },
	{ key = "tick",    label = "Ticks",    help = "What each scroll tick or key press did." },
	{ key = "state",   label = "State",    help = "Sharing on or off, paused, asleep or awake, settings changed." },
	{ key = "problem", label = "Problems", help = "Blocked actions, failed invites, trades that changed after the check." },
}

SBS.sessionEarned = 0

function SBS.Log(kind, text)
	local log = SleepingBagShareLog
	if not log then return end
	log[#log + 1] = { t = time(), k = kind, m = text }
	local db = SBS.DB()
	local max = (db and tonumber(db.logMax)) or 5000
	if #log > max + 200 then -- trim in batches so a busy log stays cheap
		local keep = {}
		for i = #log - max + 1, #log do keep[#keep + 1] = log[i] end
		for i = 1, #log do log[i] = keep[i] end
	end
	if SBS.LogWindow and SBS.LogWindow.Dirty then SBS.LogWindow.Dirty() end
end

-- blocked actions: the game's red box never names the call; these events do
local function Blocked(addon, fn)
	if addon == SBS.NAME then
		SBS.Log("problem", "the game blocked " .. tostring(fn) .. " (it needs a scroll tick or key press)")
		SBS.Print("the game blocked " .. tostring(fn), true)
	end
end
SBS.On("ADDON_ACTION_BLOCKED", Blocked)
SBS.On("ADDON_ACTION_FORBIDDEN", Blocked)
