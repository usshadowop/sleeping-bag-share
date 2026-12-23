-- Sell: the bag and its timer, adverts, the trade check, invites, buyers' buffs and removing them.
-- Everything that needs a hardware event is offered to the tick queue through Sell.NextAction().
local SBS = SleepingBagShare
local S = {}
SBS.Sell = S

S.sharing = false
S.trade = nil          -- the open trade, while it is open (and 3 s after it closes)
S.whisper = nil        -- { to =, text = } waiting for the next tick
S.whisperQueue = {}    -- more whispers behind it
function S.QueueWhisper(to, text)
	if not text or text == "" then return end
	if not S.whisper then S.whisper = { to = to, text = text } else table.insert(S.whisperQueue, { to = to, text = text }) end
end
S.nextSay, S.nextYell = 0, 0
S.lastCallDue = false
local db

table.insert(SBS.OnLoaded, function(d)
	db = d
	db.bag = db.bag or {}
	db.buyers = db.buyers or {}
	S.buyers = db.buyers
end)
S.buyers = {}

local function now() return time() end
local function D() return db or SBS.DB() end

----------------------------------------------------------------------------------------------------------------------
-- the bag
----------------------------------------------------------------------------------------------------------------------
function S.FindBagItem()
	local name = D().bagItem
	local last = (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4)
	for bag = 0, last do
		local n = C_Container.GetContainerNumSlots(bag) or 0
		for slot = 1, n do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.hyperlink and info.hyperlink:find("[" .. name .. "]", 1, true) then
				return info.itemID, bag, slot
			end
		end
	end
end

-- seconds until the bag can be placed again (0 = ready), from the item's own cooldown when it can be read
function S.CooldownLeft()
	local id = S.FindBagItem()
	if id and C_Container.GetItemCooldown then
		local start, duration = C_Container.GetItemCooldown(id)
		if start and duration and SBS.Accessible(start) and duration > 1.5 and start > 0 then
			return math.max(0, start + duration - GetTime())
		elseif start then
			return 0
		end
	end
	local b = D().bag
	if b.placedAt then return math.max(0, b.placedAt + D().cooldownMinutes * 60 - now()) end
	return 0
end

-- "none", "down", "lastcall" or "gone"
function S.BagState()
	local b = D().bag
	if not b.placedAt then return "none" end
	local left = b.placedAt + D().bagMinutes * 60 - now()
	if left <= 0 then return "gone", 0 end
	if left <= D().lastCallMinutes * 60 then return "lastcall", left end
	return "down", left
end

function S.Placed()
	local b = D().bag
	if b.placedAt and now() - b.placedAt < 30 then return end -- seen twice (cast and cooldown)
	D().bag = { placedAt = now() } -- readyAlerted starts empty again
	S.nextSay, S.nextYell = 0, 0
	S.lastCallDue = false
	S.standDue = D().standAfterPlacing and true or false
	SBS.Log("bag", "placed: down for " .. D().bagMinutes .. " min, last call at " .. D().lastCallMinutes .. " min left")
	if not S.sharing and S.clickedAt and now() - S.clickedAt < 30 then S.SetSharing(true, "bag placed") end -- placed by hand: timers only, no selling
end

function S.SetSharing(on, why)
	if S.sharing == on then return end
	S.sharing = on
	SBS.Log("state", (on and "sharing on" or "sharing off") .. (why and (" (" .. why .. ")") or ""))
	SBS.Queue.Apply()
	if SBS.Main and SBS.Main.Redraw then SBS.Main.Redraw() end
end

-- the Share my bag button was clicked (after the secure click used the item, if it was set to)
function S.ShareClicked()
	SBS.Asked()
	if S.sharing then S.StopSharing("Stop sharing clicked") return end
	local state = S.BagState()
	if state == "down" then
		S.SetSharing(true, "bag already down")
	elseif state == "lastcall" then
		SBS.Print("the bag is in its last call: not selling any more.")
	else
		S.clickedAt = now()
		S.SetSharing(true, "Share my bag clicked: placing the bag")
	end
end

function S.StopSharing(why, quiet)
	S.SetSharing(false, why)
	if not quiet then SBS.Print("stopped sharing. Buyers in the party keep their timers.") end
end

SBS.On("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spellID)
	if unit ~= "player" or not spellID then return end
	local name = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)) or (GetSpellInfo and GetSpellInfo(spellID))
	if name == D().bagSpell then S.Placed() end
end)
local function CastStopped(unit, _, spellID)
	if unit ~= "player" or not spellID then return end
	local name = (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)) or (GetSpellInfo and GetSpellInfo(spellID))
	if name == D().bagSpell and S.clickedAt and now() - S.clickedAt < 30 then
		SBS.Log("bag", "placing the bag was interrupted: click Share my bag again")
		S.clickedAt = nil
		S.SetSharing(false, "placing interrupted")
	end
end
SBS.On("UNIT_SPELLCAST_INTERRUPTED", CastStopped)
SBS.On("UNIT_SPELLCAST_FAILED", CastStopped)
-- fallback: the item's cooldown started right after a click
SBS.On("BAG_UPDATE_COOLDOWN", function()
	if not (S.clickedAt and now() - S.clickedAt < 30) then return end
	local state = S.BagState()
	if state == "down" or state == "lastcall" then return end
	if S.CooldownLeft() > (D().cooldownMinutes * 60) - 40 then S.Placed() end
end)

----------------------------------------------------------------------------------------------------------------------
-- the party
----------------------------------------------------------------------------------------------------------------------
function S.Members() return (IsInGroup and IsInGroup()) and math.max(1, GetNumGroupMembers()) or 1 end
function S.Spots()
	local seats = math.min(4, math.max(0, tonumber(D().seats) or 4))
	local adjust = math.min(0, math.max(-4, math.floor(tonumber(D().spotAdjust) or 0)))
	local pending = 0 -- invited, not in the party yet: their seat is taken
	for _, b in pairs(S.buyers) do if not b.joinedAt then pending = pending + 1 end end
	return math.max(0, math.min(seats, 5 - S.Members() - pending) + adjust)
end

-- the spot counter on the main window: 0 to -4, taken off the open spots
function S.AdjustSpots(delta)
	local before = S.Spots()
	D().spotAdjust = math.min(0, math.max(-4, (tonumber(D().spotAdjust) or 0) + delta))
	SBS.Log("state", "spot counter " .. D().spotAdjust .. ": " .. S.Spots() .. " open spots")
	if before == 0 and S.Spots() > 0 then S.nextSay = 0 end
	if SBS.Settings and SBS.Settings.Refresh then SBS.Settings.Refresh() end
end

local function Short(name) return name and (name:match("^([^%-]+)") or name) end

function S.UnitFor(name)
	for i = 1, 4 do
		local u = "party" .. i
		if UnitExists(u) and Short(UnitName(u)) == name then return u end
	end
end

function S.Stacks(unit)
	local want = D().buffName
	if C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
		local a = C_UnitAuras.GetAuraDataBySpellName(unit, want, "HELPFUL")
		if a then
			local n = a.applications
			if not SBS.Accessible(n) then return 1 end
			return math.max(1, n or 1)
		end
		return 0
	end
	for i = 1, 40 do
		local a = C_UnitAuras.GetAuraDataByIndex(unit, i, "HELPFUL")
		if not a then break end
		if SBS.Accessible(a.name) and a.name == want then return math.max(1, a.applications or 1) end
	end
	return 0
end

local wasFull = false
local function Roster()
	local t = now()
	for name, b in pairs(S.buyers) do
		local unit = S.UnitFor(name)
		if unit and not b.joinedAt then
			b.joinedAt = t
			SBS.Log("party", name .. " joined")
		elseif not unit and b.joinedAt then
			SBS.Log("party", name .. (b.removing and (" removed (" .. b.removing .. ")") or " left the party"))
			S.buyers[name] = nil
		end
	end
	local full = S.Spots() == 0
	if wasFull and not full then
		S.nextSay = 0
		SBS.Log("party", "a spot opened: advertising again")
	end
	wasFull = full
	if SBS.Main and SBS.Main.Redraw then SBS.Main.Redraw() end
end
SBS.On("GROUP_ROSTER_UPDATE", Roster)

-- invite failures come back as system lines
local function Pattern(fmt)
	if not fmt then return nil end
	return fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%s", "(.+)"):gsub("%%%%d", "%%d+")
end
SBS.On("CHAT_MSG_SYSTEM", function(msg)
	if not SBS.Accessible(msg) then return end
	for _, g in ipairs({ "ERR_ALREADY_IN_GROUP_S", "ERR_DECLINE_GROUP_S", "ERR_BAD_PLAYER_NAME_S" }) do
		local p = Pattern(_G[g])
		local who = p and msg:match(p)
		if who and S.buyers[Short(who)] and not S.buyers[Short(who)].joinedAt then
			SBS.Log("problem", "invite to " .. who .. " failed: " .. msg .. " (they paid " .. SBS.Money(S.buyers[Short(who)].paid) .. ")")
			SBS.Alerts.Show("Invite failed", who, msg .. "\nThey paid " .. SBS.Money(S.buyers[Short(who)].paid) .. ": invite again or refund.")
			return
		end
	end
end)

-- the PvP flag of a player by name, from any unit the game shows them as (target, mouseover, focus, a nameplate);
-- nil when they are on none of them
function S.FlaggedByName(name)
	local units = { "target", "mouseover", "focus" }
	for i = 1, 40 do units[#units + 1] = "nameplate" .. i end
	for _, u in ipairs(units) do
		if UnitExists(u) and Short(UnitName(u)) == name then
			local f = UnitIsPVP(u)
			if SBS.Accessible(f) then return f and true or false end
		end
	end
	return nil
end

function S.Invite(name, fullName, paid)
	if D().refusePvp and S.FlaggedByName(name) then
		SBS.Log("problem", name .. " paid " .. SBS.Money(paid) .. " but is PvP flagged now: not invited, refund them")
		S.QueueWhisper(fullName, D().pvpWhisper)
		SBS.Alerts.Show("Paid, PvP flagged", name, "They paid " .. SBS.Money(paid) .. " and flagged before the invite. Not invited: refund them.")
		return
	end
	if S.Spots() <= 0 then
		SBS.Log("problem", name .. " paid " .. SBS.Money(paid) .. " but the party is full: refund or invite later")
		SBS.Alerts.Show("Paid, party full", name, "They paid " .. SBS.Money(paid) .. " but the party is full.")
		return
	end
	S.buyers[name] = { paid = paid, invitedAt = now(), full = fullName, unpaid = (paid == 0) or nil }
	local invite = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
	invite(fullName)
	SBS.Log("party", "invited " .. fullName .. (paid > 0 and (" (paid " .. SBS.Money(paid) .. ")") or " on opening the trade (not paid yet)"))
end

----------------------------------------------------------------------------------------------------------------------
-- the trade
----------------------------------------------------------------------------------------------------------------------
local function MyItemsInWindow()
	for i = 1, (MAX_TRADE_ITEMS or 7) - 1 do -- the last slot is "will not be traded"
		local name = GetTradePlayerItemInfo(i)
		if name then return true end
	end
	return (GetPlayerTradeMoney() or 0) > 0
end

function S.Verdict()
	local tr = S.trade
	if not tr or tr.closed then return nil end
	if tr.refuse then return "cancel", tr.refuse end
	if tr.pvp then return "cancel", "they are PvP flagged" end
	if tr.pvpUnknown then return "cancel", "their PvP flag could not be read" end
	if MyItemsInWindow() then return "cancel", "something of yours is in the window" end
	local money = tr.money or 0
	if money >= SBS.Price() then
		-- accept only after the buyer has: then the trade completes the moment we accept, with the flag read just
		-- before, so nobody can flag between our accept and the money arriving
		if D().waitBuyerAccept and not tr.targetAccepted then
			if GetTime() - tr.opened >= D().tradeWait then return "cancel", "they did not click Trade in " .. D().tradeWait .. " s" end
			return "wait", "waiting for " .. tr.who .. " to click Trade"
		end
		return "accept"
	end
	if GetTime() - tr.opened >= D().tradeWait then return "cancel", "under " .. SBS.Money(SBS.Price()) .. " after " .. D().tradeWait .. " s" end
	return "wait"
end

SBS.On("TRADE_SHOW", function()
	if not S.sharing then return end -- not selling: the trade is yours to handle
	local name, realm = UnitName("NPC")
	local tr = { who = name or "?", full = (realm and realm ~= "") and (name .. "-" .. realm) or name,
		opened = GetTime(), moneyBefore = GetMoney(), money = 0, lastChange = GetTime() }
	local state = S.BagState()
	if state ~= "down" then
		tr.refuse = (state == "lastcall") and "the bag is in its last call" or "the bag is not down"
	elseif S.Spots() <= 0 then
		tr.refuse = "the party is full"
	end
	S.trade = tr
	S.CheckPvp(tr)
	-- invite as soon as the trade opens (owner, 2026-12-23), never a flagged or unreadable one; removed if they close
	-- the trade without paying
	if D().inviteOnTrade and not (tr.refuse or tr.pvp or tr.pvpUnknown) and not S.buyers[tr.who] then
		S.Invite(tr.who, tr.full, 0)
	end
	SBS.Log("money", "trade opened by " .. tr.who .. (tr.refuse and (": will cancel, " .. tr.refuse) or ""))
	SBS.Queue.Apply()
end)

-- PvP flagged buyers cannot share the bag (owner, 2026-12-23): checked on the trade partner ("NPC") while the trade
-- is open, so they never pay. UnitIsPVP can be secret for a restricted unit [doc]: then it cannot be told, and is logged.
function S.CheckPvp(tr)
	if not D().refusePvp or tr.pvp or tr.refuse then return end
	local flagged = UnitIsPVP("NPC")
	if not SBS.Accessible(flagged) then
		-- cannot tell: never take the money (owner, 2026-12-23: no money from, and no invite for, a flagged player)
		if not tr.pvpUnknown then
			tr.pvpUnknown = true
			SBS.Log("problem", "could not read whether " .. tr.who .. " is PvP flagged: the trade will be cancelled")
		end
		return
	end
	local ffa = UnitIsPVPFreeForAll and UnitIsPVPFreeForAll("NPC")
	if flagged or (SBS.Accessible(ffa) and ffa) then
		tr.pvp = true
		SBS.Log("money", tr.who .. " is PvP flagged: the trade will be cancelled")
		if D().pvpWhisper ~= "" then S.QueueWhisper(tr.full, D().pvpWhisper) end
	end
end

-- an invite to you while sharing: declined, and told to trade instead (owner, 2026-12-23)
SBS.On("PARTY_INVITE_REQUEST", function(name)
	if not S.sharing or not SBS.Accessible(name) then return end
	if DeclineGroup then DeclineGroup() end
	if StaticPopup_Hide then StaticPopup_Hide("PARTY_INVITE") end
	SBS.Log("party", "declined an invite from " .. name .. ": told to trade instead")
	S.QueueWhisper(name, D().inviteReplyWhisper)
end)

SBS.On("TRADE_ACCEPT_UPDATE", function(player, target)
	local tr = S.trade
	if not tr then return end
	if tr.playerAccepted and player == 0 then SBS.Log("money", "the trade changed: your accept was reset, checking again") end
	tr.playerAccepted = (player == 1)
	tr.targetAccepted = (target == 1)
end)

local function Complete()
	local tr = S.trade
	if not tr or tr.done then return end
	tr.done = true
	local amount = math.max(tr.money or 0, GetMoney() - tr.moneyBefore)
	D().totalEarned = (D().totalEarned or 0) + amount
	SBS.sessionEarned = SBS.sessionEarned + amount
	SBS.Log("money", "+" .. SBS.Money(amount) .. " from " .. tr.who .. " (session " .. SBS.Money(SBS.sessionEarned) .. ", all time " .. SBS.Money(D().totalEarned) .. ")")
	local b = S.buyers[tr.who]
	if b then
		b.paid, b.unpaid = amount, nil -- invited when the trade opened
	else
		S.Invite(tr.who, tr.full, amount)
	end
	S.trade = nil
end

SBS.On("UI_INFO_MESSAGE", function(_, msg)
	if S.trade and msg == ERR_TRADE_COMPLETE then Complete() end
end)
SBS.On("PLAYER_MONEY", function()
	local tr = S.trade
	if tr and tr.closed and GetMoney() - tr.moneyBefore >= SBS.Price() then Complete() end
end)
SBS.On("TRADE_CLOSED", function()
	local tr = S.trade
	if tr and not tr.closed then tr.closed = GetTime() end
end)

-- every 0.2 s: watch the buyer's money, the short-money whisper, and the trade's end
SBS.Every(0.2, function()
	local tr = S.trade
	if not tr then return end
	local t = GetTime()
	if tr.closed then
		if t - tr.closed > 3 then
			if not tr.done then
				SBS.Log("money", "trade with " .. tr.who .. " closed without payment")
				local b = S.buyers[tr.who]
				if b and b.unpaid then b.noPay = true end
			end
			S.trade = nil
		end
		return
	end
	local money = GetTargetTradeMoney() or 0
	if money ~= tr.money then
		SBS.Log("money", tr.who .. " put in " .. SBS.Money(money))
		if tr.checkedOk and money < SBS.Price() then SBS.Log("problem", tr.who .. " lowered the money after the check") end
		tr.money, tr.lastChange = money, t
	end
	S.CheckPvp(tr)
	local verdict = S.Verdict()
	tr.checkedOk = (verdict == "accept")
	if not tr.whispered and not tr.refuse and not tr.pvp and money > 0 and money < SBS.Price() and t - tr.lastChange >= D().shortDelay then
		tr.whispered = true
		S.QueueWhisper(tr.full, D().shortWhisper)
		SBS.Log("money", tr.who .. " offered " .. SBS.Money(money) .. ": whisper queued")
	end
end)

----------------------------------------------------------------------------------------------------------------------
-- buyers: buff stacks and when to remove them
----------------------------------------------------------------------------------------------------------------------
-- returns the reason a buyer is due to be removed, or nil
function S.KickReason(name, b)
	if not b.joinedAt and not b.invitedAt then return nil end
	local t, d = now(), D()
	if b.pvp then return "PvP flagged" end
	if b.noPay then return "closed the trade without paying" end
	if b.maxedAt and t - b.maxedAt >= d.graceMinutes * 60 then return "maxed" end
	if b.firstStackAt and t - b.firstStackAt >= d.restedMinutes * 60 then return d.restedMinutes .. " min since the first stack" end
	if not b.firstStackAt and t - b.invitedAt >= d.neverRestedMinutes * 60 then return "never lay down in " .. d.neverRestedMinutes .. " min" end
	return nil
end

SBS.Every(1, function()
	local t = now()
	for name, b in pairs(S.buyers) do
		local unit = S.UnitFor(name)
		if unit then
			if not b.joinedAt then b.joinedAt = t end
			-- a buyer who is (or becomes) PvP flagged cannot share the bag: whisper, then remove (owner, 2026-12-23)
			if D().refusePvp and not b.pvp then
				local flagged = UnitIsPVP(unit)
				if SBS.Accessible(flagged) and flagged then
					b.pvp, b.pvpWhisperDue = true, D().pvpWhisper ~= ""
					SBS.Log("party", name .. " is PvP flagged: whisper, then removed")
				end
			end
			local stacks = S.Stacks(unit)
			if stacks ~= (b.stacks or 0) then
				SBS.Log("buff", name .. ": " .. D().buffName .. " " .. stacks)
				b.stacks = stacks
			end
			if stacks >= 1 and not b.firstStackAt then b.firstStackAt = t end
			if stacks >= D().maxStacks and not b.maxedAt then
				b.maxedAt = t
				SBS.Log("buff", name .. " is maxed: removed after " .. D().graceMinutes .. " min")
			end
			if not b.firstStackAt and not b.warned and t - b.invitedAt >= D().neverRestedWarn * 60 then
				b.warned = true
				SBS.Log("party", name .. " has not lain down in " .. D().neverRestedWarn .. " min")
				SBS.Alerts.Show("Not resting", name, name .. " has been in the party " .. D().neverRestedWarn .. " min without lying down. Removed at " .. D().neverRestedMinutes .. " min.")
			end
		elseif not b.joinedAt and t - b.invitedAt > 180 then
			SBS.Log("party", "invite to " .. name .. " ran out (paid " .. SBS.Money(b.paid) .. ")")
			S.buyers[name] = nil
		end
	end
	-- the bag's timer
	local state, left = S.BagState()
	local bag = D().bag
	if state == "lastcall" and not bag.lastCallLogged then
		bag.lastCallLogged = true
		S.lastCallDue = S.sharing and D().lastCallAdvert
		SBS.Log("bag", "last call: " .. SBS.Clock(left) .. " left, no new trades")
	elseif state == "gone" and not bag.goneLogged then
		bag.goneLogged = true
		SBS.Log("bag", "the bag is gone")
		if S.sharing then S.SetSharing(false, "the bag is gone") end
	end
	-- ready again (owner, 2026-12-23: tell me whenever the addon is on): the item's own cooldown running out, however
	-- the bag was placed; or, after a /reload or login, a bag placed earlier whose cooldown ended meanwhile
	local cd = S.CooldownLeft()
	local ran = S.lastCooldown and S.lastCooldown > 0 and cd <= 0
	local missed = bag.placedAt and not bag.readyAlerted and cd <= 0 and state == "gone"
	S.lastCooldown = cd
	if (ran or missed) and not bag.readyAlerted then
		bag.readyAlerted = true
		SBS.Log("bag", "cooldown over: the bag can be placed again")
		SBS.Alerts.Show("Sleeping bag ready", nil, "Your Cozy Sleeping Bag is off cooldown: place it again with Share my bag.")
	end
end)

----------------------------------------------------------------------------------------------------------------------
-- the next action for the tick queue
----------------------------------------------------------------------------------------------------------------------
local function Fill(text)
	local _, left = S.BagState()
	local minutes = math.ceil((left or 0) / 60)
	return (text:gsub("{price}", SBS.Money(SBS.Price())):gsub("{spots}", tostring(S.Spots())):gsub("{minutes}", tostring(minutes)))
end

-- a demon out (a warlock's pet): its own name, else nil
function S.Demon()
	if not UnitExists("pet") then return nil end
	local kind = UnitCreatureType("pet")
	if not (SBS.Accessible(kind) and kind == (DEMON or "Demon")) then return nil end
	local name = UnitName("pet")
	if not SBS.Accessible(name) then return nil end
	return name
end

-- the advert, with the demon's backrubs added while a demon is out
local function Advert(text)
	local line = Fill(text)
	local demon = D().demonExtra and S.Demon()
	if demon then line = line .. " " .. (D().demonText:gsub("{demon}", demon)) end
	return line
end

function S.Busy()
	return S.sharing or next(S.buyers) ~= nil or S.trade ~= nil or S.whisper ~= nil
end

function S.NextAction()
	local d = D()
	if S.whisper then
		local w = S.whisper
		return { label = "whisper " .. w.to, run = function() S.whisper = table.remove(S.whisperQueue, 1); SBS.Send(w.text, "WHISPER", w.to) end }
	end
	if S.standDue then
		return { label = "stand up", run = function()
			S.standDue = false
			local emote = (C_ChatInfo and C_ChatInfo.PerformEmote) or DoEmote
			emote("STAND")
			SBS.Log("bag", "stood up after placing the bag, so people can see you")
		end }
	end
	local tr = S.trade
	if tr and not tr.closed then
		local verdict, why = S.Verdict()
		if verdict == "accept" and not tr.playerAccepted then
			return { label = "accept trade from " .. tr.who .. " (" .. SBS.Money(tr.money) .. ")", run = function()
				S.CheckPvp(tr) -- read the flag once more, right before the money is taken
				if tr.pvp or tr.pvpUnknown then
					CancelTrade(); tr.closed = GetTime()
					SBS.Log("money", "cancelled trade with " .. tr.who .. ": PvP flag at the last check")
					return
				end
				AcceptTrade()
				SBS.Log("money", "accepted trade from " .. tr.who .. " for " .. SBS.Money(tr.money))
			end }
		elseif verdict == "cancel" then
			return { label = "cancel trade with " .. tr.who .. " (" .. why .. ")", run = function()
				CancelTrade()
				tr.closed = GetTime()
				SBS.Log("money", "cancelled trade with " .. tr.who .. ": " .. why)
			end }
		end
	end
	for name, b in pairs(S.buyers) do
		if b.pvpWhisperDue then
			return { label = "whisper " .. name .. " (PvP flagged)", run = function()
				b.pvpWhisperDue = false
				SBS.Send(d.pvpWhisper, "WHISPER", b.full or name)
			end }
		end
	end
	for name, b in pairs(S.buyers) do
		local reason = S.KickReason(name, b)
		if reason and not b.removing then
			if not UnitIsGroupLeader("player") then
				if not b.notLeaderLogged then b.notLeaderLogged = true; SBS.Log("problem", "cannot remove " .. name .. ": you are not the party leader") end
			else
				return { label = "remove " .. name .. " (" .. reason .. ")", run = function()
					b.removing = reason
					local kick = (C_PartyInfo and C_PartyInfo.UninviteUnit) or UninviteUnit
					kick(b.full or name)
					SBS.Log("party", "removing " .. name .. " (" .. reason .. ")")
				end }
			end
		end
	end
	if not S.sharing then return nil end
	local state = S.BagState()
	if S.lastCallDue then
		return { label = "last call advert", run = function() S.lastCallDue = false; SBS.Send(Fill(d.lastCallText), "SAY") end }
	end
	if state ~= "down" or S.Spots() <= 0 then return nil end
	local t = now()
	if d.useYell and t >= S.nextYell then
		return { label = "yell advert", run = function()
			S.nextYell = now() + math.max(SBS.MIN_YELL, tonumber(d.yellMinutes) or 5) * 60
			S.nextSay = now() + math.max(SBS.MIN_SAY, tonumber(d.saySeconds) or 60) -- a yell counts as the say too (owner, 2026-12-23)
			SBS.Send(Advert(d.yellText), "YELL")
		end }
	end
	if t >= S.nextSay then
		return { label = "say advert", run = function()
			S.nextSay = now() + math.max(SBS.MIN_SAY, tonumber(d.saySeconds) or 60)
			SBS.Send(Advert(d.sayText), "SAY")
		end }
	end
	return nil
end
