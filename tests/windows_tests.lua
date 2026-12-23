local W = WOWSTUB
local SBS = SleepingBagShare

-- Escape closes every window (the main one through its stand-in)
SleepingBagShareMain:Show(); SleepingBagShareLogWindow:Show(); SleepingBagShareSettings:Show()
CloseSpecialWindows()
check(not SleepingBagShareMain:IsShown(), "Escape closes the main window")
check(not SleepingBagShareLogWindow:IsShown(), "Escape closes the log window")
check(not SleepingBagShareSettings:IsShown(), "Escape closes the settings window")

-- Minimize all
SleepingBagShareMain:Show(); SleepingBagShareLogWindow:Show()
SBS.UI.MinimizeAll()
check(SleepingBagShareMain.collapsed and SleepingBagShareLogWindow.collapsed, "Minimize all folds every open window")
check(SleepingBagShareMain:IsShown(), "folded windows stay open")
SBS.UI.MinimizeAll()
check(not SleepingBagShareMain.collapsed and not SleepingBagShareLogWindow.collapsed, "a second click expands them")
check(SBS.DB().windows.main and SBS.DB().windows.main.collapsed == false, "the folded state is saved")

-- layouts remember folded or not
SBS.UI.SetCollapsed(SleepingBagShareLogWindow, true)
SBS.UI.LayoutCommand("save Fire")
SBS.UI.SetCollapsed(SleepingBagShareLogWindow, false)
SleepingBagShareMain:Hide()
SBS.UI.LayoutCommand("load Fire")
check(SleepingBagShareMain:IsShown() and SleepingBagShareLogWindow.collapsed, "a layout brings back shown and folded")

-- pause hides everything and puts the X on the minimap button
SBS.SetPaused(true, true)
check(not SleepingBagShareMain:IsShown(), "pause hides the windows")
check(SleepingBagShareMinimapButton.x1:IsShown(), "the minimap button shows the red X while paused")
W.run(1)
check(not SBS.awake and not SBS.Queue.bound, "paused: asleep, no wheel")
SBS.SetPaused(false, true)
check(not SleepingBagShareMinimapButton.x1:IsShown(), "the X goes when resumed")

-- the comeback buttons say their lines in /say on a click
SleepingBagShareMain:Show(); W.run(0.6)
check(SBS.Main.replies[1]:GetText() == "Same as mage" and SBS.Main.replies[2]:GetText() == "Win win win", "the two buttons have their names")
W.press(function() SBS.Main.replies[1]:Click() end)
check(W.sent[#W.sent].type == "SAY" and W.sent[#W.sent].text:find("Mages charging"), "Same as mage says its line")
W.press(function() SBS.Main.replies[2]:Click() end)
check(W.sent[#W.sent].text:find("win win win"), "Win win win says its line")
check(#W.violations == 0, "the clicks are the hardware event")

-- the spot counter
local S = SBS.Sell
local full = S.Spots()
SBS.Main.spotMinus:Click()
check(S.Spots() == full - 1 and SBS.DB().spotAdjust == -1, "- takes a spot off")
SBS.Main.spotMinus:Click()
check(S.Spots() == full - 2, "-2 takes two")
for _ = 1, 6 do SBS.Main.spotMinus:Click() end
check(SBS.DB().spotAdjust == -4 and S.Spots() == 0, "it stops at -4, and spots never go under 0")
for _ = 1, 6 do SBS.Main.spotPlus:Click() end
check(SBS.DB().spotAdjust == 0 and S.Spots() == full, "+ gives them back, up to 0")

-- settings: both places are built from one list, Pause first
check(SBS.Settings.LIST[2].key == "paused", "Pause is the first option")
local hasMinimap = false
for _, o in ipairs(SBS.Settings.LIST) do if o.key == "showMinimap" then hasMinimap = true end; if o.key then check(o.help and o.help ~= "", o.key .. " has help text") end end
check(hasMinimap, "the Show minimap button option exists")
SBS.DB().showMinimap = false; SBS.Minimap.Refresh()
check(not SleepingBagShareMinimapButton:IsShown(), "unticking it hides the button")
SBS.DB().showMinimap = true; SBS.Minimap.Refresh()
check(SleepingBagShareSettings.titleText:GetText():find("v" .. W.version, 1, true), "the settings window shows the version")
