-- A small fake WoW: Forever client for Sleeping Bag Share's tests. Frames, events, simulated time, the party, the
-- trade window, auras, chat out, bindings, sounds. The hardware-event rule: W.press(fn) runs fn as a key press or
-- wheel tick; a restricted call outside one is logged in W.violations (SendChatMessage, UninviteUnit and ConvertToRaid
-- are HasRestrictions [doc]; AcceptTrade treated so too [unverified]).
local W = { now = 1000, epoch = 1766000000, frames = {}, violations = {}, sent = {}, sounds = {}, invites = {},
	kicks = {}, bindings = {}, inPress = false, money = 100000, party = {}, auras = {}, trade = nil,
	accepted = 0, cancels = 0, spells = { [12345] = "Unroll Bag" }, cooldown = nil, combat = false, dupNames = {} }
WOWSTUB = W

-- time
function GetTime() return W.now end
local realTime = os.time
time = function(t) if t then return realTime(t) end return math.floor(W.epoch + W.now) end
date = os.date

-- frames
local Frame = {}
Frame.__index = function(self, k)
	local m = rawget(Frame, k)
	if m then return m end
	if type(k) == "string" and k:match("^%u") then return function() return nil end end -- methods the stub does not model do nothing
	return nil -- the addon's own fields (lower case) start empty
end
local function New(kind, name, parent)
	local f = setmetatable({ _kind = kind, _name = name, _parent = parent, _shown = true, _scripts = {}, _events = {},
		_attr = {}, _text = nil, _w = 100, _h = 100, _points = {}, _checked = false, _enabled = true }, Frame)
	if name then
		if _G[name] ~= nil then W.dupNames[#W.dupNames + 1] = name end
		_G[name] = f
	end
	W.frames[#W.frames + 1] = f
	return f
end
function Frame:Show() if not self._shown then self._shown = true; local s = self._scripts.OnShow; if s then s(self) end end end
function Frame:Hide() if self._shown then self._shown = false; local s = self._scripts.OnHide; if s then s(self) end end end
function Frame:IsShown() return self._shown end
function Frame:IsVisible()
	local f = self
	while f do if not f._shown then return false end f = f._parent end
	return true
end
function Frame:SetShown(v) if v then self:Show() else self:Hide() end end
function Frame:SetScript(k, fn) self._scripts[k] = fn end
function Frame:GetScript(k) return self._scripts[k] end
function Frame:HookScript(k, fn)
	local old = self._scripts[k]
	self._scripts[k] = function(...) if old then old(...) end fn(...) end
end
function Frame:RegisterEvent(e) self._events[e] = true end
function Frame:UnregisterEvent(e) self._events[e] = nil end
function Frame:GetName() return self._name end
function Frame:GetParent() return self._parent end
function Frame:SetAttribute(k, v) self._attr[k] = v end
function Frame:GetAttribute(k) return self._attr[k] end
function Frame:SetText(t) self._text = t end
function Frame:GetText() return self._text end
function Frame:SetChecked(v) self._checked = v and true or false end
function Frame:GetChecked() return self._checked end
function Frame:Enable() self._enabled = true end
function Frame:Disable() self._enabled = false end
function Frame:IsEnabled() return self._enabled end
function Frame:SetSize(w, h) self._w, self._h = w, h end
function Frame:SetWidth(w) self._w = w end
function Frame:SetHeight(h) self._h = h end
function Frame:GetWidth() return self._w end
function Frame:GetHeight() return self._h end
function Frame:SetPoint(p, rel, rp, x, y)
	if type(rel) == "number" then x, y, rel, rp = rel, rp, nil, nil end
	self._points = { p, rel, rp or p, x or 0, y or 0 }
end
function Frame:ClearAllPoints() self._points = {} end
function Frame:GetPoint() local p = self._points; return p[1], p[2], p[3], p[4], p[5] end
function Frame:GetCenter() return 500, 400 end
function Frame:GetEffectiveScale() return 1 end
function Frame:HasFocus() return false end
function Frame:CreateTexture() return New("Texture", nil, self) end
function Frame:CreateFontString() return New("FontString", nil, self) end
function Frame:GetFontString() return self._fs end
function Frame:Click(button)
	local s = self._scripts.OnClick
	if s then s(self, button or "LeftButton", false) end
	local p = self._scripts.PostClick
	if p then p(self, button or "LeftButton", false) end
end
function Frame:AddMessage(t) W.chatLines = W.chatLines or {}; table.insert(W.chatLines, t) end

function CreateFrame(kind, name, parent, template)
	local f = New(kind, name, parent)
	f._template = template
	if template and template:find("UICheckButtonTemplate") then f.text = New("FontString", nil, f) end
	if template and template:find("UIPanelButtonTemplate") then f._fs = New("FontString", nil, f) end
	if template and template:find("SecureActionButtonTemplate") then f._secure = true end
	return f
end

UIParent = New("Frame", "UIParent")
function UIParent:GetHeight() return 768 end
Minimap = New("Frame", "Minimap")
WorldFrame = New("Frame", "WorldFrame")
GameTooltip = New("GameTooltip", "GameTooltip")
DEFAULT_CHAT_FRAME = New("Frame", "ChatFrame1")
GameFontHighlightSmall = {}
UISpecialFrames = {}
SlashCmdList = {}
BackdropTemplateMixin = {}
function CloseSpecialWindows()
	for _, n in ipairs(UISpecialFrames) do if _G[n] and _G[n]:IsShown() then _G[n]:Hide() end end
end

-- events and the clock
function W.fire(event, ...)
	for _, f in ipairs(W.frames) do
		if f._events[event] and f._scripts.OnEvent then f._scripts.OnEvent(f, event, ...) end
	end
end
local timers = {}
C_Timer = { After = function(s, fn) timers[#timers + 1] = { at = W.now + s, fn = fn } end }
function W.run(seconds, step)
	step = step or 0.1
	local stop = W.now + seconds
	while W.now < stop - 1e-9 do
		W.now = W.now + step
		for _, f in ipairs(W.frames) do
			local s = f._scripts.OnUpdate
			if s then s(f, step) end
		end
		for i = #timers, 1, -1 do
			if timers[i].at <= W.now then local t = table.remove(timers, i); t.fn() end
		end
	end
end
function W.press(fn) W.inPress = true; local ok, err = pcall(fn); W.inPress = false; if not ok then error(err) end end
local function Restricted(name) if not W.inPress then W.violations[#W.violations + 1] = name end end
function W.wheel()
	-- a wheel tick: the override binding clicks the named button
	local target = W.bindings["MOUSEWHEELDOWN"]
	if target and _G[target] then W.press(function() _G[target]:Click() end) end
	return target ~= nil
end

-- misc API
function InCombatLockdown() return W.combat end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
C_AddOns = { GetAddOnMetadata = function(_, key) return key == "Version" and W.version or nil end }
SOUNDKIT = { PVP_THROUGH_QUEUE = 8459, TELL_MESSAGE = 3081, RAID_WARNING = 8959 }
function PlaySound(id) W.sounds[#W.sounds + 1] = id end
C_Client = { FlashClientIcon = function() end }
Settings = { RegisterCanvasLayoutCategory = function() return { GetID = function() return 1 end } end,
	RegisterAddOnCategory = function() end, OpenToCategory = function() end }
function GetCursorPosition() return 0, 0 end
function ClearOverrideBindings() wipe(W.bindings) end
function SetOverrideBindingClick(_, _, key, button) W.bindings[key] = button end
C_Spell = { GetSpellName = function(id) return W.spells[id] end }
ERR_TRADE_COMPLETE = "Trade complete."
ERR_ALREADY_IN_GROUP_S = "%s is already in a group."
ERR_DECLINE_GROUP_S = "%s declines your group invitation."
MAX_TRADE_ITEMS = 7
NUM_BAG_SLOTS = 4
NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5

-- bags: W.bagItemID in bag 0 slot 1
W.bagItemID = 999001
C_Container = {
	GetContainerNumSlots = function(bag) return bag == 0 and 4 or 0 end,
	GetContainerItemInfo = function(bag, slot)
		if bag == 0 and slot == 1 then return { itemID = W.bagItemID, hyperlink = "|cffffffff|Hitem:999001|h[Cozy Sleeping Bag]|h|r" } end
	end,
	GetItemCooldown = function(id)
		if id ~= W.bagItemID then return 0, 0, 1 end
		if W.cooldown then return W.cooldown.start, W.cooldown.duration, 1 end
		return 0, 0, 1
	end,
}

-- the player and the party: W.party = { "Bob", "Sue" } (names in party1.., in order)
function UnitName(unit)
	if unit == "player" then return "Jon" end
	if unit == "NPC" then return W.trade and W.trade.who end
	if unit == "pet" then return W.pet and W.pet.name end
	local i = unit:match("^party(%d)$")
	if i then return W.party[tonumber(i)] end
end
function UnitExists(unit) return UnitName(unit) ~= nil end
DEMON = "Demon"
function UnitIsPVP(unit) if unit == "NPC" then return W.trade and W.trade.pvp or false end W.pvp = W.pvp or {}; return W.pvp[UnitName(unit) or ""] or false end
function UnitIsPVPFreeForAll() return false end
function issecretvalue(v) return v == "secret" end
function UnitCreatureType(unit) if unit == "pet" and W.pet then return W.pet.kind end end
function IsInGroup() return #W.party > 0 end
function GetNumGroupMembers() return #W.party > 0 and (#W.party + 1) or 0 end
function UnitIsGroupLeader(unit) return unit == "player" end
function W.join(name)
	W.party[#W.party + 1] = name
	W.fire("GROUP_ROSTER_UPDATE")
end
function W.leave(name)
	for i, n in ipairs(W.party) do if n == name then table.remove(W.party, i) break end end
	W.fire("GROUP_ROSTER_UPDATE")
end
C_PartyInfo = {
	InviteUnit = function(name) W.invites[#W.invites + 1] = name end,
	UninviteUnit = function(name) Restricted("UninviteUnit"); W.kicks[#W.kicks + 1] = name; W.leave(name) end,
}
-- auras: W.auras[name] = stacks of Well-Rested
C_UnitAuras = {
	GetAuraDataBySpellName = function(unit, spell)
		local n = W.auras[UnitName(unit)]
		if spell == "Well-Rested" and n and n > 0 then return { name = spell, applications = n } end
	end,
}

-- chat
C_ChatInfo = { SendChatMessage = function(text, chatType, _, target)
	Restricted("SendChatMessage")
	W.sent[#W.sent + 1] = { text = text, type = chatType, target = target }
end, PerformEmote = function(name) Restricted("PerformEmote"); W.emotes = W.emotes or {}; W.emotes[#W.emotes + 1] = name end }

-- money and the trade window: W.openTrade("Bob"), W.trade.money = 3000, W.trade.mine = true
function GetMoney() return W.money end
function W.openTrade(who)
	W.trade = { who = who, money = 0, mine = false, targetAccepted = false }
	W.fire("TRADE_SHOW")
end
function DeclineGroup() W.declined = (W.declined or 0) + 1 end
function W.buyerAccepts()
	W.trade.targetAccepted = true
	W.fire("TRADE_ACCEPT_UPDATE", 0, 1)
end
function GetTargetTradeMoney() return W.trade and W.trade.money or 0 end
function GetPlayerTradeMoney() return 0 end
function GetTradePlayerItemInfo(i) if W.trade and W.trade.mine and i == 1 then return "Linen Cloth" end end
function AcceptTrade()
	Restricted("AcceptTrade")
	W.accepted = W.accepted + 1
	W.fire("TRADE_ACCEPT_UPDATE", 1, W.trade and W.trade.targetAccepted and 1 or 0)
	if W.trade and W.trade.targetAccepted then W.completeTrade() end
end
function W.completeTrade()
	local t = W.trade
	W.money = W.money + t.money
	W.trade = nil
	W.fire("UI_INFO_MESSAGE", 0, ERR_TRADE_COMPLETE)
	W.fire("TRADE_CLOSED")
	W.fire("PLAYER_MONEY")
end
function CancelTrade() W.cancels = W.cancels + 1; W.trade = nil; W.fire("TRADE_CLOSED") end

return W
