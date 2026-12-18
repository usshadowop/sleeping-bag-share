-- The log window (S25): every logged line, newest at the bottom, a tick box per kind, Clear and Copy.
local SBS = SleepingBagShare
local L = {}
SBS.LogWindow = L

local win, smf, copyBox, copyFrame
local shownKinds = {}
local dirty = true
local shownCount = 0

local function Line(e)
	return date("%H:%M:%S", e.t) .. "  |cffaaaaaa" .. e.k .. "|r  " .. e.m
end

local function Rebuild()
	if not win or not win:IsShown() or win.collapsed then return end
	local log = SleepingBagShareLog or {}
	if dirty == "append" and shownCount <= #log then
		for i = shownCount + 1, #log do
			local e = log[i]
			if shownKinds[e.k] ~= false then smf:AddMessage(Line(e)) end
		end
	else
		smf:Clear()
		for i = math.max(1, #log - 1000), #log do
			local e = log[i]
			if shownKinds[e.k] ~= false then smf:AddMessage(Line(e)) end
		end
	end
	shownCount = #log
	dirty = false
end

function L.Dirty() if dirty == false then dirty = "append" end end

function L.Toggle()
	if not win then return end
	if SBS.paused then SBS.Settings.Open() return end
	if win:IsShown() then win:Hide() else win:Show() end
end

table.insert(SBS.OnLogin, function()
	win = SBS.UI.NewWindow("log", "SleepingBagShareLogWindow", "Sleeping Bag Share: log", 560, 380)
	L.window = win
	-- a tick box per kind
	local x, y = 6, -2
	for _, k in ipairs(SBS.LOG_KINDS) do
		local cb = CreateFrame("CheckButton", nil, win.body, "UICheckButtonTemplate")
		cb:SetSize(20, 20); cb:SetPoint("TOPLEFT", x, y)
		cb:SetChecked(true)
		local label = cb.text or cb.Text or win.body:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		if not (cb.text or cb.Text) then label:SetPoint("LEFT", cb, "RIGHT", 1, 0) end
		label:SetText(k.label)
		cb:SetScript("OnClick", function(self) shownKinds[k.key] = self:GetChecked() and true or false; dirty = true; Rebuild() end)
		cb:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(k.label, 1, 1, 1); GameTooltip:AddLine(k.help, nil, nil, nil, true); GameTooltip:Show() end)
		cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
		x = x + 108
		if x > 480 then x = 6; y = y - 20 end
	end
	smf = CreateFrame("ScrollingMessageFrame", nil, win.body)
	smf:SetPoint("TOPLEFT", 6, -66); smf:SetPoint("BOTTOMRIGHT", -6, 32)
	smf:SetFontObject(GameFontHighlightSmall)
	smf:SetJustifyH("LEFT")
	smf:SetFading(false)
	smf:SetMaxLines(1200)
	smf:EnableMouseWheel(true)
	smf:SetScript("OnMouseWheel", function(self, delta)
		if delta > 0 then if IsShiftKeyDown() then self:ScrollToTop() else self:ScrollUp() end
		else if IsShiftKeyDown() then self:ScrollToBottom() else self:ScrollDown() end end
	end)

	local clear
	clear = SBS.UI.Button(win.body, "Clear", 80, function()
		if clear.armed and GetTime() - clear.armed < 4 then
			wipe(SleepingBagShareLog); clear.armed = nil; clear:SetText("Clear"); dirty = true; Rebuild()
		else
			clear.armed = GetTime(); clear:SetText("Sure?")
			C_Timer.After(4, function() if clear.armed then clear.armed = nil; clear:SetText("Clear") end end)
		end
	end, "Empties the log (click twice).")
	clear:SetPoint("BOTTOMLEFT", 6, 4)
	local copy = SBS.UI.Button(win.body, "Copy", 80, function()
		local log, out = SleepingBagShareLog or {}, {}
		for i = math.max(1, #log - 500), #log do
			local e = log[i]
			if shownKinds[e.k] ~= false then out[#out + 1] = date("%Y-%m-%d %H:%M:%S", e.t) .. "  " .. e.k .. "  " .. e.m end
		end
		copyBox:SetText(table.concat(out, "\n"))
		copyFrame:Show(); copyBox:SetFocus(); copyBox:HighlightText()
	end, "The newest 500 shown lines in a box to select and copy (Ctrl+C).")
	copy:SetPoint("LEFT", clear, "RIGHT", 6, 0)
	local hint = win.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	hint:SetPoint("LEFT", copy, "RIGHT", 10, 0); hint:SetText("Wheel scrolls, Shift+wheel jumps")

	copyFrame = CreateFrame("ScrollFrame", "SleepingBagShareLogCopy", win.body, "UIPanelScrollFrameTemplate")
	copyFrame:SetPoint("TOPLEFT", smf, "TOPLEFT"); copyFrame:SetPoint("BOTTOMRIGHT", smf, "BOTTOMRIGHT", -20, 0)
	copyBox = CreateFrame("EditBox", nil, copyFrame)
	copyBox:SetMultiLine(true); copyBox:SetAutoFocus(false); copyBox:SetFontObject(GameFontHighlightSmall); copyBox:SetWidth(500)
	copyBox:SetScript("OnEscapePressed", function() copyFrame:Hide() end)
	copyFrame:SetScrollChild(copyBox)
	copyFrame:Hide()
	copyFrame:SetScript("OnShow", function() smf:Hide() end)
	copyFrame:SetScript("OnHide", function() smf:Show() end)

	SBS.UI.OnShow(win, function() dirty = true; Rebuild() end)
	SBS.UI.Restore(win)
	SBS.Every(0.5, function() if dirty then Rebuild() end end)
end)
