-- Options: one list builds both the settings window (the gear by the X) and the page under Options > AddOns (S5),
-- the same options, order and sections, a "?" by each. Pause is first (S13); the version is shown at the top (S7).
local SBS = SleepingBagShare
local O = {}
SBS.Settings = O

O.LIST = {
	{ header = "Pause" },
	{ key = "paused", type = "check", label = "Pause Sleeping Bag Share", help = "Turns the whole addon off: no adverts, trades, invites, removals, alerts or scroll wheel, and no window opens, until you untick it.",
		set = function(v) SBS.SetPaused(v) end },
	{ header = "Display" },
	{ key = "showMinimap", type = "check", label = "Show minimap button", help = "Shows the addon's button on the minimap. Left click opens the main window, right click the settings." },
	{ header = "The bag" },
	{ key = "bagItem", type = "text", label = "Bag item name", help = "The item Share my bag uses. Change it only if the game calls it something else." },
	{ key = "bagSpell", type = "text", label = "Placing spell name", help = "The cast that places the bag; the bag timer starts when it lands." },
	{ key = "bagMinutes", type = "number", label = "Bag stays down (minutes)", help = "How long the bag stays on the ground. Guides say about 20; set it to what you see in game." },
	{ key = "cooldownMinutes", type = "number", label = "Bag cooldown (minutes)", help = "Used only when the item's own cooldown cannot be read." },
	{ key = "lastCallMinutes", type = "number", label = "Last call (minutes left)", help = "With this much time left the addon stops advertising and cancels new trades, so every buyer can still max the buff." },
	{ key = "standAfterPlacing", type = "check", label = "Stand up after placing the bag", help = "Your first scroll tick after the bag goes down makes you stand (the /stand emote), so people at the fire can see you. The game does not let an addon stand you up without a tick or key press." },
	{ key = "lastCallAdvert", type = "check", label = "Say a last call", help = "One say at last call: the text below." },
	{ key = "lastCallText", type = "text", label = "Last call text", help = "{minutes} becomes the minutes left." },
	{ header = "Selling" },
	{ key = "priceSilver", type = "number", label = "Price (silver)", help = "The least a buyer must put in. More is accepted and kept as a tip." },
	{ key = "seats", type = "number", label = "Buyers at a time (1 to 4)", help = "You take one of the 5 party spots, so at most 4." },
	{ key = "spotAdjust", type = "number", label = "Spot counter (0 to -4)", help = "Takes spots off the open spots the addon counts and advertises, e.g. -1 for a friend about to join. Also the - and + by Spots on the main window." },
	{ key = "refusePvp", type = "check", label = "Turn away PvP flagged buyers", help = "A buyer who is PvP flagged cannot share the bag: their trade is cancelled before they pay, and they get the whisper below." },
	{ key = "inviteOnTrade", type = "check", label = "Invite when the trade opens", help = "The buyer is invited as soon as they open a trade (never a PvP flagged one), and removed if the trade closes without payment. Off: invited only after paying." },
	{ key = "inviteReplyWhisper", type = "text", label = "Reply to an invite", help = "While sharing, an invite to you is declined and the sender gets this whisper on the next tick." },
	{ key = "waitBuyerAccept", type = "check", label = "Accept only after the buyer clicks Trade", help = "The addon accepts only once the buyer has, so the trade completes the moment you accept, right after the PvP check. Nobody can flag between your accept and the money." },
	{ key = "pvpWhisper", type = "text", label = "PvP flagged whisper", help = "Sent on the next scroll tick. Leave empty for no whisper." },
	{ key = "tradeWait", type = "number", label = "Wait for the money (seconds)", help = "After this long without the price in the window, the next tick cancels the trade." },
	{ key = "shortDelay", type = "number", label = "Whisper after too little (seconds)", help = "When a buyer's money sits under the price this long, they get the whisper below (once per trade)." },
	{ key = "shortWhisper", type = "text", label = "Too-little whisper", help = "Sent on the next scroll tick." },
	{ header = "Adverts" },
	{ key = "saySeconds", type = "number", label = "Say every (seconds)", help = "Never less than 30." },
	{ key = "sayText", type = "text", label = "Say text", help = "{price} becomes the price, {spots} the free spots." },
	{ key = "demonExtra", type = "check", label = "Demon backrubs", help = "While you have a demon out, the say and yell adverts end with the line below." },
	{ key = "demonText", type = "text", label = "Demon line", help = "{demon} becomes your demon's name." },
	{ key = "useYell", type = "check", label = "Yell too", help = "Also yell the advert now and then." },
	{ key = "yellMinutes", type = "number", label = "Yell every (minutes)", help = "Never less than 2." },
	{ key = "yellText", type = "text", label = "Yell text", help = "{price} becomes the price, {spots} the free spots." },
	{ header = "Comeback buttons" },
	{ key = "reply1Label", type = "text", label = "First button's name", help = "The first button at the bottom of the main window." },
	{ key = "reply1Text", type = "text", label = "First button says", help = "Said in /say when you click the first button." },
	{ key = "reply2Label", type = "text", label = "Second button's name", help = "The second button at the bottom of the main window." },
	{ key = "reply2Text", type = "text", label = "Second button says", help = "Said in /say when you click the second button." },
	{ header = "Removing buyers" },
	{ key = "buffName", type = "text", label = "Buff name", help = "The buff the bag gives, read on each buyer." },
	{ key = "maxStacks", type = "number", label = "Stacks for a full buff", help = "A buyer with this many stacks is done." },
	{ key = "graceMinutes", type = "number", label = "Grace after a full buff (minutes)", help = "A done buyer is removed after this long." },
	{ key = "restedMinutes", type = "number", label = "Remove after first stack (minutes)", help = "A buyer is removed this long after their first stack, even without a full buff." },
	{ key = "neverRestedWarn", type = "number", label = "Warn if never lay down (minutes)", help = "An alert when a buyer has been in the party this long without a stack." },
	{ key = "neverRestedMinutes", type = "number", label = "Remove if never lay down (minutes)", help = "A buyer with no stack this long after the invite is removed." },
	{ header = "Alerts" },
	{ key = "alertWhispers", type = "check", label = "Alert on whispers", help = "Every whisper to you pops up." },
	{ key = "alertWords", type = "text", label = "Alert words in say and yell", help = "Whole words, any case, separated by commas, e.g. bot, afk." },
	{ key = "alertSound", type = "check", label = "Play the alert sound", help = "The PvP 'ready' sound with each alert." },
	{ header = "Log" },
	{ key = "logMax", type = "number", label = "Log lines kept", help = "The newest lines kept between sessions." },
}

local refreshers = {}
function O.Refresh() for _, fn in ipairs(refreshers) do fn() end end

local function Set(o, v)
	local db = SBS.DB()
	if o.set then o.set(v) else db[o.key] = v end
	SBS.Log("state", "setting " .. o.label .. " = " .. tostring(v))
	if o.key == "showMinimap" and SBS.Minimap then SBS.Minimap.Refresh() end
	O.Refresh()
	if SBS.Main and SBS.Main.Redraw then SBS.Main.Redraw() end
end

local function Help(parent, anchor, o)
	local q = CreateFrame("Button", nil, parent)
	q:SetSize(14, 14); q:SetPoint("LEFT", anchor, "RIGHT", 4, 0)
	q:SetNormalTexture("Interface\\Common\\help-i")
	q:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetText(o.label, 1, 1, 1)
		GameTooltip:AddLine(o.help, nil, nil, nil, true); GameTooltip:Show()
	end)
	q:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- lays out every option into parent from (x, y) down; returns the height used
function O.Build(parent, x, y)
	local top = y
	local fns = {}
	for _, o in ipairs(O.LIST) do
		if o.header then
			local h = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
			h:SetPoint("TOPLEFT", x, y - 6); h:SetText(o.header); y = y - 28
		elseif o.type == "check" then
			local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
			cb:SetPoint("TOPLEFT", x, y)
			local label = cb.text or cb.Text or parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
			if not (cb.text or cb.Text) then label:SetPoint("LEFT", cb, "RIGHT", 2, 0) end
			label:SetText(o.label)
			cb:SetScript("OnClick", function(self) SBS.Asked(); Set(o, self:GetChecked() and true or false) end)
			Help(parent, label, o)
			fns[#fns + 1] = function() cb:SetChecked(SBS.DB()[o.key] and true or false) end
			y = y - 26
		else
			local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
			label:SetPoint("TOPLEFT", x + 4, y - 4); label:SetText(o.label)
			Help(parent, label, o)
			local eb = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
			eb:SetAutoFocus(false)
			eb:SetHeight(20)
			if o.type == "number" then
				eb:SetWidth(60); eb:SetPoint("TOPLEFT", x + 260, y - 2)
				y = y - 26
			else
				eb:SetPoint("TOPLEFT", x + 10, y - 20); eb:SetWidth(330)
				y = y - 46
			end
			local function Commit(self)
				SBS.Asked()
				local v = self:GetText()
				if o.type == "number" then
					v = tonumber(v)
					if not v then self:SetText(tostring(SBS.DB()[o.key])) return end
				end
				if SBS.DB()[o.key] ~= v then Set(o, v) end
			end
			eb:SetScript("OnEnterPressed", function(self) Commit(self); self:ClearFocus() end)
			eb:SetScript("OnEditFocusLost", Commit)
			eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
			fns[#fns + 1] = function() if not eb:HasFocus() then eb:SetText(tostring(SBS.DB()[o.key] or "")) end end
		end
	end
	local refresh = function() for _, fn in ipairs(fns) do fn() end end
	refreshers[#refreshers + 1] = refresh
	return top - y, refresh
end

local win
function O.Toggle()
	if not win then return end
	if win:IsShown() then win:Hide() else win:Show() end
end
function O.Open() if win then win:Show() end end

table.insert(SBS.OnLogin, function()
	-- the settings window
	win = SBS.UI.NewWindow("settings", "SleepingBagShareSettings", SBS.TITLE .. " v" .. SBS.Version(), 400, 560)
	local sf, content = SBS.UI.Scroll(win.body, "SleepingBagShareSettingsScroll")
	local h = O.Build(content, 6, -4)
	content:SetSize(350, h + 10)
	win.baseHeight = math.min(h + 50, SBS.UI.MaxHeight())
	SBS.UI.OnShow(win, function() O.Refresh() end)
	SBS.UI.Restore(win)
	O.window = win

	-- the page under Options > AddOns: the same list, on a canvas, scrolling
	if Settings and Settings.RegisterCanvasLayoutCategory then
		local page = CreateFrame("Frame")
		local psf, pcontent = SBS.UI.Scroll(page, "SleepingBagSharePageScroll")
		local ph, prefresh = O.Build(pcontent, 6, -4)
		pcontent:SetSize(350, ph + 10)
		page.OnRefresh = prefresh
		page.OnDefault = function()
			for _, o in ipairs(O.LIST) do if o.key and o.key ~= "paused" then SBS.DB()[o.key] = SBS.DEFAULTS[o.key] end end
			O.Refresh()
		end
		local category = Settings.RegisterCanvasLayoutCategory(page, SBS.TITLE)
		Settings.RegisterAddOnCategory(category)
		O.category = category
	end
end)
