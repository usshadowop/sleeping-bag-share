-- UI: one helper builds every window: drag (S11), minimize to the title bar (S11), Minimize all (S16), in front and
-- opaque (S12), never off the screen (S17), Escape closes (S21), positions and folded state saved, layouts (S14, S18).
local SBS = SleepingBagShare
local UI = {}
SBS.UI = UI

UI.windows = {}      -- every window with a minimize button, in the order made
local levelIndex = 0

local function SaveState(win)
	local db = SBS.DB()
	if not db then return end
	local s = db.windows[win.key] or {}
	db.windows[win.key] = s
	local point, _, relPoint, x, y = win:GetPoint()
	s.point, s.relPoint, s.x, s.y = point, relPoint, x, y
	s.collapsed = win.collapsed and true or false
end

function UI.MaxHeight() return (UIParent:GetHeight() or 768) * 0.85 end

function UI.SetCollapsed(win, on)
	on = on and true or false
	if win.collapsed == on then return end
	if win.secure and InCombatLockdown() then return end -- a window holding a secure button cannot change in combat
	win.collapsed = on
	if on then
		win.body:Hide()
		win.fullHeight = win:GetHeight()
		win:SetHeight(28)
		win.minButton:SetText("+")
	else
		win.body:Show()
		win:SetHeight(win.fullHeight or win.baseHeight)
		win.minButton:SetText("-")
		if win.Redraw then win:Redraw() end
	end
	SaveState(win)
	UI.RefreshMinimizeAll()
end

-- Minimize all (S16): collapse every shown window, or expand them all once every shown one is collapsed
function UI.AllCollapsed()
	local any = false
	for _, w in ipairs(UI.windows) do
		if w:IsShown() then any = true; if not w.collapsed then return false end end
	end
	return any
end
function UI.MinimizeAll(collapse)
	if collapse == nil then collapse = not UI.AllCollapsed() end
	for _, w in ipairs(UI.windows) do
		if w:IsShown() then UI.SetCollapsed(w, collapse) end
	end
	UI.RefreshMinimizeAll()
end
function UI.RefreshMinimizeAll()
	local b = UI.minimizeAllButton
	if b then b:SetText(UI.AllCollapsed() and "++" or "--") end
end

local function Raise(win) win:Raise() end

-- UI.NewWindow(key, globalName, title, width, height, opts)  opts: cog = fn, secure = true, noMinimize = true
function UI.NewWindow(key, name, title, width, height, opts)
	opts = opts or {}
	levelIndex = levelIndex + 1
	local win = CreateFrame("Frame", name, UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	win.key, win.baseHeight, win.secure = key, height, opts.secure
	win:SetSize(width, math.min(height, UI.MaxHeight()))
	win:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	win:SetFrameStrata("DIALOG")
	win:SetFrameLevel(10 + levelIndex * 40)
	win:SetToplevel(true)
	win:SetMovable(true)
	win:EnableMouse(true)
	win:SetClampedToScreen(true)
	if win.SetBackdrop then
		win:SetBackdrop({ edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 16,
			insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	end
	local fill = win:CreateTexture(nil, "BACKGROUND", nil, -8)
	fill:SetPoint("TOPLEFT", 3, -3); fill:SetPoint("BOTTOMRIGHT", -3, 3)
	fill:SetColorTexture(0.05, 0.05, 0.06, 1)

	-- title bar: drag here
	local bar = CreateFrame("Frame", nil, win)
	bar:SetPoint("TOPLEFT", 4, -4); bar:SetPoint("TOPRIGHT", -4, -4); bar:SetHeight(22)
	bar:EnableMouse(true)
	bar:RegisterForDrag("LeftButton")
	bar:SetScript("OnDragStart", function()
		if win.secure and InCombatLockdown() then return end
		Raise(win); win:StartMoving()
	end)
	bar:SetScript("OnDragStop", function() win:StopMovingOrSizing(); SaveState(win) end)
	bar:SetScript("OnMouseDown", function() Raise(win) end)
	win.titleBar = bar
	local text = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	text:SetPoint("LEFT", 6, 0)
	text:SetText(title)
	win.titleText = text

	local close = CreateFrame("Button", nil, bar, "UIPanelCloseButton")
	close:SetSize(24, 24); close:SetPoint("RIGHT", 2, 0)
	close:SetScript("OnClick", function() if not (win.secure and InCombatLockdown()) then win:Hide() end end)
	win.closeButton = close
	local anchor = close
	if opts.cog then
		local cog = CreateFrame("Button", nil, bar)
		cog:SetSize(16, 16); cog:SetPoint("RIGHT", close, "LEFT", -4, 0)
		cog:SetNormalTexture("Interface\\AddOns\\SleepingBagShare\\media\\Gear")
		cog:SetHighlightTexture("Interface\\AddOns\\SleepingBagShare\\media\\Gear", "ADD")
		cog:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Options"); GameTooltip:Show() end)
		cog:SetScript("OnLeave", function() GameTooltip:Hide() end)
		cog:SetScript("OnClick", opts.cog)
		anchor = cog
	end
	local min = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
	min:SetSize(20, 18); min:SetPoint("RIGHT", anchor, "LEFT", -4, 0)
	min:SetText("-")
	min:SetScript("OnClick", function() UI.SetCollapsed(win, not win.collapsed) end)
	min:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("Minimize"); GameTooltip:Show() end)
	min:SetScript("OnLeave", function() GameTooltip:Hide() end)
	win.minButton = min
	UI.windows[#UI.windows + 1] = win

	-- body: everything below the title bar; hiding it folds the window with nothing left to blink
	local body = CreateFrame("Frame", nil, win)
	body:SetPoint("TOPLEFT", 4, -28); body:SetPoint("BOTTOMRIGHT", -4, 4)
	win.body = body

	win:SetScript("OnMouseDown", function() Raise(win) end)
	win.onShow = {}
	win:SetScript("OnShow", function()
		Raise(win)
		win:SetHeight(win.collapsed and 28 or math.min(win.fullHeight or win.baseHeight, UI.MaxHeight()))
		for _, fn in ipairs(win.onShow) do fn(win) end
		UI.RefreshMinimizeAll()
		if SBS.UpdateAwake then SBS.UpdateAwake() end
	end)
	win:SetScript("OnHide", function()
		UI.RefreshMinimizeAll()
		if SBS.UpdateAwake then SBS.UpdateAwake() end
	end)

	-- Escape (S21): a window with a secure button gets a stand-in in UISpecialFrames
	if opts.secure then
		local stand = CreateFrame("Frame", name .. "EscapeStandIn", UIParent)
		stand:Hide()
		stand:SetScript("OnHide", function()
			if not win:IsShown() then return end
			if InCombatLockdown() then stand:Show() else win:Hide() end
		end)
		table.insert(win.onShow, function() stand:Show() end)
		win:HookScript("OnHide", function() stand:Hide() end)
		table.insert(UISpecialFrames, stand:GetName())
	else
		table.insert(UISpecialFrames, name)
	end

	win:Hide()
	return win
end

function UI.OnShow(win, fn) table.insert(win.onShow, fn) end

-- restore position and folded state from the saved table (after ADDON_LOADED)
function UI.Restore(win)
	local db = SBS.DB()
	local s = db and db.windows[win.key]
	if not s then return end
	if s.point then
		win:ClearAllPoints()
		win:SetPoint(s.point, UIParent, s.relPoint or s.point, s.x or 0, s.y or 0)
	end
	if s.collapsed then UI.SetCollapsed(win, true) end
end

-- a scrolling area inside a window's body (S17)
function UI.Scroll(parent, name)
	local sf = CreateFrame("ScrollFrame", name, parent, "UIPanelScrollFrameTemplate")
	sf:SetPoint("TOPLEFT", 4, -4); sf:SetPoint("BOTTOMRIGHT", -26, 4)
	local content = CreateFrame("Frame", nil, sf)
	content:SetSize(10, 10)
	sf:SetScrollChild(content)
	return sf, content
end

function UI.Button(parent, text, width, onClick, tip)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(width or 100, 22)
	b:SetText(text)
	b:SetScript("OnClick", onClick)
	if tip then
		b:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(text, 1, 1, 1); GameTooltip:AddLine(tip, nil, nil, nil, true); GameTooltip:Show() end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end
	return b
end

-- layouts (S14, S18): every window's place, shown or not, and folded or not, saved by name
function UI.LayoutCommand(rest)
	local db = SBS.DB()
	local word, name = (rest or ""):match("^(%S*)%s*(.-)$")
	word = (word or ""):lower()
	if name == "" then name = "Default" end
	if word == "save" then
		local l = {}
		for _, w in ipairs(UI.windows) do
			local point, _, relPoint, x, y = w:GetPoint()
			l[w.key] = { shown = w:IsShown(), collapsed = w.collapsed and true or false, point = point, relPoint = relPoint, x = x, y = y }
		end
		db.layouts[name] = l
		SBS.Print("layout saved: " .. name)
	elseif word == "load" then
		local l = db.layouts[name]
		if not l then SBS.Print("no layout called " .. name) return end
		if InCombatLockdown() then SBS.Print("not in combat") return end
		for _, w in ipairs(UI.windows) do
			local s = l[w.key]
			if s then
				w:ClearAllPoints(); w:SetPoint(s.point or "CENTER", UIParent, s.relPoint or "CENTER", s.x or 0, s.y or 0)
				if s.shown then w:Show() else w:Hide() end
				UI.SetCollapsed(w, s.collapsed)
				SaveState(w)
			end
		end
		SBS.Print("layout loaded: " .. name)
	elseif word == "delete" then
		db.layouts[name] = nil
		SBS.Print("layout deleted: " .. name)
	else
		local names = {}
		for n, l in pairs(db.layouts) do
			local folded = 0
			for _, s in pairs(l) do if s.collapsed then folded = folded + 1 end end
			names[#names + 1] = n .. (folded > 0 and (" (" .. folded .. " folded)") or "")
		end
		table.sort(names)
		SBS.Print("layouts: " .. (#names > 0 and table.concat(names, ", ") or "none") .. ". /sbs layout save|load|delete <name>")
	end
end
