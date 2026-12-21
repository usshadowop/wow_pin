local here, addonDir = ...
here = here or "tests"
addonDir = addonDir or "Option_Pins"

local Stub = dofile(here .. "/wow_stub.lua")

local failures, passes = 0, 0
local function check(cond, msg)
	if cond then passes = passes + 1 else failures = failures + 1; io.stderr:write("FAIL: " .. msg .. "\n") end
end
local function eq(a, b, msg)
	check(a == b, msg .. " (got " .. tostring(a) .. ", want " .. tostring(b) .. ")")
end
local function near(a, b, msg) check(math.abs(a - b) < 0.01, msg .. " (got " .. tostring(a) .. ", want " .. tostring(b) .. ")") end
local function onRing(btn, angleDeg, radius, msg)
	local p = { btn:GetPoint(1) }
	check(p[2] == Minimap and math.abs(p[4] - radius * math.cos(math.rad(angleDeg))) < 0.01
		and math.abs(p[5] - radius * math.sin(math.rad(angleDeg))) < 0.01, msg)
end

Stub.LoadAddon(addonDir, "Option_Pins")
local QT = OptionPins
local mu = OptionPins_music_Button

-- Load: the hand-made music button on the minimap ring. The old hand-made SD/HD button is
-- gone: the Options window's Character Models setting covers it (see the Options section).
eq(#QT.toggles, 1, "one hand-made minimap button registered")
eq(QT.toggles[1].key, "music", "it is Music")
eq(QT.all.sdhd, nil, "no hand-made SD/HD button any more")
eq(_G.OptionPins_sdhd_Button, nil, "and no frame for it")
eq(mu:IsShown(), true, "Music button shown on login")
eq(mu.parent, Minimap, "buttons are children of the Minimap")
check(mu.ring.texture:find("TrackingBorder") ~= nil, "buttons have the standard minimap ring")
eq(OptionPinsDB.buttons.music.enabled, true, "Music saved as enabled by default")
onRing(mu, 200, 75, "Music sits at 200 degrees, half the minimap width + 5 out")
Minimap:SetSize(250, 250)
onRing(mu, 200, 130, "a bigger minimap pushes Music out to its edge")

-- Music: yellow note, red X overlaid while off, drives Sound_EnableMusic.
check(mu.noteHead and mu.noteStem and mu.noteFlag, "note drawn from head, stem and flag")
check(mu.noteHead.vcolor[1] == 1 and mu.noteHead.vcolor[3] == 0, "note is yellow")
check(mu.cross.texture:find("ReadyCheck%-NotReady") ~= nil, "red X uses the ready-check texture")
eq(mu.cross:IsShown(), false, "no red X while music is on")
mu.scripts.OnClick(mu, "LeftButton")
eq(Stub.cvars.Sound_EnableMusic, "0", "click turns music off via the cvar")
eq(mu.cross:IsShown(), true, "red X shown while music is off")
check(mu.noteHead:IsShown() and mu.noteStem:IsShown() and mu.noteFlag:IsShown() and mu.noteHead.alpha == nil, "note stays fully drawn while off, only the X is added")
check(Stub.LastPrint():find("music off") ~= nil, "announces music off")
mu.scripts.OnClick(mu, "LeftButton")
eq(Stub.cvars.Sound_EnableMusic, "1", "second click turns music on")
eq(mu.cross:IsShown(), false, "red X hidden again")
eq(#Stub.sounds, 2, "a sound per flip")

-- Music changed elsewhere (Blizzard's hotkey, Options): CVAR_UPDATE updates the button at once.
SetCVar("Sound_EnableMusic", "0")
eq(mu.cross:IsShown(), true, "external cvar change shows the red X without waiting for the poll")
SetCVar("Sound_EnableMusic", "1")
eq(mu.cross:IsShown(), false, "and hides it again")

-- Changed with no event at all: the poll catches it.
Stub.cvars.Sound_EnableMusic = "0"
Stub.Tick(0.3)
eq(mu.cross:IsShown(), false, "unchanged before the poll interval")
Stub.Tick(0.3)
eq(mu.cross:IsShown(), true, "corrected after the poll interval")
Stub.cvars.Sound_EnableMusic = "1"
Stub.Tick(0.6)

-- Tooltips.
mu.scripts.OnEnter(mu)
check(GameTooltip.lines[1] == "Music" and GameTooltip.lines[2]:find("on") ~= nil, "music tooltip shows the state")
Stub.cvars.Sound_EnableAllSound = "0"
mu.scripts.OnEnter(mu)
check(table.concat(GameTooltip.lines, " "):find("All sound is off") ~= nil, "music tooltip warns when all sound is off")
Stub.cvars.Sound_EnableAllSound = "1"
mu.scripts.OnLeave(mu)

-- Slash commands.
Stub.Slash("music off")
eq(Stub.cvars.Sound_EnableMusic, "0", "/pins music off")
Stub.Slash("music off")
check(Stub.LastPrint():find("already") ~= nil, "/pins music off twice says already")
Stub.Slash("music")
eq(Stub.cvars.Sound_EnableMusic, "1", "bare /pins music flips")
Stub.Slash("music purple")
check(Stub.LastPrint():find("don't know") ~= nil, "unknown value is reported")
Stub.Slash("sdhd")
check(Stub.LastPrint():find("commands:") ~= nil, "/pins sdhd is gone")
Stub.Slash("bogus")
check(Stub.LastPrint():find("commands:") ~= nil, "unknown command prints help")

Stub.Slash("disable music")
eq(mu:IsShown(), false, "/pins disable music hides the button")
eq(OptionPinsDB.buttons.music.enabled, false, "and saves it")
Stub.Slash("enable music")
eq(mu:IsShown(), true, "/pins enable music shows it again")
Stub.Slash("disable nothing")
check(Stub.LastPrint():find("no toggle") ~= nil, "disable of unknown toggle is reported")

Stub.Slash("hide")
eq(mu:IsShown(), false, "/pins hide hides every button")
Stub.Slash("show")
eq(mu:IsShown(), true, "/pins show brings them back")

local n = #Stub.printed
Stub.Slash("list")
eq(#Stub.printed - n, 4, "/pins list prints one line per button and slider")
check(Stub.printed[n + 1]:find("Music") ~= nil and Stub.printed[n + 1]:find("music on") ~= nil, "list shows the music state")

-- Key bindings.
OptionPins_Press("music")
eq(Stub.cvars.Sound_EnableMusic, "0", "binding flips music")
OptionPins_Press("music")
Stub.Slash("key music F11")
eq(Stub.bindings["F11"], "OPTIONPINS_MUSIC", "/pins key binds the toggle's action")
eq(Stub.savedBindings, true, "bindings are saved")
Stub.Slash("key sdhd F12")
check(Stub.LastPrint():find("usage") ~= nil, "the old SD/HD binding is gone")
Stub.Slash("key nothing F12")
check(Stub.LastPrint():find("usage") ~= nil, "bad key command prints usage")

-- Dragging slides a button around the ring.
Stub.cursor.x, Stub.cursor.y = 1000, 800
mu.scripts.OnDragStart(mu)
mu.scripts.OnUpdate(mu, 0.016)
mu.scripts.OnDragStop(mu)
near(OptionPinsDB.buttons.music.angle, 90, "music drag sets its angle from the cursor (90 = top)")
onRing(mu, 90, 130, "music now sits at the top of the ring")
check(mu.scripts.OnUpdate == nil, "drag stop removes the OnUpdate")
Stub.Slash("lock")
mu.scripts.OnDragStart(mu)
check(mu.scripts.OnUpdate == nil, "locked buttons do not drag")
Stub.Slash("unlock")
Stub.Slash("reset")
eq(OptionPinsDB.buttons.music.angle, 200, "/pins reset puts music back at its default angle")

-- The menu (no MenuUtil in the stub, so the fallback frame is exercised).
eq(MenuUtil, nil, "stub has no MenuUtil, fallback menu in use")
mu.scripts.OnClick(mu, "RightButton")
local menu = OptionPinsMenu
check(menu and menu:IsShown(), "right-click opens the menu")
eq(#menu.rows, 4, "one menu row per button and slider")
eq(menu.rows[1].label:GetText(), "Music", "row 1 is Music")
eq(menu.rows[1]:GetChecked(), true, "music row ticked while enabled")
menu.rows[1]:SetChecked(false)
menu.rows[1].scripts.OnClick(menu.rows[1])
eq(mu:IsShown(), false, "unticking Music in the menu hides its button")
eq(OptionPinsDB.buttons.music.enabled, false, "and saves it")
menu.rows[1]:SetChecked(true)
menu.rows[1].scripts.OnClick(menu.rows[1])
eq(mu:IsShown(), true, "ticking it again shows the button")
menu.lock:SetChecked(true)
menu.lock.scripts.OnClick(menu.lock)
eq(OptionPinsDB.locked, true, "menu lock row locks the buttons")
menu.lock:SetChecked(false)
menu.lock.scripts.OnClick(menu.lock)
OptionPinsDB.buttons.music.angle = 10
menu.reset.scripts.OnClick(menu.reset)
eq(OptionPinsDB.buttons.music.angle, 200, "menu reset button resets positions")
menu.close.scripts.OnClick(menu.close)
eq(menu:IsShown(), false, "close button hides the menu")
Stub.Slash("")
eq(menu:IsShown(), true, "bare /pins opens the menu")
menu:Hide()
OptionPins_Press("menu")
eq(menu:IsShown(), true, "menu key binding opens the menu")
menu:Hide()

-- Unknown toggle key.
eq(QT:Press("nope"), false, "unknown toggle returns false")
check(Stub.LastPrint():find("no toggle called") ~= nil, "and says so")

-------------------------------------------------------------------------------
-- Sliders: brightness and contrast
-------------------------------------------------------------------------------
local panel = OptionPinsSliderPanel
local bs = OptionPins_brightness_Slider
local bu = OptionPins_brightness_Undo
local cs = OptionPins_contrast_Slider
local cu = OptionPins_contrast_Undo
local brow = QT.panel.rows.brightness

eq(#QT.sliders, 3, "three sliders registered")
eq(panel:IsShown(), true, "slider panel shown on login")
eq(bs:IsShown() and cs:IsShown(), true, "both slider rows shown")
eq(bs.minV .. "-" .. bs.maxV .. "/" .. bs.step, "0-100/1", "brightness uses Blizzard's 0-100 range in steps of 1")
eq(bs.thumb, "Interface\\Buttons\\UI-SliderBar-Button-Horizontal", "classic slider thumb")
eq(bs:GetValue(), 50, "slider starts at the game's value")
eq(brow.value:GetText(), "50%", "value shown as a percentage")
eq(brow.label:GetText(), "Brightness", "row labelled")
eq(bu:IsEnabled(), false, "undo disabled before anything moved")
check(bu.icon.alpha < 1, "undo icon dimmed while there is nothing to undo")
eq(OptionPinsDB.sliders.brightness.enabled, true, "brightness saved as enabled by default")

-- Several moves in a row still undo to the original value.
bs:SetValue(70)
eq(Stub.cvars.Brightness, "70", "dragging the slider sets the Brightness cvar")
eq(OptionPinsDB.undo.Brightness, 50, "undo point is the value before the first move")
eq(bu:IsEnabled(), true, "undo enabled after a move")
eq(bu.icon.alpha, 1, "undo icon lit")
eq(brow.value:GetText(), "70%", "value text follows")
bs:SetValue(80)
bs.scripts.OnMouseWheel(bs, 1)
eq(Stub.cvars.Brightness, "81", "mouse wheel steps by one")
eq(OptionPinsDB.undo.Brightness, 50, "later moves keep the first undo point")
bu.scripts.OnClick(bu, "LeftButton")
eq(Stub.cvars.Brightness, "50", "undo puts brightness back where it was")
eq(bs:GetValue(), 50, "slider moves back too")
eq(OptionPinsDB.undo.Brightness, nil, "undo point cleared")
eq(bu:IsEnabled(), false, "undo disabled again")
check(Stub.LastPrint():find("back to 50%%") ~= nil, "announces the undo")

-- Sliding back onto the undo point by hand clears it.
bs:SetValue(60)
bs:SetValue(50)
eq(OptionPinsDB.undo.Brightness, nil, "sliding back to the start leaves nothing to undo")

-- Fractional input snaps to the step; values clamp to the range.
bs.scripts.OnValueChanged(bs, 42.6)
eq(Stub.cvars.Brightness, "43", "fractional value snaps to the step")
bs:SetValue(50)

-- Contrast is independent.
cs:SetValue(30)
eq(Stub.cvars.Contrast, "30", "contrast slider sets the Contrast cvar")
eq(OptionPinsDB.undo.Contrast, 50, "contrast has its own undo point")
eq(OptionPinsDB.undo.Brightness, nil, "brightness undo untouched")

-- Changed in Options: the slider follows at once (CVAR_UPDATE), the undo point stays.
SetCVar("Contrast", "65")
eq(cs:GetValue(), 65, "external change moves the slider")
eq(Stub.cvars.Contrast, "65", "and syncing the slider does not write the cvar back")
eq(OptionPinsDB.undo.Contrast, 50, "external change keeps the undo point")
cu.scripts.OnClick(cu, "LeftButton")
eq(Stub.cvars.Contrast, "50", "contrast undo")

-- Undo point survives a reload (it lives in saved variables).
cs:SetValue(20)
eq(OptionPinsDB.undo.Contrast, 50, "undo point saved")
SetCVar("Contrast", "50")
OptionPinsDB.undo.Contrast = nil
QT:RefreshSliders()

-- Right-click anywhere on the slider panel opens the menu.
local menu = OptionPinsMenu
menu:Hide()
bs.scripts.OnMouseUp(bs, "RightButton")
eq(menu:IsShown(), true, "right-click on a slider opens the menu")
menu:Hide()
bu.scripts.OnClick(bu, "RightButton")
eq(menu:IsShown(), true, "right-click on an undo button opens the menu")
eq(Stub.cvars.Brightness, "50", "and does not undo anything")
menu:Hide()
eq(bu:IsEnabled(), false, "undo button disabled here")
bu.scripts.OnMouseUp(bu, "RightButton")
eq(menu:IsShown(), true, "right-click on a disabled undo button still opens the menu")
menu:Hide()
panel.scripts.OnMouseUp(panel, "RightButton")
eq(menu:IsShown(), true, "right-click on the panel background or a label opens the menu")
menu:Hide()
bs.scripts.OnMouseUp(bs, "LeftButton")
eq(menu:IsShown(), false, "left-click on a slider does not open the menu")

-- The menu lists sliders in their own section and can turn each off.
QT:OpenMenu(panel)
eq(#menu.rows >= 4, true, "menu has rows for 1 button and 3 sliders")
eq(menu.rows[2].label:GetText(), "Brightness", "row 2 is the brightness slider")
eq(menu.rows[3].label:GetText(), "Contrast", "row 3 is the contrast slider")
eq(menu.headers[1]:GetText(), "Minimap buttons", "buttons section header")
eq(menu.headers[2]:GetText(), "Slider panel", "slider panel section header")
check(menu.lock.label:GetText():find("sliders") ~= nil, "lock row covers sliders")
menu.rows[2]:SetChecked(false)
menu.rows[2].scripts.OnClick(menu.rows[2])
eq(bs:IsShown(), false, "unticking Brightness hides its row")
eq(cs:IsShown(), true, "contrast row stays")
eq(panel:IsShown(), true, "panel stays while one slider is left")
local oneRow = panel.h
menu.rows[3]:SetChecked(false)
menu.rows[3].scripts.OnClick(menu.rows[3])
eq(panel:IsShown(), true, "panel stays while gamma is left")
menu.rows[4]:SetChecked(false)
menu.rows[4].scripts.OnClick(menu.rows[4])
eq(panel:IsShown(), false, "panel hides when no slider is enabled")
menu.rows[2]:SetChecked(true)
menu.rows[2].scripts.OnClick(menu.rows[2])
menu.rows[3]:SetChecked(true)
menu.rows[3].scripts.OnClick(menu.rows[3])
menu.rows[4]:SetChecked(true)
menu.rows[4].scripts.OnClick(menu.rows[4])
eq(panel:IsShown(), true, "panel back with all sliders")
check(panel.h > oneRow, "panel grows with a second row")
local p1 = { QT.panel.rows.contrast.frame:GetPoint(1) }
check(p1[5] < -10, "contrast row sits below brightness when both are on")
menu:Hide()

-- Panel drag, lock, reset.
panel.scripts.OnDragStart(panel)
eq(panel.moving, true, "panel drags when unlocked")
panel:ClearAllPoints(); panel:SetPoint("CENTER", UIParent, "CENTER", 100, 50)
panel.scripts.OnDragStop(panel)
check(OptionPinsDB.sliderPos and OptionPinsDB.sliderPos[3] == 100, "drag stop saves the panel position")
panel.moving = nil
Stub.Slash("lock")
panel.scripts.OnDragStart(panel)
eq(panel.moving, nil, "locked panel does not drag")
Stub.Slash("unlock")
Stub.Slash("reset")
eq(OptionPinsDB.sliderPos, false, "/pins reset forgets the panel position")
local pp = { panel:GetPoint(1) }
eq(pp[2], Minimap, "panel goes back under the minimap")

-- Collapse / expand the shared slider panel.
local tg = OptionPinsSliderPanelToggle
check(tg ~= nil and tg.parent == panel, "panel has a collapse / expand button")
eq(panel.title:GetText(), "Sliders", "header reads Sliders while expanded")
eq(tg.normal.texture, "Interface\\Buttons\\UI-MinusButton-Up", "minus button while expanded")
local expandedH = panel.h
tg.scripts.OnClick(tg, "LeftButton")
eq(OptionPinsDB.sliderCollapsed, true, "clicking it collapses the panel and saves that")
eq(bs:IsShown() or cs:IsShown(), false, "slider rows hidden while collapsed")
eq(panel:IsShown(), true, "the panel itself stays, as just its header")
eq(panel.title:GetText(), "Sliders (3)", "header shows how many sliders are folded away")
eq(tg.normal.texture, "Interface\\Buttons\\UI-PlusButton-Up", "plus button while collapsed")
check(panel.h < expandedH and panel.h <= 24, "panel shrinks to the header")
tg.scripts.OnEnter(tg)
check(GameTooltip.lines[1]:find("Expand") and GameTooltip.lines[2]:find("3 sliders"), "tooltip offers to expand all 3")
tg.scripts.OnLeave(tg)
SetCVar("Brightness", "60")
eq(bs:IsShown(), false, "a setting change doesn't pop rows back while collapsed")
SetCVar("Brightness", "50")
tg.scripts.OnClick(tg, "LeftButton")
eq(OptionPinsDB.sliderCollapsed, false, "clicking again expands it")
eq(bs:IsShown() and cs:IsShown(), true, "rows back")
eq(bs:GetValue(), 50, "and up to date")
eq(panel.h, expandedH, "full height again")
local rowTop = ({ QT.panel.rows.brightness.frame:GetPoint(1) })[5]
check(rowTop <= -16, "rows start below the header")
Stub.Slash("collapse")
eq(OptionPinsDB.sliderCollapsed, true, "/pins collapse")
Stub.Slash("expand")
eq(OptionPinsDB.sliderCollapsed, false, "/pins expand")
tg.scripts.OnClick(tg, "RightButton")
eq(OptionPinsMenu:IsShown(), true, "right-click on the button opens the menu")
eq(OptionPinsDB.sliderCollapsed, false, "without collapsing")
OptionPinsMenu:Hide()
-- Dragging saves the top-left corner, so collapsing keeps the header in place.
panel.leftX, panel.topY = 820, 640
panel.scripts.OnDragStart(panel)
panel.scripts.OnDragStop(panel)
local sp = OptionPinsDB.sliderPos
eq(table.concat({ sp[1], sp[2], sp[3], sp[4] }, ","), "TOPLEFT,BOTTOMLEFT,820,640", "position saved by its top-left corner")
panel.leftX, panel.topY, panel.moving = nil, nil, nil
Stub.Slash("reset")

-- Show / hide covers the panel too.
Stub.Slash("hide")
eq(panel:IsShown(), false, "/pins hide hides the slider panel")
Stub.Slash("show")
eq(panel:IsShown(), true, "/pins show brings it back")

-- Slash commands.
Stub.Slash("brightness 65")
eq(Stub.cvars.Brightness, "65", "/pins brightness 65")
eq(OptionPinsDB.undo.Brightness, 50, "chat changes also keep an undo point")
eq(bs:GetValue(), 65, "slider follows a chat change")
Stub.Slash("brightness")
check(Stub.LastPrint():find("65%%") and Stub.LastPrint():find("undo goes back to 50%%"), "bare /pins brightness reports value and undo point")
Stub.Slash("brightness undo")
eq(Stub.cvars.Brightness, "50", "/pins brightness undo")
Stub.Slash("brightness undo")
check(Stub.LastPrint():find("nothing to undo") ~= nil, "second undo says nothing to undo")
Stub.Slash("contrast 140")
check(Stub.LastPrint():find("usage") ~= nil, "out-of-range value prints usage")
eq(Stub.cvars.Contrast, "50", "and changes nothing")
Stub.Slash("disable contrast")
eq(cs:IsShown(), false, "/pins disable contrast hides its row")
check(Stub.LastPrint():find("Contrast slider off") ~= nil, "names it as a slider")
Stub.Slash("enable contrast")
eq(cs:IsShown(), true, "/pins enable contrast shows it")
local n0 = #Stub.printed
Stub.Slash("list")
eq(#Stub.printed - n0, 4, "/pins list covers 1 button and 3 sliders")
check(Stub.printed[n0 + 2]:find("Brightness") and Stub.printed[n0 + 2]:find("now: 50%%"), "list shows the brightness value")

-- Tooltips.
bu.scripts.OnEnter(bu)
check(GameTooltip.lines[2]:find("Nothing to undo") ~= nil, "undo tooltip says when there is nothing to undo")
bs:SetValue(55)
check(GameTooltip.lines[2]:find("Back to 50%%") ~= nil, "open undo tooltip updates to show the target")
bu.scripts.OnLeave(bu)
bu.scripts.OnClick(bu, "LeftButton")
bs.scripts.OnEnter(bs)
check(GameTooltip.lines[1]:find("Brightness") and GameTooltip.lines[1]:find("50%%"), "slider tooltip shows name and value")
bs.scripts.OnLeave(bs)

-- The game refuses the change: one warning, slider snaps back, no bogus undo point.
Stub.lockedCVars.Contrast = true
cs:SetValue(80)
eq(Stub.cvars.Contrast, "50", "refused write leaves the cvar alone")
eq(cs:GetValue(), 50, "slider snaps back to the real value")
eq(OptionPinsDB.undo.Contrast, nil, "no undo point for a refused change")
check(Stub.LastPrint():find("did not accept") ~= nil, "warns once")
local n1 = #Stub.printed
cs:SetValue(81)
eq(#Stub.printed, n1, "no repeat warning")
Stub.lockedCVars.Contrast = nil

-- A client without the cvar: the row hides and the menu says why.
Stub.cvars.Brightness = nil
QT:RefreshSliders()
eq(bs:IsShown(), false, "brightness row hidden without the cvar")
eq(cs:IsShown(), true, "contrast row unaffected")
QT:OpenMenu(panel)
check(menu.rows[2].label:GetText():find("no Brightness setting") ~= nil, "menu row shows the reason")
menu:Hide()
Stub.cvars.Brightness = "50"
QT:RefreshSliders()
eq(bs:IsShown(), true, "row back when the cvar exists")

-- Gamma: a plain number in 0.1 steps from 0.3 to 2.8.
local gs = OptionPins_gamma_Slider
local gu = OptionPins_gamma_Undo
local grow = QT.panel.rows.gamma
eq(gs:IsShown(), true, "gamma row shown")
eq(grow.label:GetText(), "Gamma", "gamma row labelled")
eq(gs.minV .. "-" .. gs.maxV .. "/" .. gs.step, "0.3-2.8/0.1", "gamma uses Blizzard's 0.3-2.8 range in steps of 0.1")
eq(gs:GetValue(), 1, "gamma slider starts at the game's 1.0")
eq(grow.value:GetText(), "1.0", "gamma shown to one decimal, not as a percentage")
local gp = { QT.panel.rows.gamma.frame:GetPoint(1) }
local cp = { QT.panel.rows.contrast.frame:GetPoint(1) }
check(gp[5] < cp[5], "gamma row sits below contrast")
gs:SetValue(1.2)
eq(Stub.cvars.Gamma, "1.2", "gamma written without float noise")
eq(grow.value:GetText(), "1.2", "value text 1.2")
eq(OptionPinsDB.undo.Gamma, 1, "gamma undo point is 1.0")
gs.scripts.OnMouseWheel(gs, 1)
eq(Stub.cvars.Gamma, "1.3", "mouse wheel steps gamma by 0.1")
gs.scripts.OnMouseWheel(gs, -1)
gs.scripts.OnMouseWheel(gs, -1)
eq(Stub.cvars.Gamma, "1.1", "wheel down twice")
gs.scripts.OnValueChanged(gs, 1.234)
eq(Stub.cvars.Gamma, "1.2", "fractional input snaps to 0.1")
gs:SetValue(5)
eq(Stub.cvars.Gamma, "2.8", "clamped to the 2.8 maximum")
gs:SetValue(0)
eq(Stub.cvars.Gamma, "0.3", "clamped to the 0.3 minimum")
gu.scripts.OnClick(gu, "LeftButton")
eq(tonumber(Stub.cvars.Gamma), 1, "gamma undo back to 1.0")
eq(OptionPinsDB.undo.Gamma, nil, "gamma undo point cleared")
gs:SetValue(1.4)
gs:SetValue(1.0)
eq(OptionPinsDB.undo.Gamma, nil, "sliding gamma back to 1.0 leaves nothing to undo")
SetCVar("Gamma", "0.8")
eq(gs:GetValue(), 0.8, "gamma follows a change made in Options")
eq(grow.value:GetText(), "0.8", "and shows it")
SetCVar("Gamma", "1.0")
Stub.Slash("gamma 1.5")
eq(Stub.cvars.Gamma, "1.5", "/pins gamma 1.5")
Stub.Slash("gamma undo")
eq(tonumber(Stub.cvars.Gamma), 1, "/pins gamma undo")
Stub.Slash("gamma 3")
check(Stub.LastPrint():find("<0.3%-2.8>") ~= nil, "gamma usage shows the real 0.3-2.8 range")
Stub.Slash("contrast 140")
check(Stub.LastPrint():find("<0%-100>") ~= nil, "contrast usage still shows 0-100")
n0 = #Stub.printed
Stub.Slash("list")
check(Stub.printed[n0 + 4]:find("Gamma") and Stub.printed[n0 + 4]:find("<0.3%-2.8>") and Stub.printed[n0 + 4]:find("now: 1.0"), "list shows gamma range and value")
QT:OpenMenu(panel)
eq(menu.rows[4].label:GetText(), "Gamma", "menu row 4 is gamma")
menu:Hide()
Stub.Slash("disable gamma")
eq(gs:IsShown(), false, "/pins disable gamma hides its row")
Stub.Slash("enable gamma")
eq(gs:IsShown(), true, "/pins enable gamma shows it")

-- Fresh saved variables from 1.0.x gain the slider tables.
check(type(OptionPinsDB.sliders) == "table" and OptionPinsDB.sliderPos ~= nil, "slider settings present in saved variables")

-------------------------------------------------------------------------------
-- Options window integration
-------------------------------------------------------------------------------
Stub.cvars.autoLootDefault = "0"
Stub.cvars.hideTips = "0"
Stub.cvars.cameraSmoothStyle = "1"
Stub.cvars.gxMaximize = "1"
Stub.cvars.maxFPSToggle = "1"
Stub.cvars.maxFPS = "60"

local CF = Settings.CommitFlag
local sAutoLoot = Stub.CVarSetting("autoLootDefault", "boolean", "Auto Loot")
local sTips = Stub.CVarSetting("hideTips", "boolean", "Show Tips", { negate = true })
local sCamera = Stub.CVarSetting("cameraSmoothStyle", "number", "Camera Following Style")
local cameraChoices = function()
	return { { value = 0, label = "Never" }, { value = 1, label = "Smart" }, { value = 2, label = "Always" } }
end
local sSelfCast = Stub.ProxySetting("PROXY_SELF_CAST", "boolean", "Self Cast", false)
local sWindowed = Stub.CVarSetting("gxMaximize", "boolean", "Windowed Mode", { flags = CF.GxRestart })
local sFPSToggle = Stub.CVarSetting("maxFPSToggle", "boolean", "Max Foreground FPS")
local sFPS = Stub.CVarSetting("maxFPS", "number", "Max FPS")
local fpsOptions = { minValue = 8, maxValue = 200, steps = 192, formatters = { [2] = function(v) return string.format("%d fps", v) end } }
local sBright = Stub.CVarSetting("Brightness", "number", "Brightness")
local brightOptions = { minValue = 0, maxValue = 100, steps = 100, formatters = { [2] = function(v) return string.format("%d%%", v) end } }
local sGammaSet = Stub.CVarSetting("Gamma", "number", "Gamma")
local gammaOptions = { minValue = 0.3, maxValue = 2.8, steps = 25 }
local sMusic = Stub.CVarSetting("Sound_EnableMusic", "boolean", "Music")
local sTexture = Stub.ProxySetting("PROXY_TEXTURE", "number", "Texture Resolution", 1)
local textureChoices = function()
	return { { value = 0, label = "Low" }, { value = 1, label = "Medium" }, { value = 2, label = "High" } }
end

local iAutoLoot = Stub.Init({ setting = sAutoLoot, name = "Auto Loot" })
local iTips = Stub.Init({ setting = sTips, name = "Show Tips" })
local iCamera = Stub.Init({ setting = sCamera, name = "Camera Following Style", options = cameraChoices })
local iSelfCast = Stub.Init({ setting = sSelfCast, name = "Self Cast" })
local iWindowed = Stub.Init({ setting = sWindowed, name = "Windowed Mode" })
local iFPS = Stub.Init({ name = "Max Foreground FPS", cbSetting = sFPSToggle, cbLabel = "Max Foreground FPS",
	sliderSetting = sFPS, sliderOptions = fpsOptions, sliderLabel = "Max FPS" })
local iButtonRow = Stub.Init({ name = "Keybindings", buttonText = "Open" })
local iIndented = Stub.Init({ setting = sAutoLoot, name = "Auto Loot" }, 15)
local iBright = Stub.Init({ setting = sBright, name = "Brightness", options = brightOptions })
local iGamma = Stub.Init({ setting = sGammaSet, name = "Gamma", options = gammaOptions })
local iMusic = Stub.Init({ setting = sMusic, name = "Music" })
local iTexture = Stub.Init({ setting = sTexture, name = "Texture Resolution", options = textureChoices })
-- Options > Graphics "Character Models": a proxy (Preset.lua) whose setter calls C_GameRules.
local sModels = Stub.ProxySetting("PROXY_CHARACTER_MODELS_TOGGLE", "boolean", "Character Models", false)
local modelChoices = function()
	return { { value = true, label = "Standard Definition" }, { value = false, label = "High Definition" } }
end
local iModels = Stub.Init({ setting = sModels, name = "Character Models", options = modelChoices })

-- The Graphics Quality block: one initializer holding every quality setting, keyed by CVar.
do
local function QSetting(cvar, var, name, value, minQ)
	Stub.cvars[cvar] = tostring(value)
	local s = Stub.ProxySetting(var, "number", name, value)
	s.cvar, s.minQualityValue = cvar, minQ or -1
	return s
end
local qBase = {
	graphicsQuality = QSetting("graphicsQuality", "PROXY_GRAPHICS_QUALITY", "Graphics Quality", 0),
	graphicsShadowQuality = QSetting("graphicsShadowQuality", "PROXY_SHADOW_QUALITY", "Shadow Quality", 0),
	graphicsParticleDensity = QSetting("graphicsParticleDensity", "PROXY_PARTICLE_DENSITY", "Particle Density", 2, 1),
	graphicsProjectedTextures = QSetting("graphicsProjectedTextures", "PROXY_PROJECTED_TEXTURES", "Projected Textures", 0),
	graphicsViewDistance = QSetting("graphicsViewDistance", "PROXY_VIEW_DISTANCE", "View Distance", 3),
}
local qRaid = {
	raidGraphicsQuality = QSetting("raidGraphicsQuality", "PROXY_RAID_GRAPHICS_QUALITY", "Graphics Quality", 0),
	raidGraphicsShadowQuality = QSetting("raidGraphicsShadowQuality", "PROXY_RAID_SHADOW_QUALITY", "Shadow Quality", 1),
}
Stub.iQuality = Stub.Init({ name = "Graphics Quality", settings = qBase, raidSettings = qRaid }, 0, "SettingsAdvancedQualitySectionTemplate")
-- Shadow Quality 5 (Ultra High) is not supported on this machine, in either tab.
function IsGraphicsSettingValueSupported(cvar, value, raid)
	if (cvar == "graphicsShadowQuality" or cvar == "raidGraphicsShadowQuality") and value == 5 then return 2 end
	return 0
end
-- Each quality level's value for a row: the level itself, capped at 4.
function GetGraphicsCVarValueForQualityLevel(cvar, level, raid) return math.min(level, 4) end
end

local advanced = Stub.Category("Advanced", { iTexture })
Stub.categories = {
	Stub.Category("Gameplay", { iAutoLoot, iTips, iCamera, iSelfCast, iWindowed, iFPS, iButtonRow }),
	Stub.Category("Graphics", { iModels, iBright, iGamma, Stub.iQuality }, { advanced }),
	Stub.Category("Audio", { iMusic }),
}

-- The add-on page under Options > AddOns.
eq(#Stub.addonCategories, 1, "Option Pins page registered under Options > AddOns")
eq(Stub.addonCategories[1]:GetName(), "Option Pins", "page is named Option Pins")
check(Stub.addonSettings.OptionPins_AllowProxy ~= nil, "page has the 'allow Blizzard code' switch")
check(Stub.addonSettings.OptionPins_Locked and Stub.addonSettings.OptionPins_Shown, "page has lock and show switches")
eq(Stub.addonSettings.OptionPins_SDHD, nil, "the old SD/HD switch is gone from the page")

Stub.Fire("SETTINGS_LOADED")
local infos = QT.optionInfos
eq(infos.autoLootDefault and infos.autoLootDefault.kind, "toggle", "Auto Loot read as an on/off setting")
eq(infos.autoLootDefault.backing, "cvar", "Auto Loot is CVar-backed")
eq(infos.cameraSmoothStyle and infos.cameraSmoothStyle.kind, "cycle", "dropdown read as a cycle setting")
eq(infos.PROXY_SELF_CAST and infos.PROXY_SELF_CAST.backing, "proxy", "proxy setting recognised")
eq(infos.gxMaximize and infos.gxMaximize.restart, true, "restart-only setting recognised")
eq(infos.maxFPSToggle and infos.maxFPSToggle.kind, "toggle", "combined row: checkbox part")
eq(infos.maxFPS and infos.maxFPS.kind, "slider", "combined row: slider part")
eq(infos.maxFPS.step, 1, "slider step from Blizzard's steps count")
eq(infos.Gamma.step, 0.1, "gamma step 0.1 from 25 steps over 0.3-2.8")
eq(infos.PROXY_TEXTURE and infos.PROXY_TEXTURE.category, "Advanced", "subcategories are scanned")
eq(infos.Keybindings, nil, "button rows are not settings")

-- Finds the boxes Option Pins put on a Blizzard row (our CheckButtons parented to it).
local function Boxes(row)
	local out = {}
	for _, f in ipairs(Stub.frames) do
		if f.parent == row and f.objectType == "CheckButton" then out[#out + 1] = f end
	end
	return out
end

local function Keys(t)
	local k = {}
	for key in pairs(t) do k[key] = true end
	return k
end

-- A row Option Pins never touches, for comparison.
local plain = CreateFrame("Frame", nil, UIParent)
plain.data = iAutoLoot.data

-- Plain on/off row.
local r1 = Stub.ShowRow(iAutoLoot)
local b = Boxes(r1)
eq(#b, 4, "four boxes made for a row (two pairs)")
eq(b[1]:IsShown() and b[2]:IsShown(), true, "first pair shown")
eq(b[3]:IsShown() or b[4]:IsShown(), false, "second pair hidden on a single-setting row")
eq(b[1].kind .. "/" .. b[2].kind, "float/bubble", "on/off row: floating button, minimap button")
local bp1, bp2 = { b[1]:GetPoint(1) }, { b[2]:GetPoint(1) }
check(bp1[1] == "LEFT" and bp1[4] == 2 and bp2[4] == 19, "boxes sit in the left gutter before the label")
check(b[2].normal.vcolor and b[2].normal.vcolor[3] == 1 and b[2].normal.vcolor[1] < 1, "second box is tinted blue")
eq(b[1].normal.texture, "Interface\\Buttons\\UI-CheckBox-Up", "boxes use the standard check box art")
check(b[1]:GetFrameLevel() > r1:GetFrameLevel() + 5 and b[2]:GetFrameLevel() == b[1]:GetFrameLevel(), "boxes sit above the row's hover frame so they get the click")
local plainKeys, rowKeys = Keys(plain), Keys(r1)
local extra = {}
for key in pairs(rowKeys) do if not plainKeys[key] then extra[#extra + 1] = key end end
eq(#extra, 0, "the hook stores nothing on Blizzard's row frame (" .. table.concat(extra, ",") .. ")")
eq(b[1]:GetChecked(), false, "nothing ticked yet")

-- Indented rows shift the boxes with the label.
local rIndent = Stub.ShowRow(iIndented)
local ib = Boxes(rIndent)
check(({ ib[1]:GetPoint(1) })[4] == 17, "boxes follow the row's indent")

-- Tick the floating-button box.
b[1]:SetChecked(true)
b[1].scripts.OnClick(b[1])
local fl = _G["OptionPins_autoLootDefault_float_Float"]
check(fl ~= nil and fl:IsShown(), "ticking the first box adds a floating button")
eq(QT.all["autoLootDefault@float"].kind, "float", "registered as a floating button")
eq(fl.text:GetText(), "Auto Loot", "floating button shows the setting's name")
check(fl.text.color[1] == 1 and fl.text.color[3] == 0, "in yellow")
eq(fl.icon.texture, "Interface\\RaidFrame\\ReadyCheck-NotReady", "red X while off")
check(Stub.LastPrint():find("added as a floating button") ~= nil, "says it was added")
fl.scripts.OnClick(fl, "LeftButton")
eq(Stub.cvars.autoLootDefault, "1", "clicking the floating button turns Auto Loot on")
eq(fl.icon.texture, "Interface\\RaidFrame\\ReadyCheck-Ready", "green check while on")
fl.scripts.OnClick(fl, "LeftButton")
eq(Stub.cvars.autoLootDefault, "0", "and off again")
fl.scripts.OnClick(fl, "RightButton")
eq(OptionPinsMenu:IsShown(), true, "right-click on a floating button opens the menu")
local found
for i, row in ipairs(OptionPinsMenu.rows) do
	if row:IsShown() and row.label:GetText() == "Auto Loot" then found = i end
end
check(found ~= nil, "menu lists the new floating button")
local hdr = {}
for _, fs in ipairs(OptionPinsMenu.headers) do if fs:IsShown() then hdr[#hdr + 1] = fs:GetText() end end
eq(table.concat(hdr, ","), "Minimap buttons,Floating buttons,Slider panel", "menu has a section per kind in use")
OptionPinsMenu:Hide()

-- Tick the minimap-button box.
b[2]:SetChecked(true)
b[2].scripts.OnClick(b[2])
local bub = _G["OptionPins_autoLootDefault_bubble_Button"]
check(bub ~= nil and bub:IsShown(), "ticking the second box adds a minimap button")
eq(bub.parent, Minimap, "on the minimap")
eq(bub.label:GetText(), "AL", "bubble shows the initials in yellow")
eq(bub.cross:IsShown(), true, "red X over it while off")
bub.scripts.OnClick(bub, "LeftButton")
eq(Stub.cvars.autoLootDefault, "1", "bubble turns it on")
eq(bub.cross:IsShown(), false, "X gone while on")
eq(fl.icon.texture, "Interface\\RaidFrame\\ReadyCheck-Ready", "the floating button for the same setting follows")
local ap = { bub:GetPoint(1) }
check(math.abs(ap[4] - 130 * math.cos(math.rad(180))) < 0.01, "first generic bubble sits at 180 degrees")

-- Alt-click removes a minimap button or floating button without touching the setting.
local cvBefore = Stub.cvars.autoLootDefault
Stub.alt = true
bub.scripts.OnClick(bub, "LeftButton")
Stub.alt = false
eq(bub:IsShown(), false, "alt-click removes the minimap button")
eq(OptionPinsDB.buttons["autoLootDefault@bubble"].enabled, false, "and saves that")
eq(Stub.cvars.autoLootDefault, cvBefore, "the setting itself is not changed")
check(Stub.LastPrint():find("Auto Loot button removed") ~= nil, "says it was removed and how to add it back")
eq(b[2]:GetChecked(), false, "its box in the Options window unticks")
b[2]:SetChecked(true)
b[2].scripts.OnClick(b[2])
eq(bub:IsShown(), true, "ticking the box brings it back")
Stub.alt = true
fl.scripts.OnClick(fl, "LeftButton")
Stub.alt = false
eq(fl:IsShown(), false, "alt-click removes a floating button")
eq(Stub.cvars.autoLootDefault, cvBefore, "without changing the setting")
eq(b[1]:GetChecked(), false, "its box unticks too")
QT:SetEnabled("autoLootDefault@float", true)
eq(fl:IsShown(), true, "re-enabled from the menu")
Stub.alt = true
mu.scripts.OnClick(mu, "LeftButton")
Stub.alt = false
eq(mu:IsShown(), false, "alt-click works on hand-made buttons (Music)")
eq(Stub.cvars.Sound_EnableMusic, "1", "music left as it was")
QT:SetEnabled("music", true)
bub.scripts.OnEnter(bub)
check(table.concat(GameTooltip.lines, " "):find("Alt%-click to remove") ~= nil, "tooltip mentions alt-click")
bub.scripts.OnLeave(bub)

-- Change in Options: both controls follow.
SetCVar("autoLootDefault", "0")
eq(bub.cross:IsShown(), true, "bubble follows a change made in Options")
eq(fl.icon.texture, "Interface\\RaidFrame\\ReadyCheck-NotReady", "floating button follows too")

-- Untick hides; re-showing the row reflects saved state.
b[1]:SetChecked(false)
b[1].scripts.OnClick(b[1])
eq(fl:IsShown(), false, "unticking removes the floating button")
eq(OptionPinsDB.floats["autoLootDefault@float"].enabled, false, "and saves that")
local r1b = Stub.ShowRow(iAutoLoot)
local b2 = Boxes(r1b)
eq(b2[1]:GetChecked(), false, "a fresh row shows the first box unticked")
eq(b2[2]:GetChecked(), true, "and the second ticked")
QT:SetEnabled("autoLootDefault@float", true)
eq(b[1]:GetChecked(), true, "ticking from the menu updates boxes already on screen")

-- Inverted setting (NegateBoolean): "Show Tips" is on while hideTips is 0.
local rt = Stub.ShowRow(iTips)
local tb = Boxes(rt)
tb[1]:SetChecked(true)
tb[1].scripts.OnClick(tb[1])
local tf = _G["OptionPins_hideTips_float_Float"]
eq(tf.icon.texture, "Interface\\RaidFrame\\ReadyCheck-Ready", "inverted setting reads as on")
tf.scripts.OnClick(tf, "LeftButton")
eq(Stub.cvars.hideTips, "1", "turning 'Show Tips' off writes hideTips = 1")
eq(tf.icon.texture, "Interface\\RaidFrame\\ReadyCheck-NotReady", "and shows off")

-- Dropdown: cycle button.
local rc = Stub.ShowRow(iCamera)
local cb = Boxes(rc)
eq(cb[1].kind .. "/" .. cb[2].kind, "float/bubble", "dropdown rows get the same two boxes")
cb[1]:SetChecked(true)
cb[1].scripts.OnClick(cb[1])
local cf = _G["OptionPins_cameraSmoothStyle_float_Float"]
eq(cf.text:GetText(), "Camera Following Style: Smart", "cycle button shows name and current choice")
eq(cf.icon:IsShown(), false, "no check/X icon on a cycle button")
cf.scripts.OnClick(cf, "LeftButton")
eq(Stub.cvars.cameraSmoothStyle, "2", "click moves to the next choice")
eq(cf.text:GetText(), "Camera Following Style: Always", "label follows")
cf.scripts.OnClick(cf, "LeftButton")
eq(Stub.cvars.cameraSmoothStyle, "0", "wraps around to the first choice")
Stub.shift = true
cf.scripts.OnClick(cf, "LeftButton")
Stub.shift = false
eq(Stub.cvars.cameraSmoothStyle, "2", "shift-click goes back")
check(Stub.LastPrint():find("Always") ~= nil, "announces the choice by name")
cf.scripts.OnEnter(cf)
local tipText = table.concat(GameTooltip.lines, " | ")
check(tipText:find("shift%-click") ~= nil, "cycle tooltip mentions shift-click")
cf.scripts.OnLeave(cf)
cb[2]:SetChecked(true)
cb[2].scripts.OnClick(cb[2])
local cbub = _G["OptionPins_cameraSmoothStyle_bubble_Button"]
eq(cbub.label:GetText(), "A", "dropdown bubble shows the current choice (Always), not the setting's initials")
cbub.scripts.OnClick(cbub, "LeftButton")
eq(cbub.label:GetText(), "N", "and follows it (Never)")
eq(cbub.cross:IsShown(), false, "no red X on a dropdown bubble")

-- Dropdown minimap buttons show the current choice, shortened.
eq(QT.ChoiceAbbrev("Standard Definition"), "SD", "two words: initials")
eq(QT.ChoiceAbbrev("High Definition"), "HD", "HD")
eq(QT.ChoiceAbbrev("HD"), "HD", "short labels stay as they are")
eq(QT.ChoiceAbbrev("2x"), "2x", "including numbers")
eq(QT.ChoiceAbbrev("Medium (Med)"), "Med", "a short code in brackets wins")
eq(QT.ChoiceAbbrev("Never"), "N", "one long word: its first letter")
eq(QT.ChoiceAbbrev("|cffff0000High Definition|r"), "HD", "colour codes are ignored")

-- Character Models (SD / HD): replaces the old hand-made button.
local im = infos.PROXY_CHARACTER_MODELS_TOGGLE
eq(im and im.kind, "cycle", "Character Models read as a dropdown")
eq(im.backing, "direct", "applied through C_GameRules, not Blizzard's setter")
local rcm = Stub.ShowRow(iModels)
local cmb = Boxes(rcm)
eq(OptionPinsDB.allowProxy, false, "(Blizzard code not allowed)")
eq(cmb[1]:IsEnabled() and cmb[2]:IsEnabled(), true, "Character Models boxes work without the Blizzard-code switch")
cmb[2]:SetChecked(true)
cmb[2].scripts.OnClick(cmb[2])
local cm = _G["OptionPins_PROXY_CHARACTER_MODELS_TOGGLE_bubble_Button"]
check(cm and cm:IsShown(), "Character Models minimap button added")
eq(cm.label:GetText(), "HD", "shows HD while HD models are active")
check(cm.label.color[1] == 1 and cm.label.color[3] == 0, "in yellow")
eq(cm.cross:IsShown(), false, "no red X")
local nProxy, nSet = #Stub.proxyCalls, #Stub.game.setCalls
cm.scripts.OnClick(cm, "LeftButton")
eq(Stub.game.sd, true, "click switches to SD")
eq(cm.label:GetText(), "SD", "and shows SD")
local lastSet = Stub.game.setCalls[#Stub.game.setCalls]
eq(tostring(lastSet[1]) .. "/" .. lastSet[2], "true/3", "SetSDHDToggleValue(true, OptionsMenu)")
eq(#Stub.proxyCalls, nProxy, "Blizzard's proxy setter is never run")
check(Stub.LastPrint():find("Standard Definition") ~= nil, "announces Standard Definition")
cm.scripts.OnClick(cm, "LeftButton")
eq(Stub.game.sd, false, "and back to HD")
eq(cm.label:GetText(), "HD", "shows HD")
Stub.game.sd = true
Stub.Tick(0.6)
eq(cm.label:GetText(), "SD", "follows a change made in the Barbershop (poll)")
Stub.game.sd = false
Stub.Tick(0.6)
cmb[1]:SetChecked(true)
cmb[1].scripts.OnClick(cmb[1])
local cmf = _G["OptionPins_PROXY_CHARACTER_MODELS_TOGGLE_float_Float"]
eq(cmf.text:GetText(), "Character Models: High Definition", "floating button shows the choice in full")
cmf.scripts.OnClick(cmf, "LeftButton")
eq(cmf.text:GetText(), "Character Models: Standard Definition", "and follows it")
eq(cm.label:GetText(), "SD", "the minimap button follows the floating one")
cmf.scripts.OnClick(cmf, "LeftButton")
Stub.game.toggleEnabled = false
QT:Refresh()
QT:RefreshOptionBoxes()
eq(cm:IsShown() or cmf:IsShown(), false, "hidden when the realm turns the switch off")
eq(cmb[2]:IsEnabled(), false, "boxes grey out")
cmb[2].scripts.OnEnter(cmb[2])
check(table.concat(GameTooltip.lines, " "):find("turned off") ~= nil, "tooltip says the switch is off")
cmb[2].scripts.OnLeave(cmb[2])
nSet = #Stub.game.setCalls
QT:Press("PROXY_CHARACTER_MODELS_TOGGLE@bubble")
eq(#Stub.game.setCalls, nSet, "no client call while it is off")
Stub.game.toggleEnabled = true
QT:Refresh()
QT:RefreshOptionBoxes()
eq(cm:IsShown(), true, "back when the switch is on again")
local savedGR = C_GameRules
C_GameRules = nil
QT:Refresh()
eq(cm:IsShown(), false, "hidden on a client without the API")
eq(QT:Press("PROXY_CHARACTER_MODELS_TOGGLE@bubble"), false, "and does nothing")
check(Stub.LastPrint():find("no SD/HD model switch") ~= nil, "says why")
C_GameRules = savedGR
QT:Refresh()

-- Proxy setting: greyed until allowed, never in combat.
local rs = Stub.ShowRow(iSelfCast)
local sb = Boxes(rs)
eq(sb[1]:IsEnabled(), false, "proxy setting boxes are disabled by default")
sb[1].scripts.OnEnter(sb[1])
check(table.concat(GameTooltip.lines, " "):find("runs Blizzard code") ~= nil, "tooltip explains why")
sb[1].scripts.OnLeave(sb[1])
Stub.addonSettings.OptionPins_AllowProxy:SetValue(true)
eq(OptionPinsDB.allowProxy, true, "the Options > AddOns switch allows them")
eq(sb[1]:IsEnabled(), true, "boxes enable at once")
sb[1]:SetChecked(true)
sb[1].scripts.OnClick(sb[1])
local pf = _G["OptionPins_PROXY_SELF_CAST_float_Float"]
pf.scripts.OnClick(pf, "LeftButton")
eq(sSelfCast.value, true, "proxy setting changed through Blizzard's setting object")
local last = Stub.proxyCalls[#Stub.proxyCalls]
eq(last[1] .. "/" .. tostring(last[3]), "PROXY_SELF_CAST/true", "with immediate = true, so it applies without the Apply button")
Stub.combat = true
local nCalls = #Stub.proxyCalls
pf.scripts.OnClick(pf, "LeftButton")
Stub.combat = false
eq(#Stub.proxyCalls, nCalls, "never called in combat")
eq(sSelfCast.value, true, "value unchanged in combat")
check(Stub.LastPrint():find("in combat") ~= nil, "says why")
Stub.Slash("blizzard off")
eq(OptionPinsDB.allowProxy, false, "/pins blizzard off")
eq(pf:IsShown(), false, "proxy controls hide when not allowed")
eq(sb[1]:IsEnabled(), false, "and their boxes grey out")
Stub.Slash("blizzard on")
eq(pf:IsShown(), true, "/pins blizzard on brings them back")
Stub.Slash("blizzard off")

-- Restart-only setting: can't be pinned.
local rw = Stub.ShowRow(iWindowed)
local wb = Boxes(rw)
eq(wb[1]:IsEnabled() or wb[2]:IsEnabled(), false, "restart-only setting boxes are disabled")
wb[1].scripts.OnEnter(wb[1])
check(table.concat(GameTooltip.lines, " "):find("restarting") ~= nil, "tooltip explains it needs a restart")
wb[1].scripts.OnLeave(wb[1])

-- Combined checkbox + slider row: second pair at the right edge for the slider.
local rf = Stub.ShowRow(iFPS)
local fb = Boxes(rf)
eq(fb[1].kind .. "/" .. fb[2].kind, "float/bubble", "combined row: checkbox part gets button boxes")
eq(fb[3]:IsShown() and fb[4]:IsShown(), true, "combined row: second pair shown")
eq(fb[3].kind .. "/" .. fb[4].kind, "block/slider", "combined row: slider part gets slider boxes")
check(({ fb[3]:GetPoint(1) })[1] == "RIGHT", "second pair sits at the row's right edge")
fb[3]:SetChecked(true)
fb[3].scripts.OnClick(fb[3])
local blk = _G["OptionPins_maxFPS_block_Block"]
check(blk ~= nil and blk:IsShown(), "ticking the slider's first box adds a floating slider block")
local bsl = _G["OptionPins_maxFPS_block_Slider"]
eq(bsl.minV .. "-" .. bsl.maxV .. "/" .. bsl.step, "8-200/1", "block uses Blizzard's range and step")
eq(bsl:GetValue(), 60, "block starts at the game's value")
eq(blk.row.value:GetText(), "60 fps", "uses Blizzard's own value format")
bsl:SetValue(144)
eq(Stub.cvars.maxFPS, "144", "moving the block's slider sets the setting")
eq(OptionPinsDB.undo.maxFPS, 60, "undo point recorded")
fb[4]:SetChecked(true)
fb[4].scripts.OnClick(fb[4])
local prow = QT.panel.rows["maxFPS@slider"]
check(prow and prow.frame:IsShown(), "ticking the second box adds it to the shared panel")
eq(prow.slider:GetValue(), 144, "panel row shows the same value")
eq(prow.undo:IsEnabled(), true, "and shares the block's undo point")
prow.undo.scripts.OnClick(prow.undo, "LeftButton")
eq(Stub.cvars.maxFPS, "60", "undo from the panel row")
eq(bsl:GetValue(), 60, "block moves back too")
eq(blk.row.undo:IsEnabled(), false, "block's undo button clears too")
-- The slider carries the row's checkbox (Blizzard greys its slider while the box is off).
local bcb = _G["OptionPins_maxFPS_block_Check"]
check(bcb ~= nil and bcb:IsShown(), "combined row's floating slider has the row's checkbox")
eq(bcb:GetChecked(), true, "checkbox starts at the game's value")
eq(prow.check ~= nil and prow.check:IsShown(), true, "panel row has the checkbox too")
check(blk:GetWidth() > QT.panel.rows["maxFPS@slider"].frame:GetWidth() - 1, "block is wide enough for the checkbox")
bcb:SetChecked(false)
bcb.scripts.OnClick(bcb, "LeftButton")
eq(Stub.cvars.maxFPSToggle, "0", "unticking the checkbox turns the setting off")
eq(bsl:IsEnabled(), false, "slider is greyed while off")
eq(blk.row.value:GetText(), "Off", "value reads Off")
eq(prow.check:GetChecked(), false, "panel row's checkbox follows")
eq(prow.slider:IsEnabled(), false, "panel row's slider greys too")
bsl:SetValue(100)
eq(Stub.cvars.maxFPS, "60", "a greyed slider doesn't change the setting")
eq(bsl:GetValue(), 60, "and snaps back")
eq(blk.row.undo:IsEnabled(), true, "unticking leaves an undo point")
QT:SliderCommand("maxFPS@block", "120")
eq(Stub.cvars.maxFPS, "60", "chat can't move it while off")
QT:SliderCommand("maxFPS@block", "on")
eq(Stub.cvars.maxFPSToggle, "1", "/pins <slider> on ticks it")
eq(bcb:GetChecked(), true, "checkbox follows chat")
eq(blk.row.undo:IsEnabled(), false, "ticking back clears the checkbox's undo point")
bsl:SetValue(90)
bcb:SetChecked(false)
bcb.scripts.OnClick(bcb, "LeftButton")
blk.row.undo.scripts.OnClick(blk.row.undo, "LeftButton")
eq(Stub.cvars.maxFPS .. "/" .. Stub.cvars.maxFPSToggle, "60/1", "undo puts back both the value and the tick")
eq(bsl:IsEnabled(), true, "slider usable again")
bcb:SetChecked(false)
bcb.scripts.OnClick(bcb, "RightButton")
eq(Stub.cvars.maxFPSToggle, "1", "right-click on the checkbox doesn't flip it")
eq(bcb:GetChecked(), true, "and leaves it ticked")
OptionPinsMenu:Hide()
Stub.cvars.maxFPSToggle = "0"
QT:SyncAll()
eq(bcb:GetChecked(), false, "checkbox follows a change made in Options")
Stub.cvars.maxFPSToggle = "1"
QT:SyncAll()
bsl.scripts.OnMouseUp(bsl, "RightButton")
eq(OptionPinsMenu:IsShown(), true, "right-click on a floating slider opens the menu")
OptionPinsMenu:Hide()
blk.scripts.OnMouseUp(blk, "RightButton")
eq(OptionPinsMenu:IsShown(), true, "right-click on a block's background opens the menu")
OptionPinsMenu:Hide()
fb[1]:SetChecked(true)
fb[1].scripts.OnClick(fb[1])
check(_G["OptionPins_maxFPSToggle_float_Float"]:IsShown(), "combined row's checkbox part works too")

-- Block drag, lock and reset.
blk.scripts.OnDragStart(blk)
eq(blk.moving, true, "block drags when unlocked")
blk:ClearAllPoints(); blk:SetPoint("CENTER", UIParent, "CENTER", 300, 10)
blk.scripts.OnDragStop(blk)
eq(OptionPinsDB.blocks["maxFPS@block"].pos[3], 300, "block position saved")
blk.moving = nil
Stub.Slash("lock")
blk.scripts.OnDragStart(blk)
eq(blk.moving, nil, "locked block does not drag")
fl.scripts.OnDragStart(fl)
eq(fl.moving, nil, "locked floating button does not drag")
Stub.Slash("unlock")
fl.scripts.OnDragStart(fl)
fl:ClearAllPoints(); fl:SetPoint("CENTER", UIParent, "CENTER", -50, 70)
fl.scripts.OnDragStop(fl)
eq(OptionPinsDB.floats["autoLootDefault@float"].pos[3], -50, "floating button position saved")
Stub.Slash("reset")
eq(OptionPinsDB.blocks["maxFPS@block"].pos, nil, "/pins reset clears block positions")
eq(OptionPinsDB.floats["autoLootDefault@float"].pos, nil, "and floating button positions")

-- Featured controls: Brightness and Music rows drive the existing ones.
local rb = Stub.ShowRow(iBright)
local bb = Boxes(rb)
eq(bb[1].kind .. "/" .. bb[2].kind, "block/slider", "slider rows: floating slider, shared panel")
eq(bb[2]:GetChecked(), true, "Brightness panel box ticked: the existing panel row")
bb[2]:SetChecked(false)
bb[2].scripts.OnClick(bb[2])
eq(QT.panel.rows.brightness.frame:IsShown(), false, "unticking hides the existing Brightness row")
eq(QT.all["Brightness@slider"], nil, "no duplicate panel row is made")
bb[2]:SetChecked(true)
bb[2].scripts.OnClick(bb[2])
eq(QT.panel.rows.brightness.frame:IsShown(), true, "re-ticking shows it again")
bb[1]:SetChecked(true)
bb[1].scripts.OnClick(bb[1])
local bblk = _G["OptionPins_Brightness_block_Slider"]
bblk:SetValue(70)
eq(OptionPinsDB.undo.Brightness, 50, "a Brightness block shares the panel row's undo point")
eq(QT.panel.rows.brightness.undo:IsEnabled(), true, "panel row's undo lights up from the block")
Stub.Slash("brightness undo")
eq(bblk:GetValue(), 50, "undo from chat moves the block back")
local rm = Stub.ShowRow(iMusic)
local mb = Boxes(rm)
eq(mb[2]:GetChecked(), true, "Music minimap box ticked: it is the existing note button")
mb[2]:SetChecked(false)
mb[2].scripts.OnClick(mb[2])
eq(mu:IsShown(), false, "unticking it hides the note button")
eq(QT.all["Sound_EnableMusic@bubble"], nil, "no duplicate music bubble")
mb[2]:SetChecked(true)
mb[2].scripts.OnClick(mb[2])
eq(mu:IsShown(), true, "re-ticking shows it")
local rg = Stub.ShowRow(iGamma)
local gb = Boxes(rg)
gb[1]:SetChecked(true)
gb[1].scripts.OnClick(gb[1])
local gblk = _G["OptionPins_Gamma_block_Slider"]
eq(gblk.step, 0.1, "gamma block steps 0.1")
gblk.scripts.OnMouseWheel(gblk, 1)
eq(Stub.cvars.Gamma, "1.1", "gamma block wheel")
Stub.Slash("gamma undo")

-- Rows reused for something else: boxes reassigned or hidden.
SettingsListElementMixin.Init(r1, iCamera)
local rb1 = Boxes(r1)
eq(#rb1, 4, "a reused row keeps its four boxes")
eq(rb1[1].info.var, "cameraSmoothStyle", "and points them at the new setting")
SettingsListElementMixin.Init(r1, iButtonRow)
eq(rb1[1]:IsShown() or rb1[2]:IsShown(), false, "boxes hide on a row that is not a setting")
local rbtn = Stub.ShowRow(iButtonRow)
eq(#Boxes(rbtn), 0, "no boxes are ever made for rows that are not settings")
local raddon = Stub.ShowRow(Stub.addonCategories[1].initializers[1])
eq(#Boxes(raddon), 0, "add-on settings (ours included) get no boxes")

-- Slash commands and the list cover the new kinds.
Stub.Slash("autolootdefault@float")
eq(Stub.cvars.autoLootDefault, "1", "/pins <key> works for generic toggles, any case")
Stub.Slash("maxfps@block 120")
eq(Stub.cvars.maxFPS, "120", "/pins <key> <value> works for floating sliders")
Stub.Slash("maxfps@block undo")
eq(Stub.cvars.maxFPS, "60", "and undo")
local n2 = #Stub.printed
Stub.Slash("list")
local listed = table.concat(Stub.printed, "\n", n2 + 1)
check(listed:find("floating button") and listed:find("floating slider"), "/pins list covers floating buttons and sliders")
Stub.Slash("disable autolootdefault@bubble")
eq(bub:IsShown(), false, "/pins disable works on generic keys")
Stub.Slash("enable autolootdefault@bubble")

-- Opening Options from the menu.
Stub.openedCategory = nil
Stub.Slash("options")
eq(Stub.openedCategory, Stub.addonCategories[1]:GetID(), "/pins options opens Options at the Option Pins page")
check(Stub.LastPrint():find("two Option Pins boxes") ~= nil, "and explains the boxes")
QT:OpenMenu(UIParent)
OptionPinsMenu.options.scripts.OnClick(OptionPinsMenu.options)
eq(OptionPinsMenu:IsShown(), false, "menu's 'Add more' button closes the menu")
OptionPinsMenu.proxy:SetChecked(true)
OptionPinsMenu.proxy.scripts.OnClick(OptionPinsMenu.proxy)
eq(OptionPinsDB.allowProxy, true, "menu has the 'allow Blizzard code' switch")
Stub.Slash("blizzard off")

-------------------------------------------------------------------------------
-- /reload: ticked controls come back
-------------------------------------------------------------------------------
-------------------------------------------------------------------------------
-- Section brackets: "Option Pins" underlined, a bar down the side, a branch per row
-------------------------------------------------------------------------------
local ovl = OptionPinsSectionFrames
check(ovl ~= nil, "section overlay created")
eq(ovl.parent, SettingsPanel, "on the Options window, so it only runs while Options is open")
eq(ovl.clips, true, "clipped to the list area")
check(ovl.scripts.OnUpdate ~= nil, "updates on its own OnUpdate")
local op = { ovl:GetPoint(1) }
check(op[2] == Stub.scrollBox and op[4] < -6 and op[5] == 8, "overlay widened left for the bar and up to meet the underline")

local hControls, hMouse, hKeys = Stub.Header("Controls"), Stub.Header("Mouse"), Stub.Header("Keys")
local iLootKey = Stub.Init({ name = "Loot Key", buttonText = "SHIFT" }, 0, "SettingsDropdownControlTemplate")
local iBind = Stub.Init({ name = "Interact With Target" }, 0, "KeyBindingFrameBindingTemplate")
local iHiddenRow = Stub.Init({ setting = sAutoLoot, name = "Hidden" })
iHiddenRow.hidden = true
local iCameraIndented = Stub.Init({ setting = sCamera, name = "Camera", options = cameraChoices }, 15)
Stub.currentLayout = { inits = { hControls, iHiddenRow, iAutoLoot, iLootKey, iTips, hMouse, iCamera, iCameraIndented, hKeys, iBind } }
function Stub.currentLayout:GetInitializers() return self.inits end

local fHC = Stub.ListRow(hControls, 410, 392)
local fA = Stub.ListRow(iAutoLoot, 390, 364)
local fLK = Stub.ListRow(iLootKey, 364, 338)
local fT = Stub.ListRow(iTips, 338, 312)
local fHM = Stub.ListRow(hMouse, 300, 282)
local fC = Stub.ListRow(iCamera, 280, 254)
local fCI = Stub.ListRow(iCameraIndented, 254, 228)
local fHK = Stub.ListRow(hKeys, 220, 202)
local fB = Stub.ListRow(iBind, 200, 174)
Stub.visibleFrames = { fHC, fA, fLK, fT, fHM, fC, fCI, fHK, fB }
Stub.Tick(0.06)

local BR, TK = QT.optionBrackets, QT.optionTicks
local function shownBrackets() local n = 0 for _, b in ipairs(BR) do if b.bar:IsShown() then n = n + 1 end end return n end
local function shownTicks()
	local out = {}
	for _, t in ipairs(TK) do if t:IsShown() then out[#out + 1] = t end end
	return out
end
eq(shownBrackets(), 2, "one bracket per section that has boxes (Controls, Mouse); none for Keys")
local c = BR[1]
eq(c.label:GetText(), "Option Pins", "label text")
eq(c.label.fontSize, nil, "in the game's own small label font, not shrunk")
check(c.label.color[1] == 1 and c.label.color[3] == 0, "yellow")
local lp = { c.label:GetPoint(1) }
check(lp[1] == "BOTTOMLEFT" and lp[2] == fA and lp[4] == -6, "label sits above the section's first row, over the bar")
local up = { c.underline:GetPoint(1) }
check(c.underline:IsShown() and up[2] == c.label and up[3] == "BOTTOMLEFT", "underlined")
eq(c.underline.w, #"Option Pins" * 6 + 2, "underline as wide as the words")
eq(c.underline.h, 2, "2 px thick")
local bp1, bp2 = { c.bar:GetPoint(1) }, { c.bar:GetPoint(2) }
check(bp1[2] == c.underline and bp1[1] == "TOPLEFT", "bar starts at the underline's left end")
check(bp2[1] == "BOTTOMLEFT" and bp2[2] == fT and bp2[4] == -6 and bp2[5] == 0, "and runs to the bottom of the section")
eq(c.bar.w, 2, "2 px wide")
check(c.bar.color[1] == 1 and c.bar.color[3] == 0, "yellow bar")
local tk = shownTicks()
eq(#tk, 4, "a branch for each row with boxes (Auto Loot, Show Tips, Camera x2), none for Loot Key")
local t1 = { tk[1]:GetPoint(1) }
check(t1[1] == "LEFT" and t1[2] == fA and t1[4] == -6 and t1[5] == 0, "branch leaves the bar at the row's middle")
eq(tk[1].w, 8, "and reaches the first box")
eq(tk[1].h, 2, "same thickness as the bar")
local branchRows = {}
for _, t in ipairs(tk) do branchRows[({ t:GetPoint(1) })[2]] = t end
check(branchRows[fLK] == nil and branchRows[fB] == nil, "rows without boxes get no branch")
eq(branchRows[fCI] and branchRows[fCI].w, 23, "indented rows get a longer branch")
check(BR[1].top == nil and BR[1].right == nil and BR[1].bottom == nil, "no top, right or bottom edges")
local mb2 = { BR[2].bar:GetPoint(2) }
eq(mb2[2], fCI, "Mouse bracket runs to its last row")

-- Scrolled so the section's first row is off the top: no label, bar starts at the list's top edge.
Stub.visibleFrames = { fLK, fT, fHM, fC, fCI }
fLK.topY, fLK.bottomY = 420, 394
Stub.Tick(0.06)
eq(BR[1].label:IsShown() or BR[1].underline:IsShown(), false, "label and underline hidden while the section's top is scrolled away")
local sp = { BR[1].bar:GetPoint(1) }
check(sp[2] == fLK and sp[5] == -10, "bar starts exactly at the list's top edge")
eq(#shownTicks(), 3, "branches only for visible rows with boxes")
fLK.topY, fLK.bottomY = 364, 338

-- Pages that are not a settings list (key bindings, add-on canvases): nothing drawn.
Stub.currentLayout = {}
Stub.Tick(0.06)
eq(shownBrackets(), 0, "no brackets on other kinds of page")
eq(#shownTicks(), 0, "no branches either")
for _, b in ipairs(BR) do check(not b.label:IsShown(), "no labels either") end
Stub.currentLayout = nil
Stub.visibleFrames = {}

-- Combined rows: a short bar left of the right-edge pair.
local rf2 = Stub.ShowRow(iFPS)
local pairFrame
for _, f in ipairs(Stub.frames) do
	if f.parent == rf2 and f.objectType == "Frame" and f.bar then pairFrame = f end
end
check(pairFrame and pairFrame:IsShown(), "right-edge pair has its own bar")
local pf1 = { pairFrame:GetPoint(1) }
check(pf1[1] == "TOPRIGHT" and pf1[2] == Boxes(rf2)[3] and pf1[3] == "TOPLEFT", "just left of the pair")
eq(pairFrame.w, 2, "same 2 px bar")
SettingsListElementMixin.Init(rf2, iAutoLoot)
eq(pairFrame:IsShown(), false, "hidden when the row is reused for a single setting")

-------------------------------------------------------------------------------
-- Stacked dot: minimap buttons fold into one "..." dot that fans them out
-------------------------------------------------------------------------------
local stackB = OptionPinsStackButton
eq(stackB and stackB:IsShown(), false, "no stack dot while stacking is off")
Stub.Slash("stack on")
check(Stub.LastPrint():find("stacked into one dot") ~= nil, "/pins stack on")
stackB = OptionPinsStackButton
local stacked = QT.stacked
check(stacked and #stacked >= 3, "every showing minimap button is in the stack (" .. (stacked and #stacked or 0) .. ")")
eq(stackB:IsShown(), true, "the stack dot shows")
eq(stackB.parent, Minimap, "on the minimap")
local anyShown = false
for _, def in ipairs(stacked) do if QT.buttons[def.key]:IsShown() then anyShown = true end end
eq(anyShown, false, "the stacked buttons are folded away")
eq(#stackB.dots, 3, "three dots in the stack dot")
check(stackB.dots[1].vcolor[1] == 1 and stackB.dots[1].vcolor[3] == 0, "yellow dots")
local d1, d3 = { stackB.dots[1]:GetPoint(1) }, { stackB.dots[3]:GetPoint(1) }
check(d1[4] == -5 and d3[4] == 5, "side by side, centred")
check(stackB.ring.texture:find("TrackingBorder") ~= nil, "same round button look")
onRing(stackB, 170, 130, "stack dot sits on the ring")
stackB.scripts.OnEnter(stackB)
check(GameTooltip.lines[1] == "Option Pins (" .. #stacked .. ")", "tooltip counts what's inside")
check(table.concat(GameTooltip.lines, " "):find("Music") ~= nil, "and lists them")
stackB.scripts.OnLeave(stackB)

-- Click: fan out in an arc just outside the ring, centred on the stack dot.
stackB.scripts.OnClick(stackB, "LeftButton")
eq(QT:StackState().open, true, "click opens the stack")
local n = #stacked
local fanR = 130 + 34
local step = 2 * math.deg(math.asin(34 / (2 * fanR)))
for i, def in ipairs(stacked) do
	local b = QT.buttons[def.key]
	eq(b:IsShown(), true, def.name .. " fanned out")
	onRing(b, 170 + (i - (n + 1) / 2) * step, fanR, def.name .. " in its fan slot")
end
eq(stackB:IsShown(), true, "the stack dot stays while open")
local musicB = QT.buttons.music
local musicBefore = Stub.cvars.Sound_EnableMusic
musicB.scripts.OnClick(musicB, "LeftButton")
check(Stub.cvars.Sound_EnableMusic ~= musicBefore, "a fanned dot works as usual")
eq(musicB:IsShown(), true, "and the fan stays open")
musicB.scripts.OnClick(musicB, "LeftButton")
musicB.scripts.OnDragStart(musicB)
check(musicB.scripts.OnUpdate == nil, "fanned dots can't be dragged out of the fan")
-- Neighbouring fanned dots are 34 px apart centre to centre (a couple of px between them),
-- and the nearest sit 34 px out from the stack dot's ring position.
local function centre(b) local p = { b:GetPoint(1) } return p[4], p[5] end
local ax, ay = centre(QT.buttons[stacked[1].key])
local bx, by = centre(QT.buttons[stacked[2].key])
near(math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2), 34, "neighbouring fanned dots 34 px apart")
local sx, sy = centre(stackB)
local nearest = 1e9
for _, def in ipairs(stacked) do
	local x, y = centre(QT.buttons[def.key])
	nearest = math.min(nearest, math.sqrt((x - sx) ^ 2 + (y - sy) ^ 2))
end
check(nearest >= 34 and nearest < 38, "nearest fanned dot sits just clear of the stack dot (" .. string.format("%.1f", nearest) .. " px)")
-- Tunable in game.
Stub.Slash("fan 30 28")
eq(OptionPinsDB.stack.gap .. "/" .. OptionPinsDB.stack.out, "30/28", "/pins fan sets spacing and distance")
ax, ay = centre(QT.buttons[stacked[1].key])
bx, by = centre(QT.buttons[stacked[2].key])
near(math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2), 30, "fan re-laid out at once")
check(Stub.LastPrint():find("30 px apart, 28 px out") ~= nil, "and says the new numbers")
Stub.Slash("fan 5")
check(Stub.LastPrint():find("usage") ~= nil, "out-of-range values are refused")
eq(OptionPinsDB.stack.gap, 30, "and change nothing")
Stub.Slash("fan reset")
eq(OptionPinsDB.stack.gap .. "/" .. OptionPinsDB.stack.out, "34/34", "/pins fan reset goes back to the defaults")
Stub.Slash("fan")
check(Stub.LastPrint():find("34 px apart, 34 px out") ~= nil, "bare /pins fan shows the current numbers")
-- The same two numbers as sliders on the Options > AddOns > Option Pins page.
local fsS, fdS = Stub.addonSettings.OptionPins_FanSpacing, Stub.addonSettings.OptionPins_FanDistance
check(fsS and fdS, "fan spacing and distance sliders on the add-on page")
eq(fsS.name .. " / " .. fdS.name, "Fan spacing / Fan distance", "named")
local fso = Stub.addonSliders.OptionPins_FanSpacing
eq(fso.minValue .. "-" .. fso.maxValue .. " in " .. fso.steps .. " steps", "20-80 in 60 steps", "20 to 80 px, 1 px steps")
eq(fso.formatters[2](30), "30 px", "shown in px")
eq(fsS:GetValue() .. "/" .. fdS:GetValue(), "34/34", "sliders show the current values")
fsS:SetValue(31)
fdS:SetValue(30)
eq(OptionPinsDB.stack.gap .. "/" .. OptionPinsDB.stack.out, "31/30", "moving the sliders saves the numbers")
ax, ay = centre(QT.buttons[stacked[1].key])
bx, by = centre(QT.buttons[stacked[2].key])
near(math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2), 31, "and re-lays the fan at once")
Stub.Slash("fan")
check(Stub.LastPrint():find("31 px apart, 30 px out") ~= nil, "/pins fan sees the slider values")
Stub.Slash("fan reset")
eq(fsS:GetValue(), 34, "and /pins fan reset shows up on the sliders")
stackB.scripts.OnClick(stackB, "LeftButton")
eq(QT:StackState().open, false, "click again folds them back")
eq(musicB:IsShown(), false, "folded away")
onRing(musicB, OptionPinsDB.buttons.music.angle, 130, "back at its own ring spot (used when unstacked)")

-- Drag the stack dot around the ring.
Stub.cursor.x, Stub.cursor.y = 1000, 800
stackB.scripts.OnDragStart(stackB)
stackB.scripts.OnUpdate(stackB, 0.016)
stackB.scripts.OnDragStop(stackB)
near(OptionPinsDB.stack.angle, 90, "dragging moves the stack dot (90 = top)")
onRing(stackB, 90, 130, "stack dot at the top")
Stub.Slash("reset")
eq(OptionPinsDB.stack.angle, 170, "/pins reset puts the stack dot back")
stackB.scripts.OnClick(stackB, "RightButton")
eq(OptionPinsMenu:IsShown(), true, "right-click on the stack dot opens the menu")
eq(OptionPinsMenu.stack:GetChecked(), true, "menu shows stacking on")
OptionPinsMenu:Hide()

-- Fewer than two buttons: nothing to stack.
local keep1 = stacked[1].key
local turnedOff = {}
for _, def in ipairs(stacked) do
	if def.key ~= keep1 then QT:SetEnabled(def.key, false); turnedOff[#turnedOff + 1] = def.key end
end
eq(stackB:IsShown(), false, "a single button doesn't get stacked")
eq(QT.buttons[keep1]:IsShown(), true, "it shows on its own")
for _, key in ipairs(turnedOff) do QT:SetEnabled(key, true) end
eq(stackB:IsShown(), true, "stacked again once there are two or more")
eq(QT.buttons[keep1]:IsShown(), false, "folded away again")

-- Other ways to switch it.
Stub.Slash("stack")
eq(OptionPinsDB.stack.enabled, false, "bare /pins stack toggles it off")
eq(stackB:IsShown(), false, "stack dot gone")
eq(QT.buttons[keep1]:IsShown(), true, "buttons back on the ring")
Stub.addonSettings.OptionPins_Stack:SetValue(true)
eq(stackB:IsShown(), true, "the Options > AddOns switch turns it on")
QT:OpenMenu(UIParent)
OptionPinsMenu.stack:SetChecked(false)
OptionPinsMenu.stack.scripts.OnClick(OptionPinsMenu.stack)
OptionPinsMenu:Hide()
eq(OptionPinsDB.stack.enabled, false, "and the menu checkbox turns it off")

-- Lots of buttons: the fan continues on a second arc further out.
for i = 1, 40 do
	local key = "fan" .. i
	QT:Register({ key = key, name = "Fan " .. i, Get = function() return true end, Set = function() end })
end
QT:SetStacked(true)
QT:SetStackOpen(true)
local inner = 0
for i = 1, 40 do
	local p = { QT.buttons["fan" .. i]:GetPoint(1) }
	local r = math.sqrt(p[4] * p[4] + p[5] * p[5])
	if r > fanR + 1 then inner = inner + 1 end
end
check(inner > 0, "dots that don't fit on the first arc go on a second one")
for i = 1, 40 do QT:SetEnabled("fan" .. i, false) end
QT:SetStacked(false)

-- The Graphics Quality block ------------------------------------------------------
-- One list element with a control frame per setting on a Base and a Raid tab.
-- (In a function of its own: the main chunk is at Lua's limit of 200 locals.)
local function QualityTests()
eq(infos.PROXY_SHADOW_QUALITY and infos.PROXY_SHADOW_QUALITY.kind, "cycle", "quality block: dropdown rows are read from the block's data")
eq(infos.PROXY_SHADOW_QUALITY.backing, "quality", "and are applied as plain CVars, not through Blizzard's setter")
eq(infos.PROXY_VIEW_DISTANCE.kind, "slider", "quality block: slider rows too")
eq(infos.PROXY_RAID_SHADOW_QUALITY.name, "Raid Shadow Quality", "raid-tab settings say Raid in their name")
eq(QT:OptionAvailable(infos.PROXY_SHADOW_QUALITY), true, "quality rows need no 'Blizzard code' switch")

local function QControls(keys)
	local group = CreateFrame("Frame", nil, UIParent)
	for _, key in ipairs(keys) do
		local c = CreateFrame("Frame", nil, group)
		c.Text = c:CreateFontString()
		group[key] = c
	end
	return group
end
local qFrame = CreateFrame("Frame", nil, UIParent)
qFrame.BaseQualityControls = QControls({ "GraphicsQuality", "ShadowQuality", "ParticleDensity", "ProjectedTextures", "ViewDistance", "SSAO" })
qFrame.RaidQualityControls = QControls({ "GraphicsQuality", "ShadowQuality" })
qFrame.GetElementData = function() return Stub.iQuality end
Stub.visibleFrames = { qFrame }
QT:UpdateQualityBoxes()
local qShadow = qFrame.BaseQualityControls.ShadowQuality
local qb = Boxes(qShadow)
eq(#qb, 2, "quality row: one pair of boxes")
eq(qb[1].kind .. "/" .. qb[2].kind, "float/bubble", "dropdown row: floating button, minimap button")
local qp1, qp2 = { qb[1]:GetPoint(1) }, { qb[2]:GetPoint(1) }
check(qp1[1] == "RIGHT" and qp1[2] == qShadow.Text and qp1[3] == "LEFT" and qp1[4] == -21 and qp2[4] == -4, "boxes sit just left of the row's label")
eq(qb[1]:IsShown() and qb[1]:IsEnabled(), true, "and can be ticked")
local qv = Boxes(qFrame.BaseQualityControls.ViewDistance)
eq(qv[1].kind .. "/" .. qv[2].kind, "block/slider", "slider row: floating slider, panel row")
eq(#Boxes(qFrame.BaseQualityControls.SSAO), 0, "a row this client has no setting for gets no boxes")
eq(Boxes(qFrame.RaidQualityControls.ShadowQuality)[1].info, infos.PROXY_RAID_SHADOW_QUALITY, "raid tab rows drive the raid settings")
local nFramesQ = #Stub.frames
QT:UpdateQualityBoxes()
eq(#Stub.frames, nFramesQ, "looking again makes no new boxes")

-- Dropdown: a floating button that steps through the supported choices.
local nProxy = #Stub.proxyCalls
qb[1]:SetChecked(true); qb[1].scripts.OnClick(qb[1])
local sq = QT.all["PROXY_SHADOW_QUALITY@float"]
check(sq ~= nil and QT:IsEnabled("PROXY_SHADOW_QUALITY@float"), "ticking makes the Shadow Quality floating button")
eq(sq.Describe(sq.Get()), "Low", "it shows the current choice")
QT:Press("PROXY_SHADOW_QUALITY@float")
eq(Stub.cvars.graphicsShadowQuality, "1", "a click sets the CVar to the next choice")
eq(sq.Describe(sq.Get()), "Fair", "and shows it")
eq(#Stub.proxyCalls, nProxy, "without calling Blizzard's setter")
Stub.cvars.graphicsShadowQuality = "4"
eq(sq.Next(sq.Get()), 0, "the unsupported top choice is skipped: Ultra wraps to Low")
Stub.cvars.graphicsShadowQuality = "0"
-- Particle Density has a Disabled choice only where secondary lighting isn't supported.
local pd = infos.PROXY_PARTICLE_DENSITY
eq(#pd.options(), 6, "Particle Density: six choices without secondary lighting")
C_VideoOptions = { IsSecondaryLightingSupported = function() return true end }
eq(#pd.options(), 5, "five with it")
C_VideoOptions = nil

-- Slider: 0 to 9, shown as 1 to 10.
qv[1]:SetChecked(true); qv[1].scripts.OnClick(qv[1])
local vd = QT.all["PROXY_VIEW_DISTANCE@block"]
eq(vd.min .. "-" .. vd.max .. "/" .. vd.step, "0-9/1", "View Distance slider range")
eq(vd.Format(vd.Get()), "4", "value 3 shows as 4, like Blizzard's slider")
Stub.Slash("PROXY_VIEW_DISTANCE@block 7")
eq(Stub.cvars.graphicsViewDistance, "7", "moving it sets the CVar")
Stub.Slash("PROXY_VIEW_DISTANCE@block undo")
eq(Stub.cvars.graphicsViewDistance, "3", "undo puts it back")

-- The Base Game Quality slider is a preset: every row follows it.
local gqBoxes = Boxes(qFrame.BaseQualityControls.GraphicsQuality)
gqBoxes[1]:SetChecked(true); gqBoxes[1].scripts.OnClick(gqBoxes[1])
Stub.Slash("PROXY_GRAPHICS_QUALITY@block 6")
eq(Stub.cvars.graphicsQuality, "6", "preset slider sets graphicsQuality")
eq(Stub.cvars.graphicsShadowQuality .. "/" .. Stub.cvars.graphicsViewDistance, "4/4", "and moves the block's rows to that level's values")
eq(Stub.cvars.raidGraphicsShadowQuality, "1", "leaving the raid tab's rows alone")
Stub.Slash("PROXY_GRAPHICS_QUALITY@block 0")
eq(Stub.cvars.graphicsParticleDensity, "1", "a row's minimum quality value is respected")
Stub.cvars.graphicsShadowQuality, Stub.cvars.graphicsViewDistance = "0", "3"
Stub.visibleFrames = {}
end
QualityTests()

-- An old hand-made SD/HD button (2.0 and earlier) becomes the Character Models button.
OptionPinsDB.buttons["PROXY_CHARACTER_MODELS_TOGGLE@bubble"] = nil
OptionPinsDB.buttons.sdhd = { enabled = true, angle = 123 }
local savedDB = OptionPinsDB
local keep = { UIParent, Minimap }
Stub.frames = keep
SettingsListElementMixin.Init = Stub.origRowInit
Stub.addonCategories = {}
OptionPins = nil
-- Reload as if the settings file was saved by Quick Toggle, the add-on's old name.
QuickToggleDB = savedDB
OptionPinsDB = nil
Stub.LoadAddon(addonDir, "Option_Pins")
local QT2 = OptionPins
check(QT2 ~= QT, "addon reloaded")
eq(OptionPinsDB, savedDB, "settings saved under the old Quick Toggle name carry over")
eq(QuickToggleDB, nil, "and the old name is cleared so it isn't saved again")
check(QT2.all["autoLootDefault@float"] and _G["OptionPins_autoLootDefault_float_Float"]:IsShown(), "floating button is back after a reload")
check(QT2.all["autoLootDefault@bubble"] and _G["OptionPins_autoLootDefault_bubble_Button"]:IsShown(), "minimap button is back")
check(QT2.all["maxFPS@block"] and _G["OptionPins_maxFPS_block_Block"]:IsShown(), "floating slider is back")
check(QT2.panel.rows["maxFPS@slider"] and QT2.panel.rows["maxFPS@slider"].frame:IsShown(), "shared panel row is back")
eq(QT2.all["Sound_EnableMusic@float"], nil, "nothing that was never ticked is created")
eq(QT2.all["PROXY_SELF_CAST@float"] ~= nil, true, "proxy control restored (it was ticked)")
eq(_G["OptionPins_PROXY_SELF_CAST_float_Float"]:IsShown(), false, "but stays hidden while Blizzard code is not allowed")
local rr = Stub.ShowRow(iAutoLoot)
local rrb = Boxes(rr)
eq(rrb[1]:GetChecked() and rrb[2]:GetChecked(), true, "boxes in the Options window show the restored state")
eq(#QT2.floats, 7, "all seven ticked floating buttons restored")
check(QT2.all["PROXY_SHADOW_QUALITY@float"] and _G["OptionPins_PROXY_SHADOW_QUALITY_float_Float"]:IsShown(), "Graphics Quality pin is back after a reload")
local cm2 = _G["OptionPins_PROXY_CHARACTER_MODELS_TOGGLE_bubble_Button"]
check(QT2.all["PROXY_CHARACTER_MODELS_TOGGLE@bubble"] and cm2:IsShown(), "old SD/HD button carried over as the Character Models button")
eq(OptionPinsDB.buttons["PROXY_CHARACTER_MODELS_TOGGLE@bubble"].angle, 123, "at the same spot on the ring")
eq(OptionPinsDB.buttons.sdhd, nil, "old entry removed")
eq(cm2.label:GetText(), "HD", "showing HD")
local nFloats, nBlocks, nBubbles = #QT2.floats, #QT2.blocks, #QT2.toggles
Stub.Fire("SETTINGS_LOADED")
eq(#QT2.floats .. "/" .. #QT2.blocks .. "/" .. #QT2.toggles, nFloats .. "/" .. nBlocks .. "/" .. nBubbles, "a second settings-loaded event creates no duplicates")

-- Separate layout for each character ------------------------------------------------
;(function() -- (own function: the main chunk is at Lua's limit of 200 locals)
	local function Reload() -- a fresh client session with the saved tables as they are
		Stub.frames = { UIParent, Minimap }
		SettingsListElementMixin.Init = Stub.origRowInit
		Stub.addonCategories = {}
		OptionPins = nil
		Stub.LoadAddon(addonDir, "Option_Pins")
		return OptionPins
	end
	local shared = OptionPinsDB
	local Q = QT2
	local page = Stub.addonSettings
	local FLOAT = "OptionPins_autoLootDefault_float_Float"
	local BLOCK = "OptionPins_maxFPS_block_Block"
	eq(OptionPinsCharDB, nil, "off by default: nothing saved per character")
	eq(page.OptionPins_PerCharacter:GetValue(), false, "the Options page has the box, unticked")
	shared.undo.Brightness = 42
	Q:Settings("maxFPS@block").pos = { "CENTER", "CENTER", 11, 12 }
	shared.sliderPos = { "TOPLEFT", "BOTTOMLEFT", 1, 2 }
	Q:SetPerCharacter(false)

	-- Ticking: this character starts from a copy of the shared layout.
	page.OptionPins_PerCharacter:SetValue(true)
	local hero = OptionPinsCharDB
	check(type(hero) == "table" and hero ~= shared and Q:DB() == hero, "ticked: the character's own table is in use")
	eq(shared.perCharacter, true, "the switch is saved for the account")
	eq(tostring(hero.perCharacter) .. "/" .. tostring(hero.undo), "nil/nil", "switch and undo points stay out of the character's file")
	eq(_G[FLOAT]:IsShown(), true, "same pins showing after ticking")
	check(hero.blocks["maxFPS@block"].pos ~= shared.blocks["maxFPS@block"].pos and hero.blocks["maxFPS@block"].pos[3] == 11, "positions are copied, not shared")

	-- Changes on this character leave the shared layout alone.
	Q:SetEnabled("autoLootDefault@float", false)
	Q:Settings("maxFPS@block").pos = { "CENTER", "CENTER", 99, 98 }
	hero.sliderPos = { "TOPLEFT", "BOTTOMLEFT", 71, 72 }
	Q:Settings("music").angle = 45
	page.OptionPins_Locked:SetValue(true)
	page.OptionPins_FanSpacing:SetValue(50)
	eq(tostring(hero.locked) .. "/" .. tostring(shared.locked), "true/false", "the page's switches write to the character's layout")
	check(hero.stack.gap == 50 and shared.stack.gap ~= 50, "and so do its fan sliders")
	eq(shared.floats["autoLootDefault@float"].enabled, true, "removing a pin leaves the shared layout's pin")
	eq(Q:GetUndo(Q.all.brightness), 42, "undo points are still there")

	-- Unticking puts the shared layout back on screen at once, and keeps the character's.
	page.OptionPins_PerCharacter:SetValue(false)
	eq(Q:DB(), shared, "unticked: back on the shared layout")
	eq(OptionPinsCharDB, hero, "the character's own is kept")
	eq(_G[FLOAT]:IsShown(), true, "the shared pin is back")
	eq(_G[BLOCK].points[1][4], 11, "blocks move to the shared position")
	eq(Q.panel.points[1][4], 1, "and so does the slider panel")
	eq(page.OptionPins_Locked:GetValue(), false, "the page shows the shared switches")

	Stub.Slash("percharacter on")
	eq(Q:DB(), hero, "/pins percharacter on: the kept layout is used, not a new copy")
	eq(_G[FLOAT]:IsShown(), false, "its removed pin is hidden")
	eq(_G[BLOCK].points[1][4], 99, "its block position is used")
	eq(Q.panel.points[1][4], 71, "its panel position is used")
	onRing(Q.buttons.music, 45, 130, "its minimap angle is used")

	-- Reload on this character, then log in on another one that has no layout yet.
	Q = Reload()
	eq(Q:DB(), hero, "the character's layout is loaded after a reload")
	eq(Q.all["autoLootDefault@float"], nil, "its removed pin is not made")
	-- The shared layout has a pin that was never made this session: unticking makes it.
	Q:SetPerCharacter(false)
	check(Q.all["autoLootDefault@float"] and _G[FLOAT]:IsShown(), "unticking makes pins only the shared layout has")
	local boxes = Boxes(Stub.ShowRow(iAutoLoot))
	eq(boxes[1]:GetChecked(), true, "its box in Options is ticked")
	Q:SetPerCharacter(true)
	eq(boxes[1]:GetChecked(), false, "and unticks at once with the character's layout")
	OptionPinsCharDB = nil
	Q = Reload()
	check(OptionPinsCharDB ~= hero and _G[FLOAT]:IsShown(), "another character starts from the shared layout")
	eq(OptionPinsCharDB.blocks["maxFPS@block"].pos[3], 11, "with its positions")
	eq(hero.blocks["maxFPS@block"].pos[3], 99, "and doesn't touch the first character's")
	Stub.Slash("percharacter off")
	eq(OptionPinsDB.perCharacter, false, "/pins percharacter off")
end)()

io.write(string.format("%d passed, %d failed\n", passes, failures))
return failures > 0
