local cons = { }

local GITHUB = "https://raw.githubusercontent.com/Its-Kawi/"
local util = (getfenv().getgenv or function() return _G end)().QKUtil or (function() local url = GITHUB .. "Utilities/refs/heads/main/Utility/Main.lua" local rf, IF = getfenv().readfile or getfenv().read_file, getfenv().isfile or getfenv().is_file return loadstring(rf and IF and IF("QUtil/Utility.lua") and rf("QUtil/Utility.lua") or getfenv().request and getfenv().request({ Url = url, Method = "GET" }).Body or game:HttpGet(url))() end)()

local window = util:NullFireWindow()
local esp = util:ESP()
local lib = util:FunkyFridayAutoPlay()

esp:InitClass("Inactive Stages", { Color = Color3.fromRGB(85, 170, 127) })

window = window(cons, ...)

local function isBuzyStage(stage)
	if stage:GetAttribute("ActiveGame") then return true end
	
	for i, v in stage.Nodes:GetChildren() do
		if v:FindFirstChildOfClass("Attachment") then
			return true
		end
	end
	
	return false
end

local stages = workspace:WaitForChild("Map"):WaitForChild("Stages")
local plr = game:GetService("Players").LocalPlayer

local wait = task.wait
local spawn = task.spawn
local round = math.round
local min = math.min
local clamp = math.clamp

spawn(function()
	while wait(0.1) do
		local a = 0
		for i, v in stages:GetChildren() do
			a += 1
			esp.new(v, {
				Text = "Inactive Stage",
				Visible = not isBuzyStage(v)
			}, "Inactive Stages")
		end
		
		window.DisableBlurBackground = a == 1
	end
end)

local autoplayTab = window:AddTab("AP", { Text = "Auto Play", Icon = "l://play" })
autoplayTab:AddLabel({ Text = "Auto Player version: <b>" .. lib.Version .. "</b>" })
autoplayTab:AddLabel({ Text = "Quick fixes if autoplay does not work or works unstable:\n1. Change your note skin - sometimes autoplayer interprets your note skin as death/poison note\n2. Hit Offset in Funky Friday's settings missmatch the one in the script" })
autoplayTab:AddLabel({ Text = "If you found a bug, you can report it in NullFire tab. If you have an idea/suggestion, join our discord (also NullFire tab) and tell it there!" })

local autoplay = autoplayTab:AddLeftGroupbox("A", { Text = "Auto Play" })
local unfairRange, pna, frh, ape
local hideWhenFramework = { }

local function refreshCondition()
	local v = not ape.Value or pna.Value
	unfairRange.Disabled = v or not frh.Value
	unfairRange.Condition = not v
end
	
ape = autoplay:AddToggle("E", {
	Text = "Auto Play Enabled",
	Value = false,
	Callback = function(val)
		lib.AutoPlay = val
		refreshCondition()
	end
})

autoplay:AddToggle("PKM", {
	Text = "Key Press Mode",
	Tooltip = "Uses keypress function instead of firesignal. Key Press signals allows some external programms to detect key presses\n<b>Warning:</b> on some executors this could not work!\nThat feature greatly decreases performance on spammy songs\nOnly turn on that function when needed.",
	Value = false,
	Disabled = (getfenv().keypress == nil and getfenv().key_press == nil) or (getfenv().keyrelease == nil and getfenv().key_release == nil),
	Callback = function(val)
		lib.PressKeyMode = val
	end
})
autoplay:AddLabel("PKMWarning", { Text = 'Key Press Mode\n<b><font color="#FF3030">DO NOT ENABLE IT</font> WHEN NOT NEEDED, BECAUSE <font color="#FF3030">IT CAN CAUSE CRASHES ON SOME EXECUTORS</font></b>' })

autoplay:AddToggle("C", {
	Text = "Copy Enemy Notes",
	Tooltip = "When your lane has no arrows, it autoplays enemy's notes",
	Value = lib.CopyEnemyNotes,
	Callback = function(val)
		lib.CopyEnemyNotes = val
	end
})

local svd = autoplay:AddToggle("S", {
	Text = "SV Mode",
	Value = -- lib.SVEnabled,
		false,
	Tooltip = "Turn that feature on ONLY WHEN YOU HAVE OVER 20 FPS and if you're playing an SV song\nAutomatic SV detection is not implemented yet!",
	Callback = function(val)
		lib.SVEnabled = val
		window:Notification({ Title = "SV Mode", Text = "Turn that feature on ONLY WHEN YOU HAVE OVER 20 FPS and if you're playing an SV song\nAutomatic SV detection is not implemented yet!" })
	end
})

hideWhenFramework[#hideWhenFramework + 1] = svd

local hos = autoplay:AddSlider("O", {
	Text = "Hitbox Offset",
	Min = -1000,
	Max = 1000,
	Value = 0,
	Step = 1,
	Compact = true,
	AllowSetValue = true,
	Tooltip = "MAKE IT THE SAME AS IN FUNKY FRIDAY SETTINGS",
	Callback = function(val)
		lib.HitOffset = val / 1000
	end, Format = function(self)
		return self.Value .. " ms"
	end
})

hideWhenFramework[#hideWhenFramework + 1] = hos

autoplay:AddSlider("P", {
	Text = "Perfect Sick",
	Tooltip = "If you have bad device, make perfect sick early",
	Value = (lib.PerfectSick * 100) - 100,
	Min = -100,
	Max = 100,
	Step = 1,
	AllowSetValue = true,
	Callback = function(value)
		lib.PerfectSick = value / 100 + 1
	end,
	Format = function(self)
		local val = self.Value
		return val < -10 and "Early (" .. (-val) .. "%)" or (val >= -10 and val <= 10) and "Perfect Sick" .. (val == 0 and "" or val < 0 and " (" .. (-val) .. "% early)" or " (" .. val .. "% late)") or "Late (" .. val .. "%)"
	end
})

autoplay:AddButton({
	Text = "Teleport to Inactive Stage",
	Callback = function()
		if not plr.Character then return end
		for i, v in stages:GetChildren() do
			if not isBuzyStage(v) then
				plr.Character:PivotTo(v:GetPivot() + Vector3.new(0, 5, 0))
			end
		end
	end,
})

local performance = autoplayTab:AddLeftGroupbox("Op", { Text = "Optimizations" })
performance:AddSlider("N", {
	Text = "Reduce Note Render",
	Tooltip = "Higher values will result in less notes being rendered concurrently and less lags",
	Min = 0,
	Max = 100,
	Step = 1,
	Format = "%",
	Compact = true,
	AllowSetValue = true,
	Value = lib.Performance.Notes * 10,
	Callback = function(val)
		lib.Performance.Notes = val / 10
	end
})

performance:AddSlider("H", {
	Text = "Hide HUD (UI)",
	Min = 0,
	Max = 3,
	Step = 1,
	Compact = true,
	Value = lib.Performance.UI,
	AllowSetValue = true,
	Callback = function(val)
		lib.Performance.UI = val
	end
})

performance:AddToggle("S", {
	Text = "Disable 3D Rendering",
	Value = lib.Performance.Disable3D,
	Callback = function(val)
		lib.Performance.Disable3D = val
	end
})

local re
local function refresh()
	if re then
		re()
	end
end

local autoplaySettings = autoplayTab:AddRightGroupbox("AP", { Text = "Autoplay Settings" })
local skill = autoplaySettings:AddSlider("S", {
	Text = "Skill",
	Min = 0,
	Max = 100,
	Step = 1,
	Value = 100,
	Format = "%",
	Compact = true,
	Callback = refresh,
	AllowSetValue = true
})

local hht = autoplaySettings:AddSlider("HT", {
	Text = "Hit Holding Time",
	Min = 0,
	Max = 100,
	Step = 1,
	Value = 40,
	Format = "%",
	Compact = true,
	Callback = refresh,
	AllowSetValue = true
})

autoplaySettings:AddSeparator()

local le = autoplaySettings:AddCheckBox("L", {
	Text = "Legit",
	Value = false,
	Callback = refresh
})

local function lerp(a, b, c)
	return a + (b - a) * c
end

local KPSLimit = Vector2.new(4, 50)
local diff = math.abs(KPSLimit.X - KPSLimit.Y)
local diffPower = 10
local KPSLimitMin = Vector2.new(round(KPSLimit.X - (diff / diffPower)), round(KPSLimit.Y + (diff / diffPower)))

local lkps = autoplaySettings:AddSlider("LK", {
	Text = "Legit KPS (per key)",
	Min = KPSLimitMin.X - 1,
	Max = KPSLimitMin.Y + 1,
	Step = 0.1,
	Value = 9,
	Format = function(self)
		local val = self.Value
		return (val >= KPSLimitMin.X and val <= KPSLimitMin.Y and self:FixNum(clamp(val, KPSLimit.X, KPSLimit.Y)) or "inf") .. " KPS"
	end,
	Callback = refresh,
	AllowSetValue = true
})

local legacy = autoplayTab:AddRightGroupbox("LS", { Text = "Legacy Settings" })
local legacyChances = { }

for _, i in { "Sick", "Good", "Ok", "Bad", "Miss" } do
	legacyChances[i] = legacy:AddSlider({
		Text = i .. " Chance",
		Value = i == "Sick" and 100 or 0,
		Min = 0,
		Max = 100,
		Step = 0.1,
		Compact = true,
		AllowSetValue = true,
		Callback = refresh,
		Format = "%"
	})
end

legacy:AddSeparator()

kps = legacy:AddSlider({
	Text = "Max KPS",
	Tooltip = "0 = inf",
	Value = lib.KPS.Global,
	Min = 0,
	Max = 100,
	Step = 1,
	Compact = true,
	AllowSetValue = true,
	Callback = refresh
})

kpspk = legacy:AddSlider({
	Text = "Max KPS per key",
	Tooltip = "0 = inf",
	Value = lib.KPS.PerKey,
	Min = 0,
	Max = 35,
	Step = 1,
	Compact = true,
	AllowSetValue = true,
	Callback = refresh
})

legacy:AddSeparator()

hd = legacy:AddSlider({
	Text = "Hold Duration",
	Value = round(lib.HoldDuration.Value * 1000),
	Min = 0,
	Max = 1000,
	Step = 1,
	Compact = true,
	Callback = refresh,
	AllowSetValue = true,
	Format = function(self)
		return self.Value .. " ms"
	end
})

hdr = legacy:AddSlider({
	Text = "Hold Duration random",
	Value = round(lib.HoldDuration.Random * 1000),
	Min = 0,
	Max = 1000,
	Step = 1,
	Compact = true,
	Callback = refresh,
	AllowSetValue = true,
	Format = function(self)
		local val = self.Value
		return val ~= 0 and "-" .. round(val / 4) .. " to " .. val .. " ms" or "0 ms"
	end
})

legacy:AddSeparator()

local spray = legacy:AddToggle("S", {
	Text = "Spray",
	Tooltip = "Aka Legit\nMakes ms random when you hit notes, e.g. static 40 ms will turn into from 40 to -20 ms",
	Value = lib.Spray,
	Callback = refresh
})

local extra = autoplayTab:AddRightGroupbox({ Text = "Extra" })
local showNull
local moreStats = extra:AddToggle({
	Text = "Extra Stats",
	Value = lib.MoreStats,
	Callback = function(val)
		lib.MoreStats = val and (showNull.Value and "<font color=\"#BB33FF\">NullFire</font>" or true) or false
	end
})

showNull = extra:AddCheckBox({
	Text = "NullFire in extra stats",
	Value = lib.MoreStats ~= false,
	Callback = function(val)
		if moreStats.Value then
			moreStats:Set(false)
			moreStats:Set(true)
		end
	end
})

local frameworkTab
local frameworkObjects = { }

extra:AddSeparator({ Invisible = true })
frh = extra:AddToggle({
	Text = "Hook framework",
	Value = lib.UseFramework,
	Callback = function(val)
		lib.UseFramework = val
		
		for i, v in frameworkObjects do
			local condition = v.Options.Condition
			if condition == nil then
				condition = true
			end
			
			v.Disabled = not val or not condition
		end
		
		for i, v in hideWhenFramework do
			v.Visible = not val
		end
		
		refreshCondition()
		
		if val then
			window:Notification({ Title = "Hook framework", Text = "Since that function is dangerious, it's state won't be saved to config to prevent further crashes!\nYou have to re-enable that feature next time manually", Duration = 10 })
		end
	end,
	
	Disabled = not lib.CanUseFramework,
	DisabledTooltip = "Your executor does not support that function!",
	Tooltip = "Unlocks much stronger functions for the autoplayer",
	NoConfigs = true
})

extra:AddLabel("HFWarning", { Text = 'Hook framework\n<b><font color="#FF3030">Enabling it might cause your Roblox to crash</font></b>' })

frameworkTab = autoplayTab:AddLeftGroupbox("FH", { Text = "Framework Hooks" })
frameworkTab:AddSeparator({ Visible = frameworkTab:AddLabel({
	Visible = not lib.CanUseFramework,
	Text = "<b>Your executor doesn't support these functions!</b>"
}).Visible })

pna = frameworkTab:AddToggle({
	Text = "Prefer Native Autoplayer",
	Value = lib.PreferNativeAutoPlay,
	Callback = function(val)
		lib.PreferNativeAutoPlay = val
		refreshCondition()
	end,
	Tooltip = "Prefer old autoplayer while that function is enabled"
})

frameworkTab:AddLabel({
	Text = "Prefer Native Autoplayer\n<b>You might wanna disable that function to use new experimental and better autoplayer</b>"
})

frameworkTab:AddSeparator()

frameworkObjects[#frameworkObjects + 1] = pna

unfairRange = frameworkTab:AddSlider({
	Text = "Unfair range",
	Value = lib.Unfair * 1000,
	Min = 0,
	Max = 250,
	Step = 1,
	Format = function(self)
		return self:FixNum(self.Value) .. " ms"
	end,
	Callback = function(value)
		lib.Unfair = value / 1000
	end,
	Tooltip = "",
	Condition = false
})
frameworkObjects[#frameworkObjects + 1] = unfairRange

frameworkObjects[#frameworkObjects + 1] = frameworkTab:AddToggle({
	Text = "Score Generator",
	Value = lib.ScoreGenerator ~= 0 and lib.ScoreGenerator,
	Callback = function(val)
		lib.ScoreGenerator = val
	end
})

frameworkObjects[#frameworkObjects + 1] = frameworkTab:AddToggle({
	Text = "Force Fair Ratings",
	Value = lib.ForceFairRatings ~= 0 and lib.ForceFairRatings,
	Callback = function(val)
		lib.ForceFairRatings = val
	end,
	Tooltip = "Aka Force Sick\nAka Hitboxes\nMakes autoplayer ratings lag-immune and basically overwrites everything you've hit to something autoplayer decided"
})

frameworkObjects[#frameworkObjects + 1] = frameworkTab:AddToggle({
	Text = "Perfect Timings",
	Value = lib.PerfectTimings,
	Callback = function(val)
		lib.PerfectTimings = val
	end,
	Tooltip = "Aka Hitboxes (too)\nMakes autoplayer timings lag-immune and basically overwrites everything you've hit to something autoplayer decided"
})

frameworkObjects[#frameworkObjects + 1] = frameworkTab:AddToggle({
	Text = "Maximum Score",
	Value = lib.MaximumScore,
	Callback = function(val)
		lib.MaximumScore = val
	end,
	Tooltip = "Makes every hit give maximum score (might not work with some settings)"
})

frameworkObjects[#frameworkObjects + 1] = frameworkTab:AddToggle({
	Text = "Never Miss",
	Value = lib.NeverMiss,
	Callback = function(val)
		lib.NeverMiss = val
	end,
	Tooltip = "'Force Fair Ratings', but only for misses"
})

for i, v in frameworkObjects do
	v.Disabled = not frh.Value
end

refreshCondition()

local useLegacy = autoplay:AddCheckBox({
	Text = "Use Legacy Auto-Play settings",
	Value = false,
	Callback = refresh
})

re = function()
	legacy.Visible = useLegacy.Value
	autoplaySettings.Visible = not useLegacy.Value
	
	svd.Visible = not lib.FrameworkConnected
	
	if useLegacy.Value then
		for i, v in legacyChances do
			lib.Chances[i] = v.Value
		end
		
		lib.KPS.Global = kps.Value
		lib.KPS.PerKey = kpspk.Value
		lib.HoldDuration.Value = hd.Value / 1000
		lib.HoldDuration.Random = hdr.Value / 1000
		lib.Spray = spray.Value
	else
		local val = skill.Value
		local legit = le.Value
		local kps = lib.Display.KPS
		
		local lkps = lkps.Value
		local maxLegitKPS = lkps >= KPSLimitMin.X and lkps <= KPSLimitMin.Y and clamp(lkps, KPSLimit.X, KPSLimit.Y) or 1 / 0
		
		local vlq50 = val <= 50
		local div = vlq50 and val / 50 or kps > (maxLegitKPS - 2) and legit and lerp((val - 50) / 50, 0, round((kps - (maxLegitKPS - 2)) / 25)) or (val - 50) / 50
		
		lib.Chances.Sick = vlq50 and lerp(50, 90, div) or lerp(90, 100, div)
		lib.Chances.Good = vlq50 and lerp(50, 60, div) or lerp(60, 0, div)
		lib.Chances.Ok = vlq50 and lerp(40, 25, div) or lerp(25, 0, div)
		lib.Chances.Bad = vlq50 and lerp(30, 5, div) or lerp(5, 0, div)
		lib.Chances.Miss = vlq50 and lerp(20, 1, div) or lerp(1, 0, div)

		lib.KPS.Global = (legit and maxLegitKPS - 2 or 0) * 10
		lib.KPS.PerKey = legit and maxLegitKPS + 1 or 0
		lib.Spray = legit

		local val = hht.Value
		if val > 75 then
			local div = (100 - val) / 25
			lib.HoldDuration.Value, lib.HoldDuration.Random = lerp(0.25, 0.125, div), lerp(0.15, 0.1, div)
		elseif val > 50 then
			local div = (75 - val) / 25
			lib.HoldDuration.Value, lib.HoldDuration.Random = lerp(0.125, 0.067, div), lerp(0.1, 0.05, div)
		elseif val > 25 then
			local div = (50 - val) / 25
			lib.HoldDuration.Value, lib.HoldDuration.Random = lerp(0.067, 0.03, div), lerp(0.05, 0.03, div)
		else
			local div = (25 - val) / 25
			lib.HoldDuration.Value, lib.HoldDuration.Random = lerp(0.03, 0, div), lerp(0.03, 0, div)
		end
	end
end

re()
-- cons[#cons + 1] = game:GetService("RunService").Stepped:Connect(re)
