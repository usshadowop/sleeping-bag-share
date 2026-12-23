local W = WOWSTUB
local SBS = SleepingBagShare
local S = SBS.Sell
local db = SBS.DB()
local function lastSent() return W.sent[#W.sent] end
local function tick() W.wheel() end

db.inviteOnTrade = false -- the older flow (invite after paying) first; the trade-open invite is tested at the end
-- the main window open: awake
SleepingBagShareMain:Show()
W.run(0.5)
check(SBS.awake, "the main window open wakes the addon")
check(not SBS.Queue.bound, "the wheel is free until sharing starts")
SBS.Main.Redraw()
check(SleepingBagShareShareButton:GetAttribute("type") == "item", "Share my bag is a secure item button")
check(SleepingBagShareShareButton:GetAttribute("item") == "Cozy Sleeping Bag", "it uses the Cozy Sleeping Bag")

-- click Share my bag; the cast lands
SleepingBagShareShareButton:Click()
check(S.sharing, "the click starts sharing")
W.run(1)
check(SBS.Queue.bound, "the wheel is bound while sharing")
check(S.NextAction() == nil, "no advert before the bag is down")
W.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-1", 12345)
check(S.BagState() == "down", "the cast landing puts the bag down")
SBS.Main.Redraw()
check(SleepingBagShareShareButton:GetAttribute("type") == nil, "while sharing the button no longer uses the item")
check(SleepingBagShareShareButton:GetText() == "Stop sharing", "and reads Stop sharing")

-- the first tick stands you up, so people can see you
tick()
check(W.emotes and W.emotes[1] == "STAND", "the first tick after placing stands you up")
check(#W.sent == 0, "and sends nothing else")
-- adverts: yell first; a yell resets the say's timer, so the say comes 60 s later
tick()
check(lastSent() and lastSent().type == "YELL", "first tick yells")
local ny = #W.sent
tick()
check(#W.sent == ny, "no say right after a yell")
W.run(61)
tick()
check(lastSent().type == "SAY", "the say comes 60 s after the yell")
check(lastSent().text:find("30s", 1, true) and lastSent().text:find("4 spots", 1, true), "the advert has the price and the spots: " .. lastSent().text)
local n = #W.sent
tick()
check(#W.sent == n, "a third tick sends nothing")
check(not lastSent().text:find("backrubs"), "no backrubs without a demon")
W.pet = { name = "Zhaxxor", kind = "Demon" }
W.run(61)
tick()
check(#W.sent == n + 1 and lastSent().type == "SAY", "the say comes again after 60 s")
check(lastSent().text:find("Free backrubs with bag purchase from Zhaxxor!", 1, true), "a demon out adds its backrubs: " .. lastSent().text)
W.pet = { name = "Fluffy", kind = "Beast" }
check(S.Demon() == nil, "a pet that is not a demon adds nothing")
W.pet = nil
check(not S.NextAction(), "the yell waits its 5 minutes")
check(#W.violations == 0, "nothing restricted outside a tick")

-- a trade with too little: the whisper after 2 s, then 30s or more is accepted
W.openTrade("Bob")
W.trade.money = 2000
W.run(1)
check(not S.whisper, "no whisper before the money has sat 2 s")
W.run(1.5)
check(S.whisper and S.whisper.to == "Bob", "too little for 2 s queues the whisper")
tick()
check(lastSent().type == "WHISPER" and lastSent().target == "Bob", "the tick whispers Bob")
check(lastSent().text == db.shortWhisper, "with the owner's text")
W.run(3)
check(not S.whisper, "only one whisper per trade")
local a = W.accepted
tick()
check(W.accepted == a, "too little is not accepted")
W.trade.money = 3500
W.run(0.5)
tick()
check(W.accepted == a, "the price alone is not accepted until the buyer clicks Trade")
W.buyerAccepts()
W.run(0.5)
local before = db.totalEarned
tick()
check(W.accepted == a + 1, "30s or more is accepted on the tick")
check(W.invites[#W.invites] == "Bob", "Bob is invited when the trade completes")
check(db.totalEarned - before == 3500, "the tip is kept and counted: " .. tostring(db.totalEarned - before))
check(S.buyers.Bob ~= nil, "Bob is a buyer")

-- Bob joins and rests: removed 1 min after 3 stacks
W.join("Bob")
check(S.buyers.Bob.joinedAt, "Bob joined")
W.auras.Bob = 1
W.run(2)
check(S.buyers.Bob.firstStackAt, "first stack seen")
W.auras.Bob = 3
W.run(2)
check(S.buyers.Bob.maxedAt, "maxed seen")
W.run(30)
check(not (S.NextAction() and S.NextAction().label:find("remove")), "not removed inside the grace minute")
W.run(31)
local na = S.NextAction()
check(na and na.label:find("remove Bob"), "removal due after the grace: " .. tostring(na and na.label))
tick()
check(W.kicks[#W.kicks] == "Bob", "the tick removes Bob")
check(S.buyers.Bob == nil, "Bob is no longer a buyer")

-- a trade with something of mine in it is cancelled
W.openTrade("Mallory")
W.trade.money = 5000
W.trade.mine = true
W.run(0.5)
local c = W.cancels
tick()
check(W.cancels == c + 1, "a trade with my items in the window is cancelled")
check(W.accepted == a + 1, "and never accepted")
W.run(4)

-- a PvP flagged buyer is turned away before paying, with a whisper
W.openTrade("Flagged")
W.trade.pvp = true
W.trade.money = 3000
W.run(0.5)
tick()
check(lastSent().type == "WHISPER" and lastSent().target == "Flagged" and lastSent().text:find("pvp flagged"), "a flagged buyer is told why")
c = W.cancels
local acc = W.accepted
tick()
check(W.cancels == c + 1 and W.accepted == acc, "and the trade is cancelled, never accepted")
W.run(4)
-- a flag that cannot be read: never take the money
W.openTrade("Hidden")
W.trade.pvp = "secret"
W.trade.money = 3000
W.buyerAccepts()
W.run(0.5)
c = W.cancels
tick()
check(W.cancels == c + 1 and W.accepted == acc, "an unreadable flag cancels the trade")
W.run(4)
-- the flag turning on during the trade counts too
W.openTrade("LateFlag")
W.trade.money = 3000
W.run(0.3)
W.trade.pvp = true
W.run(0.3)
tick(); tick()
check(W.accepted == acc, "a flag that comes on mid-trade is caught")
W.run(4)

-- a buyer flagged once in the party: whispered, then removed
S.Invite("Flaggy", "Flaggy", 3000)
W.join("Flaggy")
W.pvp = { Flaggy = true }
W.run(1.5)
tick()
check(lastSent().target == "Flaggy" and lastSent().text == db.pvpWhisper, "a flagged party member is whispered Jon's line")
check(db.pvpWhisper:find("blocks sleeping bag shares"), "the whisper is the owner's text")
tick()
check(W.kicks[#W.kicks] == "Flaggy", "and removed on the next tick")
W.pvp = {}

-- too little for 30 s is cancelled
W.openTrade("Cheap")
W.trade.money = 100
W.run(10)
tick() -- the whisper
check(lastSent().target == "Cheap", "Cheap is whispered")
W.run(21)
c = W.cancels
tick()
check(W.cancels == c + 1, "too little after 30 s is cancelled")
W.run(4)

-- a full party stops adverts; a spot opening brings them back at once
W.join("A"); W.join("B"); W.join("C"); W.join("D")
check(S.Spots() == 0, "four others: no spots")
W.run(400)
local na2 = S.NextAction()
check(not na2, "no advert while full: " .. tostring(na2 and na2.label))
W.openTrade("Late")
W.trade.money = 3000
W.run(0.5)
c = W.cancels
tick()
check(W.cancels == c + 1, "a trade while full is cancelled")
W.run(4)
W.leave("D")
local na3 = S.NextAction()
check(na3 and na3.label:find("advert"), "a spot opening makes an advert due at once")
tick(); tick()
W.leave("A"); W.leave("B"); W.leave("C")

-- a buyer who never lies down: alert at 7 min, removed at 10
local nSounds = #W.sounds
S.Invite("Carl", "Carl", 3000)
W.join("Carl")
W.run(7 * 60 + 2)
check(#W.sounds > nSounds and W.sounds[#W.sounds] == 8459, "an alert with the PvP ready sound at 7 min")
check(not (S.NextAction() and S.NextAction().label:find("remove Carl")), "not removed yet at 7 min")
W.run(3 * 60)
-- the adverts come first in the queue only after removals
local na4 = S.NextAction()
check(na4 and na4.label:find("remove Carl"), "removed at 10 min: " .. tostring(na4 and na4.label))
tick()
check(W.kicks[#W.kicks] == "Carl", "Carl removed")

-- the bag's timer: last call, gone, ready again
db.bag = {}
S.SetSharing(true, "test")
W.cooldown = { start = GetTime(), duration = 3600 }
W.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-2", 12345)
tick(); tick() -- stand, then the yell of the new bag
local placed = db.bag.placedAt
W.run((placed + 15 * 60) - time() + 2)
check(S.BagState() == "lastcall", "last call 5 min before the end")
local na5 = S.NextAction()
check(na5 and na5.label == "last call advert", "the last call advert is due")
tick()
check(lastSent().text:find("closes in"), "the last call is said: " .. lastSent().text)
W.run(70)
check(not S.NextAction(), "no adverts in the last call")
W.openTrade("TooLate")
W.trade.money = 3000
W.run(0.5)
c = W.cancels
tick()
check(W.cancels == c + 1, "a trade in the last call is cancelled")
W.run(5 * 60)
check(S.BagState() == "gone", "the bag is gone after 20 min")
check(not S.sharing, "sharing stops when the bag is gone")
nSounds = #W.sounds
check(not db.bag.readyAlerted, "no ready alert while the cooldown runs")
SBS.Main.Redraw()
check(SleepingBagShareShareButton:GetText():find("Bag ready in"), "the button shows the cooldown: " .. tostring(SleepingBagShareShareButton:GetText()))
W.run(40 * 60 + 5)
check(#W.sounds > nSounds, "the ready alert sounds when the cooldown is over")
check(SleepingBagShareAlert:IsShown(), "the alert pops up")
SleepingBagShareAlert:Hide()

-- the bag used by hand (not from the button): no selling, but the ready alert still comes
S.SetSharing(false, "test")
S.clickedAt = nil
W.cooldown = { start = GetTime(), duration = 3600 }
W.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-3", 12345)
check(not S.sharing, "placing the bag by hand does not start selling")
W.run(5)
check(not db.bag.readyAlerted, "no ready alert while it cools down")
nSounds = #W.sounds
W.run(3600)
check(db.bag.readyAlerted and #W.sounds > nSounds, "the ready alert comes when a hand-placed bag cools down")
SleepingBagShareAlert:Hide()
-- after a /reload mid-cooldown (no cast seen this session) the alert still comes
db.bag = { placedAt = time() - 30 * 60 }
W.cooldown = { start = GetTime() - 30 * 60, duration = 3600 }
S.lastCooldown = nil
nSounds = #W.sounds
W.run(31 * 60)
check(#W.sounds > nSounds, "the ready alert comes after a /reload too")
SleepingBagShareAlert:Hide()

-- alerts: whispers and the word bot, never "robot"
nSounds = #W.sounds
W.fire("CHAT_MSG_WHISPER", "hey can I get a spot", "Zed")
check(#W.sounds == nSounds + 1, "a whisper alerts")
SleepingBagShareAlert:Hide()
W.fire("CHAT_MSG_SAY", "is that guy a BOT?", "Nosy")
check(#W.sounds == nSounds + 2, "'bot' in say alerts")
W.fire("CHAT_MSG_YELL", "I love my robot pet", "Kid")
check(#W.sounds == nSounds + 2, "'robot' does not")
W.fire("CHAT_MSG_SAY", "a bot", "Jon")
check(#W.sounds == nSounds + 2, "my own lines never alert")
for _, s in ipairs(W.sounds) do check(s ~= SOUNDKIT.TELL_MESSAGE, "never the whisper sound") end

-- the log has the money, chat out, party and bag lines
local kinds = {}
for _, e in ipairs(SleepingBagShareLog) do kinds[e.k] = (kinds[e.k] or 0) + 1 end
for _, k in ipairs({ "money", "chatout", "chatin", "party", "buff", "bag", "tick", "state" }) do
	check((kinds[k] or 0) > 0, "the log has " .. k .. " lines")
end
check(#W.violations == 0, "no restricted call outside a tick: " .. table.concat(W.violations, ", "))

-- asleep: every window closed frees the wheel, a bound key does nothing
S.SetSharing(true, "test")
SleepingBagShareMain:Hide()
SleepingBagShareLogWindow:Hide()
W.run(1)
check(not SBS.awake, "every window closed: asleep")
check(not SBS.Queue.bound, "asleep frees the wheel")
n = #W.sent
W.press(function() SleepingBagShare_Tick() end)
check(#W.sent == n, "a key press while asleep does nothing")
S.SetSharing(false, "test")

-- invite when the trade opens (owner, 2026-12-23); removed if the trade closes without payment
db.inviteOnTrade = true
db.bag = {}
S.SetSharing(true, "test")
W.cooldown = nil
W.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast-9", 12345)
SleepingBagShareMain:Show(); W.run(0.5)
while S.NextAction() do tick() end
local nInv = #W.invites
W.openTrade("Early")
check(W.invites[#W.invites] == "Early" and #W.invites == nInv + 1, "the buyer is invited as soon as the trade opens")
check(S.buyers.Early and S.buyers.Early.unpaid, "as an unpaid buyer")
local spotsNow = S.Spots()
check(spotsNow == 3, "the pending invite takes a seat: " .. spotsNow)
W.join("Early")
W.trade.money = 3000
W.run(0.5)
W.buyerAccepts()
W.run(0.3)
tick()
check(not S.buyers.Early.unpaid and S.buyers.Early.paid == 3000, "paying makes them a paid buyer, no second invite")
check(#W.invites == nInv + 1, "no second invite")
-- one who closes the trade without paying is removed
W.openTrade("Freeloader")
W.join("Freeloader")
W.run(1)
CancelTrade()
W.run(4)
local na9 = S.NextAction()
check(na9 and na9.label:find("remove Freeloader"), "closing the trade unpaid makes the removal due: " .. tostring(na9 and na9.label))
tick()
check(W.kicks[#W.kicks] == "Freeloader", "and removes them")
-- a flagged one is never invited
nInv = #W.invites
W.trade = nil
W.trade = { who = "RedFlag", money = 0, pvp = true }
W.fire("TRADE_SHOW")
check(#W.invites == nInv, "a PvP flagged buyer is not invited on the trade")
CancelTrade(); W.run(4)
while S.NextAction() and S.NextAction().label:find("whisper") do tick() end

-- an invite to you while sharing is declined, with a whisper
W.declined = 0
W.fire("PARTY_INVITE_REQUEST", "Inviter", false, false, false, true, false, false)
check(W.declined == 1, "the invite is declined")
tick()
check(lastSent().target == "Inviter" and lastSent().text == "Please trade me and I'll invite you.", "and the sender told to trade: " .. lastSent().text)
check(#W.violations == 0, "no restricted call outside a tick: " .. table.concat(W.violations, ", "))
S.SetSharing(false, "test")
