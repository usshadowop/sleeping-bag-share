-- Main window: Share my bag (a secure item button: your click places the bag), the status, the buyers, the log button.
local SBS = SleepingBagShare
local M = {}
SBS.Main = M
local S = SBS.Sell

local win, share, lines, buyerLines

function M.Toggle()
	if not win or InCombatLockdown() then return end
	if SBS.paused then SBS.Settings.Open() return end
	if win:IsShown() then win:Hide() else win:Show() end
end

local function ShareLook()
	local d = SBS.DB()
	local state = S.BagState()
	if S.sharing then return "Stop sharing", nil, true end
	if state == "down" then return "Resume sharing", nil, true end
	if state == "lastcall" then return "Bag in last call", nil, false end
	local cd = S.CooldownLeft()
	if cd > 0 then return "Bag ready in " .. SBS.Clock(cd), nil, false end
	return "Share my bag", d.bagItem, true
end

function M.Redraw()
	if not win or not win:IsShown() or win.collapsed then return end
	local d = SBS.DB()
	if not InCombatLockdown() then -- a secure button changes only out of combat
		local text, item, enabled = ShareLook()
		share:SetText(text)
		share:SetAttribute("type", item and "item" or nil)
		share:SetAttribute("item", item)
		if enabled then share:Enable() else share:Disable() end
	end
	for i, b in ipairs(M.replies) do b:SetText(d["reply" .. i .. "Label"]) end
	local state, left = S.BagState()
	local bagText
	if state == "down" then bagText = "Bag down, " .. SBS.Clock(left) .. " left"
	elseif state == "lastcall" then bagText = "|cffff8800Last call, " .. SBS.Clock(left) .. " left|r"
	else
		local cd = S.CooldownLeft()
		bagText = cd > 0 and ("Bag on cooldown, ready in " .. SBS.Clock(cd)) or "Bag ready to place"
	end
	local action = S.NextAction()
	lines[1]:SetText(bagText)
	lines[2]:SetText((S.sharing and "|cff00ff00Sharing|r" or "Not sharing") .. "   Price: " .. SBS.Money(SBS.Price()))
	local adj = tonumber(d.spotAdjust) or 0
	M.spotText:SetText("Spots: " .. S.Spots() .. (adj ~= 0 and (" (" .. adj .. ")") or ""))
	lines[3]:SetText("Next tick: " .. (action and ("|cffffff00" .. action.label .. "|r") or "nothing due") .. (SBS.Queue.bound and "" or "  (wheel off)"))
	lines[4]:SetText("Earned: " .. SBS.Money(SBS.sessionEarned) .. " this session, " .. SBS.Money(d.totalEarned or 0) .. " in all")
	local i = 0
	local t = time()
	for name, b in pairs(S.buyers) do
		i = i + 1
		local fs = buyerLines[i]
		if not fs then break end
		local status
		if not b.joinedAt then status = "invited " .. SBS.Clock(t - b.invitedAt) .. " ago"
		elseif b.maxedAt then status = "maxed, out in " .. SBS.Clock(b.maxedAt + d.graceMinutes * 60 - t)
		elseif b.firstStackAt then status = (b.stacks or 0) .. " stacks, out in " .. SBS.Clock(b.firstStackAt + d.restedMinutes * 60 - t)
		else status = "not lying down, out in " .. SBS.Clock(b.invitedAt + d.neverRestedMinutes * 60 - t) end
		fs:SetText(name .. ": " .. status)
	end
	for j = i + 1, #buyerLines do buyerLines[j]:SetText(j == 1 and "|cff888888No buyers|r" or "") end
end

table.insert(SBS.OnLogin, function()
	win = SBS.UI.NewWindow("main", "SleepingBagShareMain", SBS.TITLE, 330, 260,
		{ secure = true, cog = function() SBS.Settings.Toggle() end })
	M.window = win
	-- Minimize all (S16): gold, 20 px left of the window's own minimize button
	local all = CreateFrame("Button", nil, win.titleBar, "UIPanelButtonTemplate")
	all:SetSize(26, 18); all:SetPoint("RIGHT", win.minButton, "LEFT", -20, 0)
	all:SetText("--")
	if all.GetFontString and all:GetFontString() then all:GetFontString():SetTextColor(1, 0.82, 0) end
	all:SetScript("OnClick", function() SBS.UI.MinimizeAll() end)
	all:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Minimize all / expand all"); GameTooltip:Show() end)
	all:SetScript("OnLeave", function() GameTooltip:Hide() end)
	SBS.UI.minimizeAllButton = all

	share = CreateFrame("Button", "SleepingBagShareShareButton", win.body, "SecureActionButtonTemplate,UIPanelButtonTemplate")
	share:SetSize(200, 28)
	share:SetPoint("TOP", 0, -6)
	share:RegisterForClicks("LeftButtonUp")
	share:SetAttribute("useOnKeyDown", false)
	share:SetText("Share my bag")
	share:SetScript("PostClick", function() S.ShareClicked(); M.Redraw() end)
	share:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Share my bag", 1, 1, 1)
		GameTooltip:AddLine("Places your Cozy Sleeping Bag (15 s cast) and starts selling: adverts, trades, invites and removals, each on a scroll tick. Click again to stop.", nil, nil, nil, true)
		GameTooltip:Show()
	end)
	share:SetScript("OnLeave", function() GameTooltip:Hide() end)
	M.share = share

	lines = {}
	for i = 1, 4 do
		local fs = win.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		fs:SetPoint("TOPLEFT", 10, -42 - (i - 1) * 16); fs:SetPoint("RIGHT", -10, 0); fs:SetJustifyH("LEFT")
		lines[i] = fs
	end
	-- the spot counter: - takes a spot off what is counted and advertised, + gives it back (0 to -4)
	local spotText = win.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	spotText:SetPoint("TOPRIGHT", -62, -58)
	M.spotText = spotText
	local minus = SBS.UI.Button(win.body, "-", 22, function() SBS.Asked(); S.AdjustSpots(-1); M.Redraw() end, "One spot fewer counted and advertised (down to -4).")
	minus:SetPoint("LEFT", spotText, "RIGHT", 6, 0)
	local plus = SBS.UI.Button(win.body, "+", 22, function() SBS.Asked(); S.AdjustSpots(1); M.Redraw() end, "Give a spot back (up to 0).")
	plus:SetPoint("LEFT", minus, "RIGHT", 2, 0)
	M.spotMinus, M.spotPlus = minus, plus
	local head = win.body:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	head:SetPoint("TOPLEFT", 10, -112); head:SetText("Buyers")
	buyerLines = {}
	for i = 1, 4 do
		local fs = win.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		fs:SetPoint("TOPLEFT", 16, -128 - (i - 1) * 15); fs:SetPoint("RIGHT", -10, 0); fs:SetJustifyH("LEFT")
		buyerLines[i] = fs
	end
	local logButton = SBS.UI.Button(win.body, "Log", 70, function() SBS.LogWindow.Toggle() end, "Everything the addon did and everything that came in or went out.")
	logButton:SetPoint("BOTTOMRIGHT", -8, 4)
	-- the comeback buttons: your click is the hardware event, so the line goes out at once in /say
	M.replies = {}
	for i = 1, 2 do
		local b = SBS.UI.Button(win.body, "", 110, function()
			SBS.Asked()
			SBS.Send(SBS.DB()["reply" .. i .. "Text"], "SAY")
		end)
		b:SetPoint("BOTTOMLEFT", 8 + (i - 1) * 116, 4)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(SBS.DB()["reply" .. i .. "Label"], 1, 1, 1)
			GameTooltip:AddLine("/say " .. SBS.DB()["reply" .. i .. "Text"], nil, nil, nil, true); GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		M.replies[i] = b
	end

	SBS.UI.OnShow(win, function() M.Redraw() end)
	SBS.UI.Restore(win)
	SBS.Every(0.5, function() M.Redraw() end)
end)
