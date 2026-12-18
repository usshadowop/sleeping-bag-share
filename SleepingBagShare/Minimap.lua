-- Minimap button (S9): left click the main window, right click the settings, drag to move around the minimap.
-- A red X over the icon while paused (S23).
local SBS = SleepingBagShare
local MM = {}
SBS.Minimap = MM

local btn

local function Place()
	local angle = math.rad(SBS.DB().minimapAngle or 220)
	local r = (Minimap:GetWidth() / 2) + 5
	btn:ClearAllPoints()
	btn:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * r, math.sin(angle) * r)
end

function MM.Refresh()
	if not btn then return end
	if SBS.DB().showMinimap then btn:Show() else btn:Hide() end
	if SBS.paused then btn.x1:Show(); btn.x2:Show() else btn.x1:Hide(); btn.x2:Hide() end
end

table.insert(SBS.OnLogin, function()
	btn = CreateFrame("Button", "SleepingBagShareMinimapButton", Minimap)
	btn:SetSize(31, 31)
	btn:SetFrameStrata("MEDIUM")
	btn:SetFrameLevel(8)
	btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	btn:RegisterForDrag("LeftButton")
	local bg = btn:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background"); bg:SetSize(24, 24); bg:SetPoint("CENTER")
	local icon = btn:CreateTexture(nil, "ARTWORK")
	icon:SetTexture("Interface\\Icons\\INV_Misc_Bag_08"); icon:SetSize(18, 18); icon:SetPoint("CENTER")
	icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
	local ring = btn:CreateTexture(nil, "OVERLAY")
	ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder"); ring:SetSize(50, 50); ring:SetPoint("TOPLEFT")
	btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	-- the paused X: two red bars, turned 45 degrees
	for i, rot in ipairs({ math.rad(45), math.rad(-45) }) do
		local bar = btn:CreateTexture(nil, "OVERLAY", nil, 7)
		bar:SetColorTexture(0.9, 0.1, 0.1, 0.95); bar:SetSize(20, 3); bar:SetPoint("CENTER")
		bar:SetRotation(rot)
		btn["x" .. i] = bar
	end
	btn:SetScript("OnClick", function(_, button)
		SBS.Asked()
		if button == "RightButton" or SBS.paused then SBS.Settings.Toggle() else SBS.Main.Toggle() end
	end)
	btn:SetScript("OnDragStart", function(self)
		self:SetScript("OnUpdate", function()
			local mx, my = Minimap:GetCenter()
			local cx, cy = GetCursorPosition()
			local scale = Minimap:GetEffectiveScale()
			SBS.DB().minimapAngle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
			Place()
		end)
	end)
	btn:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	btn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText(SBS.TITLE, 1, 1, 1)
		if SBS.paused then GameTooltip:AddLine("Paused. Click for the settings.", 1, 0.3, 0.3) end
		GameTooltip:AddLine("Left click: main window", nil, nil, nil, true)
		GameTooltip:AddLine("Right click: settings", nil, nil, nil, true)
		GameTooltip:AddLine("Drag: move", nil, nil, nil, true)
		GameTooltip:Show()
	end)
	btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
	Place()
	MM.Refresh()
end)
