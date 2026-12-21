--[[
	Every setting in the game's Options window, as an option pin.

	Two small tick boxes are added at the left of each setting row in Blizzard's Options
	window (Esc > Options):

	  on/off and dropdown settings:  [floating button] [minimap button]
	  sliders:                       [floating slider] [row in the shared slider panel]

	The second box has a blue tint so the two are easy to tell apart. Rows that combine a
	checkbox with a slider or dropdown get a second pair at the row's right edge for the
	slider or dropdown part; on a checkbox-plus-slider row (Max Foreground FPS) the slider
	that pair makes carries the row's checkbox too. Hover a box to see what it does.

	Each section's boxes hang off a yellow bracket: "Option Pins" underlined at the top, a
	vertical bar down the left side to the bottom of the section, and a short branch from
	the bar to each row's boxes, so it reads as an add-on addition (see "Section brackets").

	How it stays safe (checked against Blizzard's UI source for 1.60.1.70862):

	* The boxes are added with hooksecurefunc on SettingsListElementMixin.Init, the base
	  row setup every Options row runs, and are our own child frames. Nothing of
	  Blizzard's is written to, so Blizzard's Options code stays untainted.
	* Settings backed by a console variable (most of them) are changed with SetCVar, the
	  same call Blizzard's CVarSettingMixin makes, so the effect is identical.
	* "Proxy" settings run Blizzard functions to apply (graphics presets, action bars,
	  nameplates, voice chat...). Calling those from an addon can lead to "Interface action
	  blocked" errors, so they are off until the user ticks "Allow settings that run
	  Blizzard code" (menu, /pins blizzard on, or Options > AddOns > Option Pins), and are
	  never changed in combat.
	* A few proxy settings have a plain, documented API behind them. Those are applied with
	  that API directly instead of through Blizzard's code (DIRECT below), so they need no
	  opt-in: Character Models (SD / HD) calls C_GameRules.SetSDHDToggleValue, the same call
	  Blizzard's own setter and Barbershop checkbox make.
	* Settings that only apply after a restart (ClientRestart, GxRestart, UIReload,
	  UpdateWindow commit flags) are shown with greyed boxes: a pin can't apply them.
]]

local QT = OptionPins

local infos = {}      -- variable -> info, every classified setting seen
local infoList = {}   -- in Options order
QT.optionInfos = infos

-- Hand-made controls that already cover a setting: tick boxes for these drive them.
local FEATURED = {
	bubble = { Sound_EnableMusic = "music" },
	slider = { Brightness = "brightness", Contrast = "contrast", Gamma = "gamma" },
}

local KIND_PAIRS = {
	toggle = { "float", "bubble" },
	cycle = { "float", "bubble" },
	slider = { "block", "slider" },
}

local RESTART_FLAGS = { "ClientRestart", "GxRestart", "UIReload", "UpdateWindow" }

-- Proxy settings applied through their documented API instead of Blizzard's setter.
local function HasSDHD()
	local gr = C_GameRules
	return gr ~= nil and type(gr.IsSDHDToggleEnabled) == "function"
		and type(gr.AccountHasSDEnabled) == "function" and type(gr.SetSDHDToggleValue) == "function"
end
local DIRECT = {
	-- Options > Graphics (Preset.lua): value true = Standard Definition, false = High Definition.
	PROXY_CHARACTER_MODELS_TOGGLE = {
		Available = function()
			if not HasSDHD() then return false, "this client has no SD/HD model switch" end
			if not C_GameRules.IsSDHDToggleEnabled() then return false, "the SD/HD switch is turned off on this realm or account" end
			return true
		end,
		Get = function()
			if not HasSDHD() then return nil end
			return C_GameRules.AccountHasSDEnabled() == true
		end,
		Set = function(sd)
			local loc = (Enum and Enum.SdToggleUsageLocationUI and Enum.SdToggleUsageLocationUI.OptionsMenu) or 3
			C_GameRules.SetSDHDToggleValue(sd and true or false, loc)
		end,
	},
}

-- Options > Graphics > Graphics Quality (Blizzard_SettingsDefinitions_Shared/Graphics.lua).
-- That block is one list element with its own Base and Raid tabs, not a row per setting,
-- so its settings are found through the element's data instead of the row hook. Each is a
-- proxy whose setter is a plain SetCVar on "graphics<suffix>" (raid tab: "raidGraphics<suffix>"),
-- so Option Pins makes that SetCVar itself and needs no "Blizzard code" switch.
-- `key` is the control frame's name inside the block. Dropdown choices are Blizzard's lists
-- (value 0, 1, 2... in order): the global string for the label, and an English fallback.
local LOW, FAIR, MEDIUM = { "VIDEO_OPTIONS_LOW", "Low" }, { "VIDEO_OPTIONS_FAIR", "Fair" }, { "VIDEO_OPTIONS_MEDIUM", "Medium" }
local HIGH, ULTRA = { "VIDEO_OPTIONS_HIGH", "High" }, { "VIDEO_OPTIONS_ULTRA", "Ultra" }
local DISABLED, ENABLED = { "VIDEO_OPTIONS_DISABLED", "Disabled" }, { "VIDEO_OPTIONS_ENABLED", "Enabled" }
local QUALITY = {
	{ key = "GraphicsQuality", suffix = "Quality", preset = true },
	{ key = "ShadowQuality", suffix = "ShadowQuality", choices = { LOW, FAIR, MEDIUM, HIGH, ULTRA, { "VIDEO_OPTIONS_ULTRA_HIGH", "Ultra High" } } },
	{ key = "LiquidDetail", suffix = "LiquidDetail", choices = { LOW, FAIR, MEDIUM, HIGH } },
	{ key = "PBRLiquidDetail", suffix = "PBRLiquidDetail", choices = { LOW, HIGH, ULTRA } },
	{ key = "ParticleDensity", suffix = "ParticleDensity", choices = function()
		local vo = C_VideoOptions
		if vo and type(vo.IsSecondaryLightingSupported) == "function" and vo.IsSecondaryLightingSupported() then
			return { LOW, FAIR, MEDIUM, HIGH, ULTRA }
		end
		return { DISABLED, LOW, FAIR, MEDIUM, HIGH, ULTRA }
	end },
	{ key = "SSAO", suffix = "SSAO", choices = { DISABLED, LOW, MEDIUM, HIGH, ULTRA } },
	{ key = "DepthEffects", suffix = "DepthEffects", choices = { DISABLED, LOW, MEDIUM, HIGH } },
	{ key = "ComputeEffects", suffix = "ComputeEffects", choices = { LOW, FAIR, MEDIUM, HIGH, ULTRA } },
	{ key = "OutlineMode", suffix = "OutlineMode", choices = { DISABLED, MEDIUM, HIGH } },
	{ key = "TextureResolution", suffix = "TextureResolution", choices = { LOW, FAIR, HIGH } },
	{ key = "SpellDensity", suffix = "SpellDensity", choices = {
		{ "VIDEO_OPTIONS_SFX_DENSITY_MIN", "Essential" }, { "VIDEO_OPTIONS_SFX_DENSITY_REDUCED", "Reduced" },
		{ "VIDEO_OPTIONS_SFX_DENSITY_FULL", "Everything" } } },
	{ key = "ProjectedTextures", suffix = "ProjectedTextures", choices = { DISABLED, ENABLED } },
	{ key = "LightMode", suffix = "LightMode", choices = { FAIR, MEDIUM, HIGH, ULTRA } },
	{ key = "ViewDistance", suffix = "ViewDistance" },
	{ key = "EnvironmentDetail", suffix = "EnvironmentDetail" },
	{ key = "GroundClutter", suffix = "GroundClutter" },
}

-- Blizzard greys out choices this machine can't use (IsGraphicsSettingValueSupported
-- returns an error number for them, 0 when fine); a pin skips them.
local function QualitySupported(cvar, value, raid)
	if type(IsGraphicsSettingValueSupported) ~= "function" then return true end
	local ok, err = pcall(IsGraphicsSettingValueSupported, cvar, value, raid)
	return not ok or err == nil or err == 0
end

local function Same(a, b)
	if type(a) == "number" and type(b) == "number" then return math.abs(a - b) < 0.001 end
	return a == b
end

-------------------------------------------------------------------------------
-- Reading Blizzard's setting objects (read-only)
-------------------------------------------------------------------------------

-- "cvar": CVarSettingMixin (has NegateBoolean); "proxy": ProxySettingMixin (getValue /
-- setValue closures). Anything else (add-on settings, modifier keys) is not offered.
local function Backing(setting)
	if type(setting) ~= "table" then return nil end
	local okV, var = pcall(setting.GetVariable, setting)
	if okV and DIRECT[var] then return "direct" end
	if type(setting.NegateBoolean) == "function" then return "cvar" end
	if setting.getValue ~= nil and setting.setValue ~= nil then return "proxy" end
	return nil
end

local function NeedsRestart(setting)
	local flags = Settings and Settings.CommitFlag
	if not flags or type(setting.HasCommitFlag) ~= "function" then return false end
	for _, name in ipairs(RESTART_FLAGS) do
		if flags[name] then
			local ok, has = pcall(setting.HasCommitFlag, setting, flags[name])
			if ok and has then return true end
		end
	end
	return false
end

local function Text(v)
	if type(v) == "function" then
		local ok, s = pcall(v)
		v = ok and s or nil
	end
	if type(v) ~= "string" or v == "" then return nil end
	return v
end

-- The one or two settings a row controls.
local function Parts(data)
	if type(data) ~= "table" then return {} end
	if data.cbSetting then
		local parts = { { setting = data.cbSetting, name = Text(data.cbLabel) or Text(data.name) } }
		if data.sliderSetting then
			parts[2] = { setting = data.sliderSetting, options = data.sliderOptions, name = Text(data.sliderLabel) or Text(data.name) }
		elseif data.dropdownSetting then
			parts[2] = { setting = data.dropdownSetting, options = data.dropdownOptions, name = Text(data.dropDownLabel) or Text(data.name) }
		end
		return parts
	elseif data.setting then
		return { { setting = data.setting, options = data.options, name = Text(data.name) } }
	end
	return {}
end

local function Classify(part, category)
	local setting = part.setting
	local backing = Backing(setting)
	if not backing then return nil end
	local okV, var = pcall(setting.GetVariable, setting)
	local okT, vt = pcall(setting.GetVariableType, setting)
	if not okV or type(var) ~= "string" or not okT then return nil end
	if infos[var] then return infos[var] end

	local opts = part.options
	local kind
	if vt == "number" and type(opts) == "table" and opts.minValue and opts.maxValue then
		kind = "slider"
	elseif type(opts) == "function" then
		kind = "cycle"
	elseif vt == "boolean" then
		kind = "toggle"
	end
	if not kind then return nil end

	local name = part.name
	if not name then
		local ok, n = pcall(setting.GetName, setting)
		name = ok and Text(n) or var
	end

	local info = {
		var = var, name = name, kind = kind, setting = setting, backing = backing,
		restart = NeedsRestart(setting), options = opts, category = category,
	}
	if kind == "slider" then
		info.min, info.max = opts.minValue, opts.maxValue
		local steps = tonumber(opts.steps)
		info.step = (steps and steps > 0) and (info.max - info.min) / steps or 1
		info.step = tonumber(string.format("%.4f", info.step))
		local right = MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label
			and MinimalSliderWithSteppersMixin.Label.Right
		info.formatter = right and opts.formatters and opts.formatters[right]
	end
	infos[var] = info
	infoList[#infoList + 1] = info
	return info
end

-- A checkbox-plus-slider row (Max Foreground FPS...): the slider's controls carry the
-- checkbox too, as Blizzard's row does. Blizzard greys the slider while the box is off
-- (SettingsCheckboxSliderControlMixin:EvaluateState), and so do ours.
local function Link(first, second)
	if first and second and first.kind == "toggle" and second.kind == "slider" then
		second.toggle = first
	end
end

local function PlusOne(v) return tostring((tonumber(v) or 0) + 1) end

-- Classifies the settings of a Graphics Quality block (data.settings and data.raidSettings,
-- both keyed by CVar name). Raid-tab settings get "Raid" in front of their name.
local function ClassifyQuality(data, category)
	if type(data) ~= "table" or type(data.settings) ~= "table" or type(data.raidSettings) ~= "table" then return false end
	for _, raid in ipairs({ false, true }) do
		local settings = raid and data.raidSettings or data.settings
		for _, q in ipairs(QUALITY) do
			local cvar = (raid and "raidGraphics" or "graphics") .. q.suffix
			local setting = settings[cvar]
			local okV, var
			if type(setting) == "table" then okV, var = pcall(setting.GetVariable, setting) end
			if okV and type(var) == "string" and not infos[var] then
				local okN, n = pcall(setting.GetName, setting)
				local name = (okN and Text(n)) or q.key
				local info = {
					var = var, name = raid and ("Raid " .. name) or name, setting = setting, backing = "quality",
					cvar = cvar, raid = raid, restart = false, category = category,
				}
				if q.choices then
					info.kind = "cycle"
					info.options = function()
						local list = type(q.choices) == "function" and q.choices() or q.choices
						local out = {}
						for i, c in ipairs(list) do
							if QualitySupported(cvar, i - 1, raid) then
								out[#out + 1] = { value = i - 1, label = Text(_G[c[1]]) or c[2] }
							end
						end
						return out
					end
				else
					-- 0 to 9, shown as 1 to 10 like Blizzard's sliders.
					info.kind, info.min, info.max, info.step, info.formatter = "slider", 0, 9, 1, PlusOne
					if q.preset then info.preset = settings end
				end
				infos[var] = info
				infoList[#infoList + 1] = info
			end
		end
	end
	return true
end

local function CurrentValue(info)
	if info.backing == "quality" then
		return tonumber(GetCVar(info.cvar))
	end
	if info.backing == "direct" then
		local ok, v = pcall(DIRECT[info.var].Get)
		if ok then return v end
		return nil
	end
	local ok, v = pcall(info.setting.GetValue, info.setting)
	if ok then return v end
end

-- Dropdown choices as { value, label } pairs.
local function Choices(info)
	local ok, list = pcall(info.options)
	local out = {}
	if ok and type(list) == "table" then
		for _, item in ipairs(list) do
			if type(item) == "table" and item.value ~= nil then
				out[#out + 1] = { value = item.value, label = Text(item.label) or tostring(item.value) }
			end
		end
	end
	return out
end

local function Step(info, value, dir)
	local list = Choices(info)
	local n = #list
	if n == 0 then return value end
	local idx
	for i, c in ipairs(list) do if Same(c.value, value) then idx = i end end
	if not idx then return list[1].value end
	return list[(idx - 1 + dir) % n + 1].value
end

local function Describe(info, value)
	if info.kind == "toggle" then return value and "on" or "off" end
	if info.kind == "cycle" then
		for _, c in ipairs(Choices(info)) do
			if Same(c.value, value) then return c.label end
		end
		return tostring(value)
	end
	if info.formatter then
		local ok, s = pcall(info.formatter, value)
		if ok and type(s) == "string" then return s end
	end
	if value == nil then return "?" end
	return QT.FormatNumber(tonumber(string.format("%.2f", value)))
end

-------------------------------------------------------------------------------
-- Changing a setting
-------------------------------------------------------------------------------

function QT:OptionAvailable(info)
	if info.restart then
		return false, "only takes effect after restarting the game, so it can't be pinned"
	end
	if info.backing == "direct" then
		return DIRECT[info.var].Available()
	end
	if info.backing == "quality" and GetCVar(info.cvar) == nil then
		return false, "this client doesn't have this graphics setting"
	end
	if info.backing == "proxy" and not self:DB().allowProxy then
		return false, "runs Blizzard code to apply; tick 'Allow settings that run Blizzard code' in the Option Pins menu to use it"
	end
	return true
end

local warned = {}

-- Returns true if the game now has `value`, false (after saying why) if not.
local function Apply(info, value)
	local ok
	if info.backing == "cvar" then
		local cv = value
		if type(info.setting.TransformValue) == "function" then
			local okT, t = pcall(info.setting.TransformValue, info.setting, value) -- NegateBoolean settings
			if okT then cv = t end
		end
		local s
		if type(cv) == "boolean" then s = cv and "1" or "0" else s = tostring(cv) end
		ok = pcall(SetCVar, info.var, s)
	elseif info.backing == "quality" then
		ok = pcall(SetCVar, info.cvar, tostring(value))
		-- The Base / Raid Game Quality slider is a preset: Blizzard then moves every row of the
		-- block to that level's value (OnGCChanged in Graphics.lua). Same here.
		if ok and info.preset and type(GetGraphicsCVarValueForQualityLevel) == "function" then
			for cvar, s in pairs(info.preset) do
				if cvar ~= info.cvar then
					local okN, n = pcall(GetGraphicsCVarValueForQualityLevel, cvar, value, info.raid)
					if okN and type(n) == "number" then
						local floor = type(s) == "table" and tonumber(s.minQualityValue) or -1
						pcall(SetCVar, cvar, tostring(math.max(n, floor)))
					end
				end
			end
		end
	elseif info.backing == "direct" then
		local okA = DIRECT[info.var].Available()
		if not okA then return false end
		ok = pcall(DIRECT[info.var].Set, value)
	else
		if InCombatLockdown and InCombatLockdown() then
			QT.Print(info.name .. ": can't be changed in combat (it runs Blizzard code).")
			return false
		end
		ok = pcall(info.setting.SetValue, info.setting, value, true)
	end
	if ok and Same(CurrentValue(info), value) then return true end
	if not warned[info.var] then
		warned[info.var] = true
		QT.Print(info.name .. ": the game did not accept the change. Use the Options window for this one.")
	end
	return false
end

-------------------------------------------------------------------------------
-- Turning a setting into a control
-------------------------------------------------------------------------------

local function Abbrev(name)
	name = name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	local words = {}
	for w in name:gmatch("[%w]+") do words[#words + 1] = w end
	if #words >= 2 then
		local s = ""
		for i = 1, math.min(3, #words) do s = s .. words[i]:sub(1, 1):upper() end
		return s
	end
	local w = words[1] or "?"
	return w:sub(1, 1):upper() .. w:sub(2, 2):lower()
end

-- What a dropdown's minimap button shows: the current choice, shortened to fit the disc.
--   "HD" / "SD" / "2x"            short labels stay as they are
--   "Medium (Med)"                a short code in brackets wins
--   "High Definition" -> "HD"     several words: their initials
--   "Never" -> "N"                one long word: its first letter
local function ChoiceAbbrev(label)
	label = tostring(label or "?"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	local code = label:match("%((%w%w?%w?)%)")
	if code then return code end
	label = label:match("^%s*(.-)%s*$")
	if #label <= 3 and not label:find("%s") then return label end
	local words = {}
	for w in label:gmatch("[%w]+") do words[#words + 1] = w end
	if #words >= 2 then
		local s = ""
		for i = 1, math.min(3, #words) do s = s .. words[i]:sub(1, 1):upper() end
		return s
	end
	return ((words[1] or "?"):sub(1, 1):upper())
end
QT.ChoiceAbbrev = ChoiceAbbrev

local nextBubbleAngle = 180

function QT:OptionKey(info, kind)
	local featured = FEATURED[kind] and FEATURED[kind][info.var]
	if featured and self.all[featured] then return featured end
	return info.var .. "@" .. kind
end

-- Registers the control for `info` of `kind` if it doesn't exist yet; returns its key.
function QT:EnsureOption(info, kind)
	local key = self:OptionKey(info, kind)
	if self.all[key] then return key end

	local common = {
		key = key, name = info.name, defaultEnabled = false, events = { "CVAR_UPDATE" },
		IsAvailable = function() return QT:OptionAvailable(info) end,
		Get = function() return CurrentValue(info) end,
	}

	if kind == "slider" or kind == "block" then
		common.min, common.max, common.step = info.min, info.max, info.step
		common.undoKey = info.var
		common.Format = function(v) return Describe(info, v) end
		common.Set = function(v) return Apply(info, v) end
		local t = info.toggle
		if t then
			common.toggle = {
				name = t.name, undoKey = t.var,
				Get = function() return CurrentValue(t) end,
				Set = function(v) return Apply(t, v) end,
				IsAvailable = function() return QT:OptionAvailable(t) end,
			}
		end
		if kind == "slider" then self:RegisterSlider(common) else self:RegisterBlock(common) end
	else
		common.isToggle = (info.kind == "toggle")
		common.Set = function(v) return Apply(info, v) end
		common.Describe = function(v) return Describe(info, v) end
		if info.kind == "cycle" then
			common.Next = function(v) return Step(info, v, 1) end
			common.Prev = function(v) return Step(info, v, -1) end
			common.Tooltip = function(tooltip, v)
				tooltip:AddLine("Now: " .. Describe(info, v), 1, 1, 1)
				tooltip:AddLine("Click for " .. Describe(info, Step(info, v, 1)) .. ", shift-click to go back.", 0.6, 1, 0.6)
			end
		end
		if kind == "bubble" then
			common.defaultAngle = nextBubbleAngle
			nextBubbleAngle = (nextBubbleAngle - 24) % 360
			local abbrev = Abbrev(info.name)
			common.Create = function(b, disc)
				b.label = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
				b.label:SetPoint("CENTER", disc, "CENTER", 0, 0)
				b.label:SetTextColor(QT.YELLOW[1], QT.YELLOW[2], QT.YELLOW[3])
				b.label:SetText(abbrev)
				b.cross = b:CreateTexture(nil, "OVERLAY")
				b.cross:SetTexture("Interface\\RaidFrame\\ReadyCheck-NotReady")
				b.cross:SetSize(17, 17)
				b.cross:SetPoint("CENTER", disc, "CENTER", 0, 0)
				b.cross:Hide()
			end
			-- On/off: the setting's initials, red X while off. Dropdown: the current choice.
			common.Update = function(b, v)
				if info.kind == "toggle" then
					if v == false then b.cross:Show() else b.cross:Hide() end
				else
					b.label:SetText(ChoiceAbbrev(Describe(info, v)))
					b.cross:Hide()
				end
			end
			self:Register(common)
		else
			self:RegisterFloat(common)
		end
	end
	return key
end

-------------------------------------------------------------------------------
-- Scanning the Options window's settings
-------------------------------------------------------------------------------

local scanned = false

function QT:ScanOptions()
	if not (SettingsPanel and SettingsPanel.GetAllCategories and SettingsPanel.GetLayout) then return false end
	local okC, cats = pcall(SettingsPanel.GetAllCategories, SettingsPanel)
	if not okC or type(cats) ~= "table" or #cats == 0 then return false end
	local seen = {}
	local function Visit(cat)
		if type(cat) ~= "table" or seen[cat] then return end
		seen[cat] = true
		local okN, catName = pcall(cat.GetName, cat)
		local okL, layout = pcall(SettingsPanel.GetLayout, SettingsPanel, cat)
		if okL and type(layout) == "table" and type(layout.GetInitializers) == "function" then
			local okI, inits = pcall(layout.GetInitializers, layout)
			if okI and type(inits) == "table" then
				for _, init in ipairs(inits) do
					local data = type(init) == "table" and init.data
					local parts = Parts(data)
					local c = {}
					for i, part in ipairs(parts) do c[i] = Classify(part, okN and catName or nil) end
					Link(c[1], c[2])
					ClassifyQuality(data, okN and catName or nil)
				end
			end
		end
		if type(cat.GetSubcategories) == "function" then
			local okS, subs = pcall(cat.GetSubcategories, cat)
			if okS and type(subs) == "table" then
				for _, sub in ipairs(subs) do Visit(sub) end
			end
		end
	end
	for _, cat in ipairs(cats) do Visit(cat) end
	scanned = true
	return true
end

-- Re-creates the controls that were ticked last session.
function QT:RestoreOptions()
	local db = self:DB()
	for _, info in ipairs(infoList) do
		for _, kind in ipairs(KIND_PAIRS[info.kind]) do
			local key = self:OptionKey(info, kind)
			local store = db[self.kinds[kind].store]
			if not self.all[key] and store[key] and store[key].enabled then
				self:EnsureOption(info, kind)
			end
		end
	end
	self:Refresh()
end

local function ScanAndRestore()
	if QT:ScanOptions() then QT:RestoreOptions() end
end

-------------------------------------------------------------------------------
-- Tick boxes in Blizzard's Options rows
-------------------------------------------------------------------------------

local rowBoxes = setmetatable({}, { __mode = "k" }) -- Blizzard row frame -> our boxes

local BOX_TEXT = {
	float = "Floating button",
	bubble = "Minimap button",
	block = "Floating slider",
	slider = "Row in the shared slider panel",
}

local function BoxKey(box)
	return box.info and QT:OptionKey(box.info, box.kind)
end

local function RefreshBox(box)
	if not box.info then box:Hide(); return end
	local key = BoxKey(box)
	box:SetChecked(QT.all[key] ~= nil and QT:IsEnabled(key))
	if QT:OptionAvailable(box.info) then box:Enable() else box:Disable() end
	box:Show()
end

local function BoxTooltip(box)
	if not GameTooltip or not box.info then return end
	local info = box.info
	GameTooltip:SetOwner(box, "ANCHOR_RIGHT")
	GameTooltip:ClearLines()
	GameTooltip:AddLine("Option Pins: " .. BOX_TEXT[box.kind])
	GameTooltip:AddLine(info.name, 1, 1, 1)
	local ok, reason = QT:OptionAvailable(info)
	if not ok then
		GameTooltip:AddLine("Not available: " .. reason .. ".", 1, 0.3, 0.3, true)
	elseif box:GetChecked() then
		GameTooltip:AddLine("Ticked: shown. Untick to remove it.", 0.6, 1, 0.6, true)
	else
		GameTooltip:AddLine("Tick to add it.", 0.6, 1, 0.6, true)
	end
	GameTooltip:Show()
end

local function OnBoxClick(box)
	local on = box:GetChecked() and true or false
	local key = QT:EnsureOption(box.info, box.kind)
	QT:SetEnabled(key, on)
	if on and QT:DB().announce then
		QT.Print(box.info.name .. ": added as a " .. BOX_TEXT[box.kind]:lower() .. ". Right-click it for the menu.")
	end
end

local LINE = { 1, 0.82, 0, 0.85 } -- WoW's label yellow, slightly see-through
local LINE_W = 2

local function Line(parent, layer)
	local t = parent:CreateTexture(nil, layer or "ARTWORK")
	t:SetColorTexture(LINE[1], LINE[2], LINE[3], LINE[4])
	return t
end

-- "Option Pins" in the game's small yellow label font.
local function SectionLabel(parent)
	local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	fs:SetTextColor(QT.YELLOW[1], QT.YELLOW[2], QT.YELLOW[3])
	fs:SetText("Option Pins")
	return fs
end

local function CreateBox(row, tinted)
	local b = CreateFrame("CheckButton", nil, row)
	b:SetSize(16, 16)
	b:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
	b:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
	b:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
	b:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
	b:SetDisabledCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check-Disabled")
	if tinted and b:GetNormalTexture() then b:GetNormalTexture():SetVertexColor(0.55, 0.75, 1) end
	b:SetMotionScriptsWhileDisabled(true)
	b:SetScript("OnClick", OnBoxClick)
	b:SetScript("OnEnter", BoxTooltip)
	b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	b:SetScript("OnShow", RefreshBox)
	b:Hide()
	return b
end

local function Decorate(row, initializer)
	local data = type(initializer) == "table" and initializer.data
	local boxes = rowBoxes[row]
	local parts = Parts(data)
	local first = parts[1] and Classify(parts[1])
	local second = parts[2] and Classify(parts[2])
	Link(first, second)
	if not first and not second and not boxes then return end -- leave rows we never touched alone
	if not boxes then
		boxes = { CreateBox(row), CreateBox(row, true), CreateBox(row), CreateBox(row, true) }
		-- A short bar left of the right-edge pair on combined rows, like the section bracket.
		boxes.frame = CreateFrame("Frame", nil, row)
		boxes.frame.bar = Line(boxes.frame)
		boxes.frame.bar:SetAllPoints()
		boxes.frame:Hide()
		rowBoxes[row] = boxes
	end
	local indent = 0
	if type(initializer) == "table" and type(initializer.GetIndent) == "function" then
		local ok, n = pcall(initializer.GetIndent, initializer)
		if ok and type(n) == "number" then indent = n end
	end
	-- Above the row's invisible hover frame (row.Tooltip), which covers the left gutter and,
	-- on checkbox rows, clicks Blizzard's checkbox: our boxes must get the click first.
	local level = (row.GetFrameLevel and row:GetFrameLevel() or 0) + 10
	local function Pair(i, info, x1, x2, point)
		for j, x in ipairs({ x1, x2 }) do
			local box = boxes[i + j - 1]
			box.info = info
			box.kind = info and KIND_PAIRS[info.kind][j]
			box:SetFrameLevel(level)
			box:ClearAllPoints()
			box:SetPoint(point, row, point, x, 0)
			RefreshBox(box)
		end
	end
	Pair(1, first, indent + 2, indent + 19, "LEFT")
	Pair(3, second, -38, -21, "RIGHT")
	local f = boxes.frame
	f:SetFrameLevel(level)
	f:ClearAllPoints()
	f:SetPoint("TOPRIGHT", boxes[3], "TOPLEFT", -3, 2)
	f:SetPoint("BOTTOMRIGHT", boxes[3], "BOTTOMLEFT", -3, -2)
	f:SetWidth(LINE_W)
	if second then f:Show() else f:Hide() end
end

-- The Graphics Quality block: one pair of boxes left of each row's label, on both tabs.
-- The block is a single list element, so there is no row hook to hang this on; it is found
-- among the list's visible frames while the Options window is open (see the overlay's
-- OnUpdate below). Nothing is stored on Blizzard's frames here either.
local function DecorateQuality(frame)
	local init = type(frame.GetElementData) == "function" and frame:GetElementData()
	local data = type(init) == "table" and init.data
	if not ClassifyQuality(data) then return end
	for _, raid in ipairs({ false, true }) do
		local group = raid and frame.RaidQualityControls or frame.BaseQualityControls
		local settings = raid and data.raidSettings or data.settings
		for _, q in ipairs(QUALITY) do
			local control = type(group) == "table" and group[q.key]
			local setting = settings[(raid and "raidGraphics" or "graphics") .. q.suffix]
			local okV, var
			if type(setting) == "table" then okV, var = pcall(setting.GetVariable, setting) end
			local info = okV and infos[var]
			if type(control) == "table" and control.Text and info and info.setting == setting then
				local boxes = rowBoxes[control]
				if not boxes then
					boxes = { CreateBox(control), CreateBox(control, true) }
					rowBoxes[control] = boxes
				end
				if boxes[1].info ~= info then
					local level = (control.GetFrameLevel and control:GetFrameLevel() or 0) + 10
					for j, box in ipairs(boxes) do
						box.info = info
						box.kind = KIND_PAIRS[info.kind][j]
						box:SetFrameLevel(level)
						box:ClearAllPoints()
						box:SetPoint("RIGHT", control.Text, "LEFT", j == 1 and -21 or -4, 0)
						RefreshBox(box)
					end
				end
			end
		end
	end
end

function QT:UpdateQualityBoxes()
	if not (SettingsPanel and type(SettingsPanel.GetSettingsList) == "function") then return end
	local okL, list = pcall(SettingsPanel.GetSettingsList, SettingsPanel)
	local sb = okL and type(list) == "table" and list.ScrollBox
	if not sb or type(sb.EnumerateFrames) ~= "function" then return end
	local okE, iter, state, start = pcall(sb.EnumerateFrames, sb)
	if not okE or type(iter) ~= "function" then return end
	for _, frame in iter, state, start do
		if type(frame) == "table" and type(frame.BaseQualityControls) == "table" then DecorateQuality(frame) end
	end
end

-------------------------------------------------------------------------------
-- Section brackets: "Option Pins" + a yellow bar down each section's boxes
-------------------------------------------------------------------------------

--[[
	    Option Pins            label, in the game's small yellow font
	    ‾‾‾‾‾‾‾‾‾‾‾‾            underline
	    |-[ ][ ] Sticky Targeting
	    |-[ ][ ] Auto Loot
	    |        Loot Key       rows without boxes: the bar passes by, no branch
	    |-[ ][ ] Enable Interact Key
	    |                       ...down to the bottom of the section

	Blizzard's settings list is a scroll box of separate row frames, so the bracket for a
	whole section is drawn on an overlay of our own: parented to SettingsPanel, clipped to
	the list's area (plus a margin on the left for the bar), and only running while the
	Options window is open. Every 0.05 s it reads (never changes) the current page's
	initializers and the list's visible frames, groups rows by section (a section header
	starts a new one), runs the bar from the section's first visible row to the bottom of
	its last, and draws a branch to every visible row that has boxes. Only sections with
	at least one setting that has boxes get a bracket. The label and underline sit above
	the bar while the section's first row is fully on screen; they live on a second,
	unclipped overlay so they can show above the list's top edge.
]]

local BAR_X = -6     -- the bar's left edge, relative to the row's left edge (boxes start at indent + 2)
local BOX_X = 2      -- where the first box starts, before indent
local overlay, labels
local brackets, ticks = {}, {}
QT.optionBrackets = brackets
QT.optionTicks = ticks

local function IsHeader(init)
	local ok, template = pcall(init.GetTemplate, init)
	return ok and type(template) == "string" and template:find("Section") ~= nil
end

local function IsShownInit(init)
	if type(init.ShouldShow) ~= "function" then return true end
	local ok, shown = pcall(init.ShouldShow, init)
	return not ok or shown ~= false
end

local function InitIndent(init)
	if type(init.GetIndent) ~= "function" then return 0 end
	local ok, n = pcall(init.GetIndent, init)
	return (ok and type(n) == "number") and n or 0
end

local function Bracket(i)
	local b = brackets[i]
	if not b then
		b = {
			bar = Line(overlay),
			label = SectionLabel(labels),
			underline = Line(labels),
		}
		b.bar:SetWidth(LINE_W)
		b.underline:SetHeight(LINE_W)
		brackets[i] = b
	end
	return b
end

local function Tick(i)
	local t = ticks[i]
	if not t then
		t = Line(overlay)
		t:SetHeight(LINE_W)
		ticks[i] = t
	end
	return t
end

local function HideFrom(list, from, fn)
	for i = from, #list do fn(list[i]) end
end

local function HideBracket(b)
	b.bar:Hide(); b.label:Hide(); b.underline:Hide()
end

local function HideAll()
	HideFrom(brackets, 1, HideBracket)
	HideFrom(ticks, 1, function(t) t:Hide() end)
end

function QT:UpdateSectionFrames()
	if not overlay then return end
	local okL, list = pcall(SettingsPanel.GetSettingsList, SettingsPanel)
	local sb = okL and type(list) == "table" and list.ScrollBox
	local okC, layout = pcall(SettingsPanel.GetCurrentLayout, SettingsPanel)
	if not sb or type(sb.EnumerateFrames) ~= "function" or not okC or type(layout) ~= "table"
		or type(layout.GetInitializers) ~= "function" then
		HideAll()
		return
	end
	local okI, inits = pcall(layout.GetInitializers, layout)
	if not okI or type(inits) ~= "table" then HideAll(); return end

	-- Which section each row belongs to, which rows have boxes, which sections have any.
	local section, first, boxedSection, boxedRow = {}, {}, {}, {}
	local sid = 0
	for _, init in ipairs(inits) do
		if type(init) == "table" and IsShownInit(init) then
			if IsHeader(init) then
				sid = sid + 1
			else
				section[init] = sid
				first[sid] = first[sid] or init
				local part = Parts(init.data)[1]
				if part and Classify(part) then
					boxedSection[sid] = true
					boxedRow[init] = true
				end
			end
		end
	end

	-- The first and last visible row of each boxed section, and its rows with boxes.
	local groups, order = {}, {}
	local okE, iter, state, start = pcall(sb.EnumerateFrames, sb)
	if not okE or type(iter) ~= "function" then HideAll(); return end
	for _, frame in iter, state, start do
		local init = type(frame.GetElementData) == "function" and frame:GetElementData()
		local s = init and section[init]
		if s and boxedSection[s] and frame:IsShown() then
			local top, bottom = frame:GetTop(), frame:GetBottom()
			if top and bottom then
				local g = groups[s]
				if not g then
					g = { s = s, rows = {} }
					groups[s] = g
					order[#order + 1] = g
				end
				if not g.topY or top > g.topY then g.topY, g.top, g.topInit = top, frame, init end
				if not g.bottomY or bottom < g.bottomY then g.bottomY, g.bottom = bottom, frame end
				if boxedRow[init] then g.rows[#g.rows + 1] = { frame = frame, init = init } end
			end
		end
	end

	local listTop = sb.GetTop and sb:GetTop()
	local nTicks = 0
	for i, g in ipairs(order) do
		local b = Bracket(i)
		-- Label + underline only above the section's real first row, while it is fully in view.
		local labelled = g.topInit == first[g.s] and (not listTop or g.topY <= listTop + 0.5)
		b.label:ClearAllPoints()
		b.label:SetPoint("BOTTOMLEFT", g.top, "TOPLEFT", BAR_X, 5)
		b.underline:ClearAllPoints()
		b.underline:SetPoint("TOPLEFT", b.label, "BOTTOMLEFT", 0, -1)
		b.underline:SetWidth((b.label.GetStringWidth and b.label:GetStringWidth() or 60) + 2)
		b.bar:ClearAllPoints()
		if labelled then
			b.label:Show()
			b.underline:Show()
			b.bar:SetPoint("TOPLEFT", b.underline, "TOPLEFT", 0, 0)
		else
			b.label:Hide()
			b.underline:Hide()
			-- Start exactly at the list's top edge when the section's top is scrolled away.
			local dy = listTop and math.min(0, listTop - g.topY) or 0
			b.bar:SetPoint("TOPLEFT", g.top, "TOPLEFT", BAR_X, dy)
		end
		b.bar:SetPoint("BOTTOMLEFT", g.bottom, "BOTTOMLEFT", BAR_X, 0)
		b.bar:Show()
		-- A branch from the bar to the first box of every row that has boxes.
		for _, r in ipairs(g.rows) do
			nTicks = nTicks + 1
			local t = Tick(nTicks)
			t:ClearAllPoints()
			t:SetPoint("LEFT", r.frame, "LEFT", BAR_X, 0)
			t:SetWidth(InitIndent(r.init) + BOX_X - BAR_X)
			t:Show()
		end
	end
	HideFrom(brackets, #order + 1, HideBracket)
	HideFrom(ticks, nTicks + 1, function(t) t:Hide() end)
end

do
	local okL, list = false, nil
	if SettingsPanel and type(SettingsPanel.GetSettingsList) == "function" then
		okL, list = pcall(SettingsPanel.GetSettingsList, SettingsPanel)
	end
	local sb = okL and type(list) == "table" and list.ScrollBox
	if sb and type(sb.EnumerateFrames) == "function" then
		overlay = CreateFrame("Frame", "OptionPinsSectionFrames", SettingsPanel)
		-- The list's area, widened a little to the left for the bar, and 8 px up so the bar
		-- meets the underline when the first row is at the very top.
		overlay:SetPoint("TOPLEFT", sb, "TOPLEFT", BAR_X - 6, 8)
		overlay:SetPoint("BOTTOMRIGHT", sb, "BOTTOMRIGHT", 0, 0)
		if overlay.SetClipsChildren then overlay:SetClipsChildren(true) end
		overlay:SetFrameLevel((sb.GetFrameLevel and sb:GetFrameLevel() or 1) + 20)
		labels = CreateFrame("Frame", "OptionPinsSectionLabels", SettingsPanel)
		labels:SetAllPoints(sb)
		labels:SetFrameLevel((sb.GetFrameLevel and sb:GetFrameLevel() or 1) + 21)
		-- Children of SettingsPanel only update while the Options window is open.
		local elapsed = 0
		overlay:SetScript("OnUpdate", function(_, dt)
			elapsed = elapsed + dt
			if elapsed < 0.05 then return end
			elapsed = 0
			local ok, err = pcall(QT.UpdateSectionFrames, QT)
			if not ok and QT.debug then QT.Print("section brackets: " .. tostring(err)) end
			ok, err = pcall(QT.UpdateQualityBoxes, QT)
			if not ok and QT.debug then QT.Print("graphics quality boxes: " .. tostring(err)) end
		end)
	end
end

if SettingsListElementMixin and type(SettingsListElementMixin.Init) == "function" and hooksecurefunc then
	hooksecurefunc(SettingsListElementMixin, "Init", function(row, initializer)
		local ok, err = pcall(Decorate, row, initializer)
		if not ok and QT.debug then QT.Print("row hook: " .. tostring(err)) end
	end)
end

function QT:RefreshOptionBoxes()
	for _, boxes in pairs(rowBoxes) do
		for _, box in ipairs(boxes) do
			if box.info then RefreshBox(box) end
		end
	end
end

function QT:OnEnabledChanged() self:RefreshOptionBoxes() end

-------------------------------------------------------------------------------
-- The opt-in switch, our page under Options > AddOns, and opening Options
-------------------------------------------------------------------------------

function QT:SetAllowProxy(on, quiet)
	self:DB().allowProxy = on and true or false
	if not quiet then
		self.Print(on and "settings that run Blizzard code are now allowed. They can't be changed in combat."
			or "settings that run Blizzard code are off again.")
	end
	self:Refresh()
	self:RefreshOptionBoxes()
end

local function RegisterAddOnPage()
	if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnSetting
		and Settings.CreateCheckbox and Settings.RegisterAddOnCategory) then
		return
	end
	-- The page keeps the tables it is given, but the layout in use can change (Core.lua,
	-- SetPerCharacter), so it gets stand-ins that look the current one up each time.
	local function Live(get)
		return setmetatable({}, {
			__index = function(_, k) return get()[k] end,
			__newindex = function(_, k, v) get()[k] = v end,
		})
	end
	local db = Live(function() return QT:DB() end)
	local stack = Live(function() return QT:DB().stack end)
	local category = Settings.RegisterVerticalLayoutCategory("Option Pins")
	local function Add(variable, key, tbl, name, default, tooltip, onChange)
		local setting = Settings.RegisterAddOnSetting(category, variable, key, tbl, "boolean", name, default)
		Settings.CreateCheckbox(category, setting, tooltip)
		if Settings.SetOnValueChangedCallback and onChange then
			Settings.SetOnValueChangedCallback(variable, function() onChange() end)
		end
	end
	Add("OptionPins_Shown", "shown", db, "Show Option Pins controls",
		true, "Show every Option Pins button and slider. Same as /pins show and /pins hide.",
		function() QT:Refresh() end)
	Add("OptionPins_Locked", "locked", db, "Lock buttons and sliders in place",
		false, "Stops them being dragged by accident.")
	Add("OptionPins_PerCharacter", "perCharacter", OptionPinsDB, "Separate layout for each character",
		false, "Off: every character shares one layout. On: each character has its own pins, positions and Option Pins switches, starting from a copy of the shared layout. Unticking goes back to the shared layout and keeps each character's own for next time. This box itself applies to all characters. Same as /pins percharacter on and off.",
		function() QT:SetPerCharacter(OptionPinsDB.perCharacter) end)
	Add("OptionPins_Stack", "enabled", stack, "Stack minimap buttons into one",
		false, "Fold all Option Pins minimap buttons into one dot with three dots in it. Click it to fan them out; click again to fold them back.",
		function() QT:SetStacked(stack.enabled) end)
	-- The fan's pixel spacing, as sliders (same values as /pins fan).
	if Settings.CreateSlider and Settings.CreateSliderOptions then
		local F = QT.FAN
		local function AddFanSlider(variable, key, name, default, tooltip)
			local setting = Settings.RegisterAddOnSetting(category, variable, key, stack, "number", name, default)
			local options = Settings.CreateSliderOptions(F.min, F.max, 1)
			local right = MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label
				and MinimalSliderWithSteppersMixin.Label.Right
			if right and options.SetLabelFormatter then
				options:SetLabelFormatter(right, function(v) return string.format("%d px", v) end)
			end
			Settings.CreateSlider(category, setting, options, tooltip)
			if Settings.SetOnValueChangedCallback then
				Settings.SetOnValueChangedCallback(variable, function() QT:RefreshBubbles() end)
			end
		end
		AddFanSlider("OptionPins_FanSpacing", "gap", "Fan spacing", F.gap,
			"Pixels between fanned minimap dots, centre to centre. A minimap button is 31 px across, so 34 leaves a gap of a couple of pixels. Same as /pins fan <spacing>.")
		AddFanSlider("OptionPins_FanDistance", "out", "Fan distance", F.out,
			"How far out from the minimap ring the fanned dots sit, in pixels. Same as the second number in /pins fan.")
	end
	Add("OptionPins_AllowProxy", "allowProxy", db, "Allow settings that run Blizzard code",
		false, "About a third of the Options settings (graphics presets, action bars, nameplates, voice chat and others) apply by running Blizzard's own code. Changing those from an addon can cause 'Interface action blocked' errors, mostly after combat. Tick to allow them anyway; they are never changed in combat.",
		function() QT:SetAllowProxy(db.allowProxy, true) end)
	Settings.RegisterAddOnCategory(category)
	QT.optionsCategory = category
end

function QT:OpenOptions()
	if not scanned then ScanAndRestore() end
	self.Print("every setting in the Options window now has two Option Pins boxes at its left: the first makes a floating button or slider, the blue one a minimap button or a row in the slider panel.")
	if Settings and Settings.OpenToCategory and self.optionsCategory and self.optionsCategory.GetID then
		Settings.OpenToCategory(self.optionsCategory:GetID())
	end
end

-- 2.0 and earlier had a hand-made SD/HD minimap button. The Options window's Character
-- Models setting replaces it: keep it on the minimap, at the same spot, if it was on.
local function MigrateSDHD()
	local db = QT:DB()
	local old = db.buttons.sdhd
	if not old then return end
	local key = "PROXY_CHARACTER_MODELS_TOGGLE@bubble"
	if old.enabled ~= false and not db.buttons[key] then
		db.buttons[key] = { enabled = true, angle = old.angle }
	end
	db.buttons.sdhd = nil
end

-- The page's own switches, to redraw when the layout behind them changes.
local LAYOUT_SETTINGS = { "OptionPins_Shown", "OptionPins_Locked", "OptionPins_Stack",
	"OptionPins_FanSpacing", "OptionPins_FanDistance", "OptionPins_AllowProxy" }

-- Another layout is in use: add controls it has that weren't made yet, and bring the boxes
-- in the Options window and our own page in step.
function QT:OnLayoutChanged()
	MigrateSDHD()
	if scanned then self:RestoreOptions() end
	self:RefreshOptionBoxes()
	if Settings and Settings.NotifyUpdate then
		for _, variable in ipairs(LAYOUT_SETTINGS) do pcall(Settings.NotifyUpdate, variable) end
	end
end

function QT:OnLoaded()
	MigrateSDHD()
	local ok, err = pcall(RegisterAddOnPage)
	if not ok and self.debug then self.Print("options page: " .. tostring(err)) end
end

QT:On("SETTINGS_LOADED", ScanAndRestore)
QT:On("PLAYER_ENTERING_WORLD", function()
	if not scanned then ScanAndRestore() end
end)
