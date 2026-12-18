-- Alerts: a whisper, or a say or yell with an alert word ("bot"), pops up with the PvP "ready" sound.
-- Never the whisper sound (owner's rule S2).
local SBS = SleepingBagShare
local A = {}
SBS.Alerts = A

local win
A.count = 0

local function Build()
	win = SBS.UI.NewWindow("alert", "SleepingBagShareAlert", "Sleeping Bag Share: alert", 340, 150)
	win:SetPoint("TOP", UIParent, "TOP", 0, -140)
	local who = win.body:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
	who:SetPoint("TOPLEFT", 8, -6); who:SetPoint("TOPRIGHT", -8, -6); who:SetJustifyH("LEFT")
	local msg = win.body:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	msg:SetPoint("TOPLEFT", who, "BOTTOMLEFT", 0, -6); msg:SetPoint("RIGHT", -8, 0)
	msg:SetJustifyH("LEFT"); msg:SetJustifyV("TOP"); msg:SetWordWrap(true)
	local more = win.body:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	more:SetPoint("BOTTOMLEFT", 8, 8)
	local ok = SBS.UI.Button(win.body, "OK", 70, function() win:Hide() end)
	ok:SetPoint("BOTTOMRIGHT", -8, 4)
	win.who, win.msg, win.more = who, msg, more
	SBS.UI.Restore(win)
	win:Hide()
end

function A.Show(title, sender, text)
	if not win then Build() end
	A.count = A.count + 1
	win.titleText:SetText(title)
	win.who:SetText(sender or "")
	win.msg:SetText(text or "")
	win.more:SetText(A.count > 1 and (A.count .. " alerts since you last looked; all are in the log") or "")
	if not InCombatLockdown() or not win:IsShown() then win:Show() end
	if win.collapsed then SBS.UI.SetCollapsed(win, false) end
	if SBS.DB().alertSound then pcall(PlaySound, SOUNDKIT.PVP_THROUGH_QUEUE or 8459, "Master") end
	if C_Client and C_Client.FlashClientIcon then pcall(C_Client.FlashClientIcon) elseif FlashClientIcon then pcall(FlashClientIcon) end
end
table.insert(SBS.OnLogin, function() if not win then Build() end; win:HookScript("OnHide", function() A.count = 0 end) end)

-- alert words: whole words, any case; the setting is a comma or space separated list
function A.Matches(text)
	local words = SBS.DB().alertWords or ""
	local lower = text:lower()
	for w in words:lower():gmatch("[^,%s]+") do
		local esc = w:gsub("([%(%)%.%+%-%*%?%[%]%^%$%%])", "%%%1")
		if lower:find("%f[%w]" .. esc .. "%f[^%w]") then return w end
	end
end

local function Me(sender) return sender and UnitName("player") and (sender:match("^([^%-]+)") == UnitName("player")) end

SBS.On("CHAT_MSG_WHISPER", function(text, sender)
	if not (SBS.Accessible(text) and SBS.Accessible(sender)) then return end
	SBS.Log("chatin", "whisper from " .. sender .. ": " .. text)
	if SBS.DB().alertWhispers then A.Show("Whisper", sender, text) end
end)

local function Public(kind)
	return function(text, sender)
		if not (SBS.Accessible(text) and SBS.Accessible(sender)) or Me(sender) then return end
		local word = A.Matches(text)
		if word then
			SBS.Log("chatin", kind .. " from " .. sender .. " (\"" .. word .. "\"): " .. text)
			A.Show(kind:sub(1, 1):upper() .. kind:sub(2) .. " mentions \"" .. word .. "\"", sender, text)
		end
	end
end
SBS.On("CHAT_MSG_SAY", Public("say"))
SBS.On("CHAT_MSG_YELL", Public("yell"))
