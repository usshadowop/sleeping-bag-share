-- Queue: the scroll wheel (or a bound key) does the one action that needs a hardware event and is due next:
-- a whisper, accepting or cancelling a trade, removing a buyer, an advert. One action per tick.
local SBS = SleepingBagShare
local Q = {}
SBS.Queue = Q

local owner = CreateFrame("Frame")
local button = CreateFrame("Button", "SleepingBagShareTickButton", UIParent)
button:SetSize(1, 1)
button:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -50, 50)
button:RegisterForClicks("AnyDown")
button:SetScript("OnClick", function() SleepingBagShare_Tick() end)

Q.bound = false
local wantedWhileCombat = nil

-- the wheel is bound while the addon is awake and has something to do (sharing, buyers, an open trade)
function Q.Wanted()
	if SBS.paused or not SBS.awake then return false end
	return SBS.Sell and SBS.Sell.Busy() or false
end

function Q.Apply()
	local want = Q.Wanted()
	if want == Q.bound then return end
	if InCombatLockdown() then wantedWhileCombat = want return end
	ClearOverrideBindings(owner)
	if want then
		for _, k in ipairs({ "MOUSEWHEELUP", "MOUSEWHEELDOWN", "SHIFT-MOUSEWHEELUP", "SHIFT-MOUSEWHEELDOWN",
			"CTRL-MOUSEWHEELUP", "CTRL-MOUSEWHEELDOWN", "ALT-MOUSEWHEELUP", "ALT-MOUSEWHEELDOWN" }) do
			SetOverrideBindingClick(owner, true, k, "SleepingBagShareTickButton")
		end
	end
	Q.bound = want
	SBS.Log("state", want and "scroll wheel on: each tick does the next action" or "scroll wheel given back")
end

SBS.On("PLAYER_REGEN_ENABLED", function()
	if wantedWhileCombat ~= nil then wantedWhileCombat = nil; Q.Apply() end
end)
SBS.Every(0.5, function() Q.Apply() end)

-- the tick: called from a wheel tick, a key press (Bindings.xml) or /sbs tick (all hardware events)
function SleepingBagShare_Tick()
	if SBS.paused or not SBS.awake then return end -- asleep: a bound key does nothing, quietly
	local action = SBS.Sell and SBS.Sell.NextAction()
	if not action then
		local now = GetTime()
		if not Q.lastNothing or now - Q.lastNothing > 10 then SBS.Log("tick", "nothing due") end
		Q.lastNothing = now
		return
	end
	SBS.Log("tick", action.label)
	action.run()
	if SBS.Main and SBS.Main.Redraw then SBS.Main.Redraw() end
end

BINDING_NAME_SLEEPINGBAGSHARE_TICK = "Sleeping Bag Share: do the next action"
