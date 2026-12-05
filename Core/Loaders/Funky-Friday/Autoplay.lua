-- Autoplayer API
-- Made with love
-- By Kawi

local settings = {
	Version = "2.18 [beta]", -- autoplayer version

	Author = {
		DiscordServer = "https://discord.gg/4bexJD6WVT",
		Discord = "@its_kawi"
	},

	AutoPlay = false,
	CopyEnemyNotes = false, -- I find this stupid | When your lane has no arrows, it autoplays enemy's notes
	HitOffset = 0,

	SVEnabled = false,
	PressKeyMode = false,

	UseFramework = false, -- when true, it tries to connect to the framework
	IsFrameworkConnected = false, -- read only
	Unfair = 0, -- 'time travel', in seconds, positive only | can be buggy
	ScoreGenerator = 0, -- generates score out of thin air
	ForceFairRatings = false, -- forces all your hits to be "Sick", even the misses
	PerfectTimings = false, -- tricks the game into giving you some other ms value rather the one you've actually hit
	MaximumScore = false, -- makes all your hits give the maximum score, including misses
	NeverMiss = false, -- turns any miss into a perfect hit
	PreferNativeAutoPlay = true, -- makes framework don't use it's autoplayer

	Performance = {
		Notes = 2, -- 0 - 10. 0-8 decrease amount of notes that can be rendered, 9 hides opponent's side, 10 hides your's
		UI = 0, -- 0 - 3. 1 removes accuracy gauge, 2 removes indicators (sick, good, etc.), 3 hides the whole HUD 

		Disable3D = false
	},

	KPS = { -- limits your keys per second
		PerKey = 0, -- 0 = inf
		Global = 0, -- 0 = inf
	},

	HoldDuration = {
		Value = 0.05, -- in seconds
		Random = 0 -- range: -25% to 100% | in seconds
	},

	MoreStats = false, -- if true, stats will have autoplayer stats also, if string, it will act as its "true", but will contain that one string on top of the stats

	TimeLeft = 0,
	TimePassed = 0,
	SongRealDuration = 0,
	SongDuration = 0,

	ScrollSpeed = 0,

	Display = {
		Lanes = {
			Me = {
				TotalNotes = 0,
				NotesRendered = 0,
				NotesVisible = 0
			},
			Enemy = {
				TotalNotes = 0,
				NotesRendered = 0,
				NotesVisible = 0
			}
		},

		TotalNotes = 0,
		NotesRendered = 0,
		NotesVisible = 0,

		FPS = 0,
		KPS = 0,

		IsModChart = false,
		IsSV = false,

		Rate = 1,
		SongDifficulty = "",
		SongNameColor = Color3.new(1, 1, 1),
		SongName = "",
		TimeLeft = 0,
		SongDuration = 0,
		SongRealDuration = 0,
		TimePassed = 0,
	},

	Spray = false, -- aka Legit | makes ms splat when you hit notes, e.g. static 40 ms will turn into from 40 to -20 ms
	PerfectSick = 0, -- 0 to 2

	Chances = {
		Sick = 100,
		Good = 0,
		Ok = 0,
		Bad = 0,
		Miss = 0
	},

	Supported = { -- 3 = supported, 2 = kinda supported, 1 = poorly supported, 0 = not supported
		["SV"] = 2,
		["Mod Charts"] = 3,
		["Multi-Key"] = 3,
		["Down & Up Scroll"] = 3,
		["Start Auto Play during a song"] = 3,
		["Solara/Solara/Mobile"] = 3,
		["Keep Auto-Playing while buzy"] = 2,
		["Boss Fights"] = 2
	}
}

local canUseFramework = getfenv().create_comm_channel and getfenv().get_comm_channel and getfenv().run_on_actor and true
settings.CanUseFramework = canUseFramework

local global = getfenv().getgenv and getfenv().getgenv() or _G
local key = "FFAutoPlayLib"

if global[key] then
	return global[key]
end

local GITHUB = "https://raw.githubusercontent.com/Its-Kawi/"
local util = (getfenv().getgenv or function() return _G end)().QKUtil or (function() local url = GITHUB .. "Utilities/refs/heads/main/Utility/Main.lua" local rf, IF = getfenv().readfile or getfenv().read_file, getfenv().isfile or getfenv().is_file return loadstring(rf and IF and IF("QUtil/Utility.lua") and rf("QUtil/Utility.lua") or getfenv().request and getfenv().request({ Url = url, Method = "GET" }).Body or game:HttpGet(url))() end)()

if global[key] then
	return global[key]
end

local event = util:Event()
local message = event.new()
local songStarted = event.new()
local songStopped = event.new()
local songStopped = event.new()
local noteAdded = event.new()
local noteRemoved = event.new()

settings.Message = message

settings.Events = {
	SongStarted = songStarted, -- (<CORE>)
	SongStopped = songStopped, -- (<CORE>)
	Message = message, -- (text, title)
	NoteAdded = noteAdded, -- (<NOTE>)
	NoteRemoved = noteRemoved, -- (<NOTE>)
	FrameworkConnected = event.new() -- ()
}

local plrs = game:GetService("Players")
local plr = plrs.LocalPlayer or plrs.PlayerAdded:Wait()
local pgui = plr:WaitForChild("PlayerGui")

local tick = tick
local defer = task.defer
local spawn = task.spawn
local delay = task.delay
local _wait = task.wait
local pcall = pcall
local max = math.max
local min = math.min
local error = error
local tonumber = tonumber
local insert = table.insert
local remove = table.remove
local find = table.find
local c3n = Color3.new
local random = math.random
local sort = table.sort
local abs = math.abs
local v2 = vector.create
local round = math.round
local clamp = math.clamp
local keypress = getfenv().keypress or getfenv().key_press
local keyrelease = getfenv().keyrelease or getfenv().key_release
local run_on_actor = getfenv().run_on_actor

local display = settings.Display

local function clone(a)
	local b = { }

	for i, v in a do
		b[i] = v
	end

	return b
end

local inf = 1 / 0

local lastOffset = 0
local function wait(t)
	t = max(tonumber(t) or 0, 0)
	local took = _wait(t)

	if t == 0 then
		lastOffset = took - t
	end

	return took
end

local globalScrollSpeedBuffer = { }
local globalScrollSpeed = 0

local songId = 0
local rate = 1
local timePassed = 0

spawn(function()
	local unpack = unpack or table.unpack
	local c3r, c3h = Color3.fromRGB, Color3.fromHex

	local function decodeTime(time)
		local split = time:split(":")
		if #split == 1 then return tonumber(time) end

		while #split < 4 do
			insert(split, 1, 0)
		end

		return (split[1] * 86400) + (split[2] * 3600) + (split[3] * 60) + split[4]
	end

	local topLabel = pgui:WaitForChild("GameGui"):WaitForChild("Screen"):WaitForChild("TopLabel"):WaitForChild("Label")
	topLabel.Changed:Connect(function()
		local text = topLabel.Text
		local splitted = text:split("\n")

		if #splitted == 3 then
			local l1, l3 = splitted[1], splitted[3]
			if l1:sub(-2, -1) == "x)" then
				local endBracket = -3
				while true do
					if l1:sub(endBracket, endBracket) == "(" then
						rate = tonumber(l1:sub(endBracket + 1, -3))
						display.Rate = rate
						break
					end

					endBracket -= 1
					if -endBracket > #l1 then
						display.Rate = 1
						break
					end
				end
			else
				display.Rate = 1
			end

			local difficultyStart = l1:find("</font> (", 0, true)
			if difficultyStart then
				local difficultyEnd = l1:find(")", difficultyStart, true)
				display.SongDifficulty = l1:sub(difficultyStart + 9, difficultyEnd - 1)
			end

			local colorStart = l1:find("><font color='", 0, true)
			if colorStart then
				local colorEnd = l1:find("'>", colorStart, true) + 1
				local color = l1:sub(colorStart + 14, colorEnd - 2):gsub("\n\r\f\t\s\0 ", ""):lower()

				if color:sub(1, 3) == "rgb" then
					display.SongNameColor = c3r(unpack(color:sub(5, -2):split(",")))
				elseif color:sub(1, 1) == "#" then
					display.SongNameColor = c3h(color:sub(2, -1))
				end
			end

			display.SongName = l1:sub((l1:find(")'>", 0, true)) + 3, (l1:find("</f", 0, true)) - 1)

			local s, r = pcall(decodeTime, l3:sub(1, -10))
			display.TimeLeft = s and r or 0
			settings.TimeLeft = display.TimeLeft
			display.SongDuration = max(display.TimeLeft, display["Song" .. "Duration"], 0) -- suspend studio warning
			display.SongRealDuration = round(display.SongDuration * display.Rate)
			settings.SongRealDuration = display.SongRealDuration

			timePassed = round((display.SongDuration - display.TimeLeft) * display.Rate)
			display.TimePassed = timePassed
			settings.TimePassed = display.TimePassed
		end
	end)
end)

spawn(function()
	delay(0, game.Destroy, workspace:WaitForChild("Map", 9e9):WaitForChild("Stages", 9e9):WaitForChild("Boss", 9e9):WaitForChild("Teams", 9e9):WaitForChild("Left", 9e9))
end)

local mode = false
local kbs = { }
local KPS = 0

local guiServ = game:GetService("GuiService")
local uis = game:GetService("UserInputService")
local escOpen, buzy = guiServ.MenuIsOpen, uis:GetFocusedTextBox() ~= nil
local onWindow = (getfenv().isrbxactive or getfenv().is_rbx_active or function() return true end)()

uis.WindowFocused:Connect(function()
	onWindow = true
end)

uis.WindowFocusReleased:Connect(function()
	onWindow = false
end)

guiServ.MenuClosed:Connect(function()
	escOpen = false
end)

guiServ.MenuOpened:Connect(function()
	escOpen = true
end)

uis.TextBoxFocused:Connect(function(tb)
	wait()
	buzy = true
end)

uis.TextBoxFocusReleased:Connect(function()
	buzy = false
end)

local bridge if canUseFramework then
	spawn(function()
		local actor = plr:WaitForChild("PlayerScripts"):WaitForChild("ClientActor")
		local actorBridge = util:ActorBridge()

		while not settings.UseFramework do wait(0.1) end

		local conn = actorBridge.new(actor)

		spawn(run_on_actor, actor, (util:HttpGetAsync(GITHUB .. "Null-Fire/refs/heads/main/Core/Loaders/Funky-Friday/FrameworkAutoplay.lua")), conn.ID) -- this will be the code that gonna be ran under an actor

		local br = actorBridge.newSyncedTable(conn, {
			[0] = false,				-- [POST] Failed
			[1] = false,				-- [POST] Ready
			[2] = false,				-- [BOTH] Connection test
			[3] = { },					-- [POST] KPS per lane
			[4] = 0,					-- [POST] KPS
			[5] = false,				-- [POST] Playing

			[6] = false,				-- [READ] Auto play
			[7] = false,				-- [READ] Copy enemy notes
			[8] = false,				-- [READ] KeyPress mode
			[9] = { },					-- [READ] Keycodes
			[10] = 0,					-- [READ] KPS limit per lane
			[11] = 0,					-- [READ] KPS limit
			[12] = 0,					-- [READ] Holding time
			[13] = 0,					-- [READ] Random holding time
			[14] = false,				-- [READ] Spray
			[15] = 0,					-- [READ] Perfect Sick
			[16] = { 100, 0, 0, 0, 0 },	-- [READ] Chances
			[17] = 0,					-- [READ] Unfair range
			[18] = false,				-- [READ] Score generator
			[19] = false,				-- [READ] Force fair ratings
			[20] = false,				-- [READ] Perfect timings value
			[21] = false,				-- [READ] Maximum score per hit
			[22] = false,				-- [READ] Never miss
			[23] = true,				-- [READ] Use Framework

			[24] = false,				-- [POST] Is SV
			[25] = false,				-- [BOTH] Scroll speed changed
			[26] = 0,					-- [POST] Hitbox Offset
		})

		while not br[1] and not br[0] do wait() end
		br[2] = 1
		while br[2] ~= 2 and not br[0] do wait() end
		br[2] = 1
		while br[2] ~= true and not br[0] do wait() end

		if br[0] then
			return warn("Bridge failed")
		end

		bridge = br
		settings.Events.FrameworkConnected:Fire()
		settings.IsFrameworkConnected = true

		for i, k in kbs do
			bridge[9][i] = k
		end

		bridge[9] = bridge[9]

		while wait(1 / 10) do
			KPS = bridge[4]
			display.KPS = KPS

			bridge[6] = settings.AutoPlay and ((not settings.PreferNativeAutoPlay) or escOpen or buzy or not onWindow or bridge[24])
			bridge[7] = settings.CopyEnemyNotes
			bridge[8] = mode
			--     9
			bridge[10] = settings.KPS.PerKey
			bridge[11] = settings.KPS.Global
			bridge[12] = settings.HoldDuration.Value
			bridge[13] = settings.HoldDuration.Random
			bridge[14] = settings.Spray
			bridge[15] = settings.PerfectSick
			bridge[16][1] = settings.Chances.Sick
			bridge[16][2] = settings.Chances.Good
			bridge[16][3] = settings.Chances.Ok
			bridge[16][4] = settings.Chances.Bad
			bridge[16][5] = settings.Chances.Miss
			bridge[16] = bridge[16]
			bridge[17] = settings.Unfair
			bridge[18] = settings.ScoreGenerator
			bridge[19] = settings.ForceFairRatings
			bridge[20] = settings.PerfectTimings
			bridge[21] = settings.MaximumScore
			bridge[22] = settings.NeverMiss
			bridge[23] = settings.UseFramework
		end
	end)
end

local inputs = { }
local tempConns = { }
local vsrgConnection, vsrgConn2

local scr = Enum.InputBindingType.Scriptable
local inpFire

local onInput; function onInput(v, overwrite)
	local input
	local laneNum = tonumber(v.Name:sub(5))
	local start = tick()

	while not input and vsrgConnection do
		for idx, val in v:GetChildren() do
			if val.Name:match("Gamepad") or tick() - start > 2 and val.Name:match("Keyboard") or tick() - start > 4 then
				input = val
				break
			end
		end

		if input then
			break
		end

		wait()
	end

	if not input then return end
	input.Type = scr

	if not overwrite then
		tempConns[#tempConns + 1] = input:GetPropertyChangedSignal("Type"):Connect(function()
			input.Type = scr
		end)

		local lastRefresh = 0
		tempConns[#tempConns + 1] = v.ChildAdded:Connect(function()
			local ct = tick()
			if ct - lastRefresh > 0.02 then
				lastRefresh = ct
				onInput(v, true)
			end
		end)
	end

	inputs[laneNum] = input
	inpFire = input.Fire
end

local function hookInputs(vsrgContext)
	inputs = { }

	vsrgConnection = vsrgContext:GetPropertyChangedSignal("Parent"):Connect(function()
		if not vsrgContext.Parent then
			for _, v in tempConns do
				if v.Connected then
					v:Disconnect()
				end
			end

			inputs = { }
			vsrgConnection:Disconnect()
			vsrgConn2:Disconnect()
			vsrgConnection = nil
		end
	end)

	for i, v in vsrgContext:GetChildren() do
		onInput(v)
	end

	vsrgConn2 = vsrgContext.ChildAdded:Connect(onInput)
end

local kbVals = { }
local function getUnrepeated(data)
	local n = #data
	local assignment = { }
	local used = { }

	local sortedIndices = { }
	for i = 1, n do sortedIndices[i] = i end

	local function sortF(a, b)
		if #a == #b then
			return a < b
		end

		return #a < #b
	end

	sort(sortedIndices, function(a, b) return #data[a] < #data[b] end)

	local backtrack; backtrack = function(idx)
		if idx > n then return true end

		local setIdx = sortedIndices[idx]
		local candidates = { }

		for _, val in ipairs(data[setIdx]) do
			if not used[val] then
				insert(candidates, val)
			end
		end

		sort(candidates, sortF)

		for _, val in ipairs(candidates) do
			assignment[setIdx] = val
			used[val] = true

			if backtrack(idx + 1) then
				return true
			end

			used[val] = nil
			assignment[setIdx] = nil
		end

		return false
	end

	if backtrack(1) then
		local result = { }
		for i = 1, n do result[i] = assignment[i] end

		return result
	end

	return { }
end

local _fireLane
function _fireLane(laneIndex, state)
	local inp = inputs[laneIndex]
	if not inp then return end

	local s, e = pcall(inpFire, inp, state)
	if not s then
		input.Type = scr
		_fireLane(laneIndex, state)
	end
end

local keyEnums = util:Keys()
local _keyPressLane
function _keyPressLane(laneIndex, state)
	if escOpen or buzy or not onWindow then
		return _fireLane(laneIndex, state)
	end

	local kb = kbs[laneIndex]
	if not kb then
		return _fireLane(laneIndex, state)
	end

	if state then
		keypress(kb)
	else
		keyrelease(kb)
	end
end

local fireLane = _fireLane

local kbsRefreshing = false
local ekc = Enum.KeyCode

local function refreshKbs()
	wait()
	if kbsRefreshing then return end

	kbsRefreshing = true
	kbs = getUnrepeated(kbVals)
	for i, v in kbs do
		local k = keyEnums[ekc:FromName(v)]
		kbs[i] = k

		if bridge and k then
			bridge[9][i] = k
		end
	end

	if bridge then
		bridge[9] = bridge[9]
	end

	wait()
	kbsRefreshing = false
end

local laneStates = { }
local laneHitIndexes = { }
local perLaneKPS = { }
local lastKeyHit = 0

local function appendKPS(lane)
	lastKeyHit = tick()

	KPS += 1
	perLaneKPS[lane] = (perLaneKPS[lane] or 0) + 1
	display.KPS = KPS

	wait(1)

	KPS -= 1
	perLaneKPS[lane] -= 1
	display.KPS = KPS
end

local function hitLane(laneIndex, duration)
	duration = duration or 0

	if laneStates[laneIndex] then
		fireLane(laneIndex, false)
		laneStates[laneIndex] = false
	end

	spawn(appendKPS, laneIndex)
	fireLane(laneIndex, true)
	laneStates[laneIndex] = true

	laneHitIndexes[laneIndex] = (laneHitIndexes[laneIndex] or -1) + 1
	local myIndex = laneHitIndexes[laneIndex]

	if duration > 0 then
		wait(duration)
	end

	if laneHitIndexes[laneIndex] == myIndex then
		fireLane(laneIndex, false)
		laneStates[laneIndex] = false
	end
end

local kpsBuffers = { }
local kpsK, kpsG = settings.KPS.PerKey, settings.KPS.Global
if kpsK == 0 then kpsK = inf end
if kpsG == 0 then kpsG = inf end

local function tryHitLane(laneIndex, duration, skipWait)
	local current = tick()
	local k = settings.KPS

	if (perLaneKPS[laneIndex] or 0) > round(kpsK / 2.5) or 1 / kpsK > current - (kpsBuffers[laneIndex] or 0) or KPS > kpsG then return false end
	kpsBuffers[laneIndex] = current

	if skipWait then
		spawn(hitLane, laneIndex, duration)
	else
		hitLane(laneIndex, duration)
	end

	return true
end

local function waitForChildError(object, childName, timeout)
	timeout = timeout or 30

	local ret = object:WaitForChild(childName, timeout)
	if not ret then
		error("Failed to find child \"" .. childName .. "\" in " .. object:GetFullName() .. " in " .. timeout .. " seconds", 0)
	end

	return ret
end

local function getAverage(t)
	local avg = 0
	local l = #t

	for i = 1, l do
		avg += t[i]
	end

	avg /= l
	return avg ~= avg and 0 or avg
end

local function append(table, value, size)
	local size = round(max(tonumber(size) or 0, 1))

	while #table >= size do
		remove(table, #table)
	end

	insert(table, 1, value)
	return getAverage(table)
end

local rng = random()

local badNoteAssets = { "rbxassetid://103483801062498", "rbxassetid://88530467220950", "rbxassetid://109130876544260", "rbxassetid://120222801097284", "rbxassetid://101951481332606", "" }
local black = c3n()
local ch = settings.Chances

local function rollChance()
	local total = 0
	for _, weight in ch do
		total += weight
	end

	local r = rng * total
	local sum = 0

	for k, weight in ch do
		sum += weight
		if r <= sum then
			return k
		end
	end

	return "Sick"
end

local useX = false
local function UDimToVector2(ud)
	return v2(useX and ud.X.Scale or 0, ud.Y.Scale, 0)
end

local function isDownS(data)
	local topOnes = 0
	local receptor = data.Receptor

	for laneIndex, note in data.Notes do
		if note.Note.Position.Y.Scale < receptor.Position.Y.Scale + 0.5 then
			topOnes += 1
		end
	end

	return topOnes / #data.Notes > 0.75
end

local function sortLane(data)
	local function sortF(a, b)
		local cond = a.Note.Position.Y.Scale < b.Note.Position.Y.Scale
		if data.IsDownScroll then
			cond = not cond
		end

		return cond
	end

	sort(data.Notes, sortF)
	sort(data.BadNotes, sortF)
end

local boolIdx = {
	[true] = "Me",
	[false] = "Enemy"
}

local total = 0
local sperf = settings.Performance
local notesperf = sperf.Notes
local renderQueue = {
	[true] = { }, -- mine
	[false] = { } -- enemy
}

local alreadyRendered = {
	[true] = 0,
	[false] = 0
}

local function calcRender(isMine)
	return round(notesperf <= 0 and inf or (notesperf >= 9 and not isMine or notesperf >= 10 and isMine) and 0 or (1000 / globalScrollSpeed) / min(notesperf, 8))
end

local dlanes = display.Lanes
local function flushRenderQueue(queue, isMine)
	local maxRendersAllowed = calcRender(isMine)
	local canRender = maxRendersAllowed - alreadyRendered[isMine]

	for i = min(canRender, #queue), 1, -1 do
		local note = remove(queue, i)
		note.Visible = true

		alreadyRendered[isMine] += 1
	end

	dlanes[boolIdx[isMine]].NotesVisible = alreadyRendered[isMine]
	display.NotesVisible = dlanes[boolIdx[true]].NotesVisible + dlanes[boolIdx[false]].NotesVisible
end

noteAdded:Connect(function(note)
	local isMine = note.IsMine
	local queue = renderQueue[isMine]
	local note = note.Note
	local maxRendersAllowed = calcRender(isMine)

	note.Visible = notesperf <= 0
	insert(queue, note)
	flushRenderQueue(queue, isMine)
end)

noteRemoved:Connect(function(note)
	local isMine = note.IsMine
	local queue = renderQueue[isMine]

	local found = find(queue, note.Note)
	if found then
		remove(queue, found)
	else
		alreadyRendered[isMine] -= 1
	end

	flushRenderQueue(queue, isMine)
end)

local dataIndex = {
	[true] = "My",
	[false] = "Enemy"
}

local offsets = {
	Sick = 0.05,
	Good = 0.1,
	Ok = 0.15,
	Bad = 0.2,
	Miss = 0.3
}

local offsetOffset = 0.01
local hitOffset0 = offsets.Sick
local hitOffset01 = hitOffset0 - offsetOffset
local hitOffset02 = offsetOffset * 2
local rendered = 0
local spr = settings.Spray

local side = "Left"

local function getDistance(a, b)
	return (a - b).Magnitude
end

local function getClosest(toIterate)
	if not plr.Character then return end

	local c, d = nil, inf

	for _, v in toIterate:GetChildren() do
		local m = getDistance(v:GetPivot().Position, plr.Character:GetPivot().Position)
		if m < d then
			c, d = v, m
		end
	end

	return c, d
end

local function getMyStage()
	if workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Stages") then
		return getClosest(workspace.Map.Stages)
	end
end

local function getMySide()
	local stage = getMyStage()
	if stage then
		local node = getClosest(stage.Nodes)
		if node then
			return node.Name:sub(1, node.Name:find("_") - 1)
		end
	end
end

local su, si = pcall(getMySide)
if su and si then
	side = si
end

spawn(function()
	while true do
		su, si = pcall(getMySide)
		if su and si then
			wait(1)

			if not settings.Playing then
				side = si
			end
		else
			wait(0.1)
		end
	end
end)

local function onNote(note, data, sharedData, isNew, s)
	local isMine = s == side
	local sprite = note:WaitForChild("LayeredSprite"):WaitForChild("1")
	local isBlack = sprite.ImageColor3 == black

	local uiGr = sprite:WaitForChild("UIGradient", 0.025)

	local n = dataIndex[isMine] .. "Notes"
	local n2 = dataIndex[isMine] .. "BlackNotes"

	sharedData.Notes += 1
	sharedData[n] += 1
	sharedData[n2] += isBlack and isMine and 1 or 0

	local isGood = (uiGr and uiGr.Transparency.Keypoints[1].Value ~= 1 or not uiGr) and note.Visible and (not isBlack or sharedData[n2] / sharedData[n] > 0.75) and not find(badNoteAssets, (sprite.Image:gsub("[\n\r\f\t \0]", "")))
	local toInsert
	if isGood then
		toInsert = data.Notes
	else
		toInsert = data.BadNotes
	end

	local catName = boolIdx[isMine]
	local cat = dlanes[catName]
	local destroying = event.new()
	local rolled = rollChance()
	local noteData = {
		Note = note,
		Rolled = rolled,
		HitDistance = spr and (rolled == "Sick" and (rng * 0.075) - 0.025 - offsetOffset or max(offsets[rolled] - hitOffset0, 0) + hitOffset02 + (rng * hitOffset01)) or offsets[rolled] or hitOffset01,
		IsBad = not isGood,
		IsNew = isNew,
		IsMine = isMine,
		Hit = false,
		Lane = data,
		LaneIndex = data.LaneIndex,
		Destroyed = false,
		Destroying = destroying,
		DisplayCategory = cat,
		CategoryName = catName
	}

	local m = isMine and 1 or 0

	total += 1
	cat.TotalNotes += 1
	cat.NotesRendered += 1
	display.TotalNotes += 1
	display.NotesRendered += 1
	rendered += 1

	defer(noteAdded.Fire, noteAdded, noteData)

	toInsert[#toInsert + 1] = noteData
	if isNew then
		local isDownScrollSpawn = note.Position.Y.Scale < data.Receptor.Position.Y.Scale + 0.5
		if isDownScrollSpawn ~= data.IsDownScroll then
			data.IsDownScroll = isDownScrollSpawn
			sortLane(data)
		end
	end

	while note.Parent do
		note:GetPropertyChangedSignal("Parent"):Wait()
	end

	cat.NotesRendered -= 1
	display.NotesRendered -= 1
	rendered -= m
	noteData.Hit = true

	noteRemoved:Fire(noteData)
	destroying:Fire()
	noteData.Destroyed = true

	local found = find(toInsert, noteData)
	if found then
		remove(toInsert, found)
	end
end

local keybindConversionTable = {
	["rbxassetid://74240184806752"] = "B",
	["rbxassetid://103833570390385"] = "LeftAlt",
	["rbxassetid://84928053516510"] = "T",
	["rbxassetid://118154874008577"] = "Eight",
	["rbxassetid://124296271633821"] = "Four",
	["rbxassetid://82538882842843"] = "C",
	["rbxassetid://88664182995815"] = "P",
	["rbxassetid://102727136552610"] = "K",
	["rbxassetid://120654253925338"] = "Tab",
	["rbxassetid://118934070598089"] = "BackSlash",
	["rbxassetid://76790652760322"] = "U",
	["rbxassetid://97875781838959"] = "Seven",
	["rbxassetid://73737606937170"] = "BackSlash",
	["rbxassetid://74201786595324"] = "Return",
	["rbxassetid://117056368827812"] = "A",
	["rbxassetid://71797374210606"] = "B",
	["rbxassetid://72710523580760"] = "Minus",
	["rbxassetid://134840693415879"] = "Slash",
	["rbxassetid://93529738918008"] = "I",
	["rbxassetid://96276376151138"] = "MouseWheel",
	["rbxassetid://121167459905524"] = "G",
	["rbxassetid://80336371710031"] = "Equals",
	["rbxassetid://133737689745106"] = "Two",
	["rbxassetid://93170822046983"] = "Left",
	["rbxassetid://89764155405691"] = "Space",
	["rbxassetid://70745421534594"] = "RightShift",
	["rbxassetid://70940498695801"] = "N",
	["rbxassetid://134453542370649"] = "MouseLeftButton",
	["rbxassetid://105304552225188"] = "J",
	["rbxassetid://77246949610418"] = "LeftBracket",
	["rbxassetid://108618186995505"] = "D",
	["rbxassetid://116343842082255"] = "Z",
	["rbxassetid://92134154592936"] = "M",
	["rbxassetid://134893867998488"] = "C",
	["rbxassetid://73897952889874"] = "Up",
	["rbxassetid://98159144653775"] = "LeftAlt",
	["rbxassetid://98332276730837"] = "MousePosition",
	["rbxassetid://122218623301349"] = "One",
	["rbxassetid://110882385671303"] = "Quote",
	["rbxassetid://111147051811336"] = "L",
	["rbxassetid://92827049116197"] = "LeftControl",
	["rbxassetid://81820256521313"] = "I",
	["rbxassetid://78842430541437"] = "Q",
	["rbxassetid://92383953543805"] = "X",
	["rbxassetid://79569752543462"] = "V",
	["rbxassetid://115983763764735"] = "Space",
	["rbxassetid://95344243159989"] = "V",
	["rbxassetid://75624002057911"] = "RightBracket",
	["rbxassetid://103470608391752"] = "Y",
	["rbxassetid://111395652448359"] = "Comma",
	["rbxassetid://76798444457243"] = "E",
	["rbxassetid://104398689526274"] = "A",
	["rbxassetid://80044456855672"] = "D",
	["rbxassetid://104506943002977"] = "MouseMiddleButton",
	["rbxassetid://103541450758854"] = "Nine",
	["rbxassetid://84276065519842"] = "Zero",
	["rbxassetid://108606980704267"] = "Escape",
	["rbxassetid://121406042598339"] = "Six",
	["rbxassetid://134661708600022"] = "Four",
	["rbxassetid://135509714173919"] = "MouseWheel",
	["rbxassetid://94325811716381"] = "Zero",
	["rbxassetid://84445570401620"] = "T",
	["rbxassetid://94871807316049"] = "X",
	["rbxassetid://118186771648691"] = "Down",
	["rbxassetid://102976382579175"] = "E",
	["rbxassetid://137785336022756"] = "F",
	["rbxassetid://134561665832722"] = "K",
	["rbxassetid://90030362564732"] = "G",
	["rbxassetid://87081803070385"] = "Comma",
	["rbxassetid://79980400196669"] = "Period",
	["rbxassetid://84838695691184"] = "Three",
	["rbxassetid://71234710698800"] = "J",
	["rbxassetid://122607321919048"] = "Equals",
	["rbxassetid://89069980957897"] = "Q",
	["rbxassetid://125930299934408"] = "Tab",
	["rbxassetid://105645092608912"] = "Return",
	["rbxassetid://82165867267635"] = "Minus",
	["rbxassetid://71889030564789"] = "Two",
	["rbxassetid://135586063697514"] = "Five",
	["rbxassetid://138621289635525"] = "Three",
	["rbxassetid://81758762928714"] = "H",
	["rbxassetid://104434335592978"] = "Six",
	["rbxassetid://117793273384123"] = "N",
	["rbxassetid://80966158840089"] = "R",
	["rbxassetid://115416894165573"] = "One",
	["rbxassetid://91471231368645"] = "Right",
	["rbxassetid://114599863405615"] = "M",
	["rbxassetid://125164090215512"] = "S",
	["rbxassetid://78963800528156"] = "U",
	["rbxassetid://94696199282401"] = "Backspace",
	["rbxassetid://97142677621868"] = "Eight",
	["rbxassetid://91918700897573"] = "Seven",
	["rbxassetid://139241682501673"] = "MouseLeftButton",
	["rbxassetid://138197215401985"] = "R",
	["rbxassetid://77623295463078"] = "H",
	["rbxassetid://88143811733942"] = "W",
	["rbxassetid://94423893574799"] = "Semicolon",
	["rbxassetid://85918269651235"] = "RightShift",
	["rbxassetid://134576521694894"] = "Escape",
	["rbxassetid://104550025350648"] = "RightBracket",
	["rbxassetid://91169200639336"] = "MouseRightButton",
	["rbxassetid://128602121339347"] = "L",
	["rbxassetid://112705697052895"] = "Quote",
	["rbxassetid://74661262421333"] = "Right",
	["rbxassetid://95974057320489"] = "MouseMiddleButton",
	["rbxassetid://83681913510182"] = "F",
	["rbxassetid://86421726145705"] = "O",
	["rbxassetid://84613979245106"] = "Period",
	["rbxassetid://106886604825861"] = "LeftBracket",
	["rbxassetid://79218337335602"] = "Z",
	["rbxassetid://95075536667694"] = "Semicolon",
	["rbxassetid://128752908798496"] = "LeftControl",
	["rbxassetid://128940969777614"] = "Backspace",
	["rbxassetid://134565645380672"] = "S",
	["rbxassetid://123246874130197"] = "Slash",
	["rbxassetid://77313799643884"] = "Down",
	["rbxassetid://138433132203807"] = "P",
	["rbxassetid://116104736435064"] = "Nine",
	["rbxassetid://116965407895701"] = "O",
	["rbxassetid://136543253392020"] = "Up",
	["rbxassetid://82730120866630"] = "Left",
	["rbxassetid://106003416234413"] = "MouseRightButton",
	["rbxassetid://91941670549554"] = "Five",
	["rbxassetid://91700639605543"] = "Y",
	["rbxassetid://136947297277727"] = "W",
}

local function labelS1(laneNum, label, cons)
	local textL = label:WaitForChild("Text", 10)
	if not textL then return end

	kbVals[laneNum] = kbVals[laneNum] or { }
	local myIdx = #kbVals[laneNum] + 1

	if textL.Text:gsub("\n\r\f\t \0", "") ~= "" then
		kbVals[laneNum][myIdx] = textL.Text
	end

	cons[#cons + 1] = textL:GetPropertyChangedSignal("Text"):Connect(function()
		if textL.TextTransparency >= 0.95 or textL.Text:gsub("\n\r\f\t \0", "") == "" then return end

		kbVals[laneNum][myIdx] = textL.Text
		refreshKbs()
	end)

	refreshKbs()
end

local function labelS2(laneNum, label, cons)
	local image = label:WaitForChild("Image", 10)
	if not image then return end

	kbVals[laneNum] = kbVals[laneNum] or { }
	local myIdx = #kbVals[laneNum] + 1

	if keybindConversionTable[image.Image] then
		kbVals[laneNum][myIdx] = keybindConversionTable[image.Image]
	end

	cons[#cons + 1] = image:GetPropertyChangedSignal("Image"):Connect(function()
		if image.ImageTransparency >= 0.95 or not keybindConversionTable[image.Image] then return end

		kbVals[laneNum][myIdx] = keybindConversionTable[image.Image]
		refreshKbs()
	end)

	refreshKbs()
end

local function labelAdded(laneNum, label, cons)
	spawn(labelS1, laneNum, label, cons)
	spawn(labelS2, laneNum, label, cons)
end

local function onLane(lane, data, sharedData, side)
	local laneNum = tonumber(lane.Name:sub(5))
	if not laneNum then return end

	data.LanesCount = max(data.LanesCount, laneNum)

	local Notes = { }
	local receptor = lane:WaitForChild("Receptor")

	local myData = {
		ScrollSpeed = 0,
		ScrollSpeedBuffer = { },
		LaneIndex = laneNum,
		Lane = lane,
		Notes = Notes,
		BadNotes = { },
		IsDownScroll = true,
		Receptor = receptor
	}

	data.Lanes[laneNum] = myData
	local notes = lane:WaitForChild("Notes")

	if not sharedData.Working then return end

	for i, v in notes:GetChildren() do
		spawn(onNote, v, myData, sharedData, false, side)
	end

	if #Notes > 0 then
		myData.IsDownScroll = isDownS(myData)
		sortLane(myData)
	end

	local cons = { }
	cons[#cons + 1] = notes.ChildAdded:Connect(function(v)
		onNote(v, myData, sharedData, true, side)
	end)

	local labels = lane:WaitForChild("Labels", 9e9)
	for i, v in labels:GetChildren() do
		spawn(labelAdded, laneNum, v, cons)
	end

	cons[#cons + 1] = labels.ChildAdded:Connect(function(v)
		spawn(labelAdded, laneNum, v, cons)
	end)

	delay(0.1, refreshKbs)

	sharedData.StoppedWorking:Wait()
	for i, v in cons do
		v:Disconnect()
	end
end

local function onField(field, myData, sharedData, side)
	local lanes = field:WaitForChild("Inner")
	if not sharedData.Working then return end

	for i, v in lanes:GetChildren() do
		spawn(onLane, v, myData, sharedData, side)
	end
end
local renderDelta = 0
local fps = 0
local estFps = 0
local fpsBuffer = { }

local rs = game:GetService("RunService")
local re = rs.RenderStepped

local ticks = 0
local lastPerf = notesperf

local alwaysSV = true
local modChart = false
local isSV = false
local doSV = false

local function tonum(n)
	return tonumber(n) or n == true and 1 or 0
end

local ho = settings.HitOffset
local psick = tonum(settings.PerfectSick)
local hdv = settings.HoldDuration.Value
local hdr = settings.HoldDuration.Random
local ap = settings.AutoPlay

spawn(function()
	while true do
		local start = tick()
		re:Wait()
		renderDelta = tick() - start

		ticks += 1

		fps = 1 / renderDelta

		estFps = append(fpsBuffer, fps, fps)
		settings.FPS = estFps

		local newChances = clone(settings.Chances)
		local onlySick = false

		for i, v in newChances do
			if v <= 0 then
				newChances[i] = nil
			elseif i ~= "Sick" then
				onlySick = false
			end
		end

		if onlySick then
			newChances.Sick = nil
		end

		mode = keypress and keyrelease and settings.PressKeyMode
		fireLane = mode and _keyPressLane or _fireLane

		sve = settings.SVEnabled
		doSV = (isSV or alwaysSV) and sve
		ch = newChances
		ho = bridge and bridge[26] / 1000 or settings.HitOffset
		spr = settings.Spray
		notesperf = settings.Performance.Notes
		psick = tonum(settings.PerfectSick)
		hdv = settings.HoldDuration.Value
		hdr = settings.HoldDuration.Random
		ap = settings.AutoPlay
		rng = random()

		kpsK, kpsG = settings.KPS.PerKey, settings.KPS.Global
		if kpsK == 0 then kpsK = inf end
		if kpsG == 0 then kpsG = inf end
	end
end)

local function isBehind(data, x, y)
	local is = x.Y > y.Y
	if data.IsDownScroll then
		is = not is
	end

	return is
end

for i, v in offsets do
	offsets[i] = v - offsetOffset
end

local sickOffset  = offsets.Sick
local sickOffset2 = offsets.Sick / 2
local badOffset   = offsets.Bad
local missOffset  = offsets.Miss
local missOffset2 = offsets.Miss * 2
local SVD = 0

local function lerp(a, b, c)
	return (a + (b - a) * c)
end

local canHit; canHit = function(note, data, far)
	local x = UDimToVector2(data.Receptor.Position) + v2(useX and 0.5 or 0, 0.5, 0)
	local y = UDimToVector2(note.Note.Position)

	local dist = getDistance(x, y) / data.ScrollSpeed
	local behind = isBehind(data, x, y)

	dist -= ho / lerp(1, 1.08, abs(ho))

	if dist < 0 then
		dist = -dist
		behind = not behind
	end

	if note.IsBad then
		return dist, behind
	else
		if far then
			return dist <= missOffset2
		else
			local rolled = note.Rolled
			local sick = rolled == "Sick"

			if doSV or modChart then
				if behind and sick then
					return true, true, dist, false, 0
				end

				if (modChart or sick) and not doSV then
					return rolled ~= "Miss" and (sick and dist <= sickOffset2 or dist <= note.HitDistance / (doSV and 1.5 or 1)), false, dist, sick, modChart and 0.25 or 0
				else
					return false, false, dist, false, 0
				end
			else
				if behind then
					return dist <= badOffset, true, dist, dist <= sickOffset, 0
				end

				return rolled ~= "Miss" and (sick and sve and SVD ~= 0 and dist <= note.HitDistance / ((SVD + 1.25) / 2) or (not sve or SVD == 0) and dist <= note.HitDistance), false, dist, sick, 0
			end
		end
	end
end

local longNoteIndex
local function calc(v, data)
	return abs(v.Size.Y.Scale / data.ScrollSpeed) + (doSV and 0.25 or 0.075)
end

local function raceEvents(events, timeout)
	timeout = timeout or 1

	local last = tick()
	local cons = { }
	local winner

	for i, v in events do
		cons[#cons + 1] = v:Once(function()
			winner = i

			for idx, val in cons do
				val:Disconnect()
			end
		end)
	end

	repeat wait() until winner or tick() - last > timeout

	winner = winner or 0
	for idx, val in cons do
		val:Disconnect()
	end

	return winner
end

local one = UDim2.fromScale(1, 1)
local playLane

local function hitNote(note, data, dist, sick)
	local Note = note.Note
	local isBehind = Note.Position.Y.Scale < data.Receptor.Position.Y.Scale + 0.5
	if data.IsDownScroll then
		isBehind = not isBehind
	end

	if sick and psick and psick > 0 then
		local t = isBehind and (psick <= 1 and 0 or (sickOffset - dist) * (psick - 1) - (0.001 - lastOffset)) or (psick <= 1 and (dist * psick) + (lastOffset / 1.5) or (dist + (sickOffset * (psick - 1)) - (0.001 + (lastOffset * 2))))
		if t > 0 then
			wait(t)
		end
	end

	if note.Hit then return end
	note.Hit = true

	local time = hdv
	if hdr > 0 then
		time = max(time + (((rng * 1.25) - 0.25) * hdr), 0)
	end

	local holdTime = 0
	local children = Note:GetChildren()
	if not longNoteIndex then
		for i, v in children do
			if v and v.Size ~= one then
				holdTime = calc(v, data)
				longNoteIndex = i
				break
			end
		end
	else
		local v = children[longNoteIndex]
		if v and v.Size ~= one then
			holdTime = calc(v, data)
		end
	end

	time += holdTime

	while true do
		if not Note.Parent then return end

		local s = tryHitLane(data.LaneIndex, time, holdTime == 0)
		if s then break end

		wait()
	end

	raceEvents({ Note:GetPropertyChangedSignal("Parent"), Note:GetPropertyChangedSignal("Position") }, 0)

	if note.Parent then
		local notes = data.Notes
		if not find(notes, note) then
			notes[#notes + 1] = note

			sortLane(data)
			playLane(data)
		end

		note.Hit = false
	end
end

function playLane(lane)
	local notes = lane.Notes
	local toRemove = { }
	for i = 1, #notes do
		local note = notes[i]
		local hit, far, dist, sick = canHit(note, lane)
		if hit then
			toRemove[#toRemove + 1] = i
			defer(hitNote, note, lane, dist, sick)
		else
			break
		end
	end

	for i = #toRemove, 1, -1 do
		remove(notes, toRemove[i])
	end
end

local finishes = 0
local fe = event.new()
local modChartDetectBuffer = 0
local function mcdf()
	local mySongId = songId
	modChartDetectBuffer += 1

	wait(30 / rate)

	if songId == mySongId then
		modChartDetectBuffer -= 1
	end
end

local function processLane(lane, sharedData, doAutoPlay)
	local note = lane.Notes[1]
	if not note then
		re:Wait()

		finishes += 1
		fe:Fire()

		return
	end

	local receptor = lane.Receptor

	local noteStart, receptorStart = UDimToVector2(note.Note.Position), UDimToVector2(receptor.Position)
	local start = tick()

	re:Wait()

	local took = tick() - start
	local receptorEnd = UDimToVector2(receptor.Position)
	local receptorTravel = receptorEnd - receptorStart
	if not modChart and receptorTravel.Magnitude > 0.001 then
		spawn(mcdf)
		if modChartDetectBuffer > estFps * 10 then
			modChart = true
			display.IsModChart = true
		end
	end

	if modChart then
		local isDown = isDownS(lane)
		if isDown ~= lane.IsDownScroll then
			lane.IsDownScroll = isDown
			noteStart, receptorStart = v2(-(noteStart.X - 0.5) + 0.5, -(noteStart.Y - 0.5) + 0.5, 0), v2(-receptorStart.X, -receptorStart.Y, 0)
			receptorTravel = receptorEnd - receptorStart

			sortLane(lane)
		end
	end

	local rawSpeed = getDistance(noteStart, UDimToVector2(note.Note.Position) - receptorTravel) / took
	lane.ScrollSpeed = append(lane.ScrollSpeedBuffer, rawSpeed, estFps / (doSV and 5 or 2))
	globalScrollSpeed = append(globalScrollSpeedBuffer, rawSpeed, inf)

	if ap and doAutoPlay then
		playLane(lane)
	end

	finishes += 1
	fe:Fire()
end

local function SVDTC(first)
	local mySongId = songId

	SVD += 1

	isSV = SVD >= 4
	display.IsSV = display.IsSV or isSV

	wait((first and 50 or 30) / rate)

	if songId == mySongId then
		SVD -= 1
		display.IsSV = isSV
	end
end

spawn(function()
	while true do
		repeat wait(0.1) until settings.Playing

		local lastGlobal = globalScrollSpeed
		local first = true
		while wait(0.15) and re:Wait() and settings.Playing and not (bridge and bridge[5] and settings.UseFramework) do
			local jump = globalScrollSpeed / lastGlobal
			lastGlobal = globalScrollSpeed
			globalScrollSpeedBuffer = { }

			if abs(1 - jump) > 0.1 / lerp(rate, 1, 0.67) and rendered / lastGlobal < 175 * rate then
				spawn(SVDTC, first)
				first = false
			end
		end
	end
end)

local function statsAdded(stats, cons)
	if stats:FindFirstChild("Title") then return end

	local row = stats:WaitForChild("Combo"):Clone()
	local rows = { }
	local totalRows = 0

	local function addRow(name, isFirst)
		local safeName = name:gsub(" ", "")
		local row = row:Clone()
		row.Name = safeName
		row.LayoutOrder = isFirst and -999 or 999 + totalRows
		row.Parent = stats

		totalRows += 1

		local label = row.Label
		label.Text = name .. ": null"

		local fn = function(_, value, prefix)
			row.Visible = true
			if typeof(value) == "string" then
				label.Text = value
			elseif tonumber(value) then
				label.Text = name .. ": " .. (prefix or "") .. value
			else
				row.Visible = false
			end
		end

		rows[safeName] = fn
		return fn
	end

	addRow("Title", true)
	addRow("Total Notes")
	addRow("Rendered")
	addRow("Autoplay KPS")
	addRow("FPS")

	cons[#cons + 1] = re:Connect(function()
		local hs = settings.MoreStats
		if hs then
			rows:Title(typeof(hs) == "string" and hs or false)
			rows:Rendered(display.NotesRendered == display.NotesVisible and display.NotesRendered or "Rendered: " .. display.NotesVisible .. " (" .. display.NotesRendered .. ")")
			rows:TotalNotes(total)
			rows:AutoplayKPS(KPS)
			rows:FPS("FPS: <font color=\"#" .. (estFps < 60 and c3n(1):Lerp(c3n(0, 1), estFps / 60) or estFps < 120 and c3n(0, 1):Lerp(c3n(1, 0, 1), (estFps - 60) / 60) or estFps < 240 and c3n(1, 0, 1):Lerp(c3n(0.33, 0, 1), (estFps - 120) / 120) or c3n(0.6, 0.2, 1)):ToHex() .. "\">" .. ("%.1f"):format(estFps) .. "</font>")
		else
			for i, v in rows do
				rows[i](nil, false)
			end
		end
	end)
end

local function set3d(enabled)
	rs:Set3dRenderingEnabled(enabled)
end

local gui = Instance.new("ScreenGui", pgui)
gui.Name = "Black"
gui.DisplayOrder = -999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ResetOnSpawn = false

local black = Instance.new("Frame", gui)
black.BackgroundColor3 = c3n()
black.Size = UDim2.fromScale(2, 2)
black.Position = UDim2.fromScale(0.5, 0.5)
black.AnchorPoint = Vector2.new(0.5, 0.5)
black.ZIndex = -999
black.Visible = false

local function resetState(sharedData)
	songId += 1

	modChartDetectBuffer = 0
	globalScrollSpeed = 0
	SVD = 0
	isSV = false
	modChart = false
	total = 0
	kbs = { }
	kbVals = { }

	for _, lane in display.Lanes do
		for i in lane do
			lane[i] = 0
		end
	end

	display.TotalNotes = 0
	display.NotesRendered = 0
	display.NotesVisible = 0
	display.IsModChart = false
	display.IsSV = false

	set3d(true)
	black.Visible = false
end

local can3d = pcall(set3d, true)
songStarted:Connect(function(sharedData)
	resetState(sharedData)
	settings.Playing = true

	local cons = { }
	local hud = sharedData.Window.Game:WaitForChild("HUD")
	if hud:FindFirstChild("Stats") then
		spawn(statsAdded, hud.Stats, cons)
	end

	local sideSet = false
	cons[#cons + 1] = hud.ChildAdded:Connect(function(child)
		if child.Name == "Stats" then
			statsAdded(child, cons)
		elseif child.Name == "Scores" then
			while not sideSet do
				local me = child:FindFirstChild(plr.Name, true)
				if not me then
					wait(0.1)
				else
					side = me.Parent.Name
					sideSet = true
					break
				end
			end
		elseif child.Name == "Healthbar" then
			while not sideSet do
				local me = child:FindFirstChild(plr.Name, true)
				if not me then
					wait(0.1)
				else
					side = me.Parent.Name:gsub("Icons", "")
					sideSet = true
					break
				end
			end
		end
	end)

	spawn(function()
		wait(5)
		sideSet = true
	end)

	local working = true
	songStopped:Once(function()
		working = false
		for i, v in cons do
			v:Disconnect()
		end
	end)

	local indicators = { }
	for i, v in hud:GetChildren() do
		if v.Name == "Indicator" then
			indicators[#indicators + 1] = v
		end
	end

	cons[#cons + 1] = hud.ChildAdded:Connect(function(child)
		if child.Name == "Indicator" then
			indicators[#indicators + 1] = child
		end
	end)

	while wait(0.1) and working do
		local gauge = hud:FindFirstChild("AccuracyGauge")
		if gauge then
			if can3d then
				set3d(not sperf.Disable3D)
				black.Visible = sperf.Disable3D
			end

			hud.Visible = sperf.UI < 3
			hud.AccuracyGauge.Visible = sperf.UI < 1

			for i, v in indicators do
				v.Parent = sperf.UI < 2 and hud or nil
			end
		end
	end

	for i, v in indicators do
		v:Destroy()
	end

	set3d(true)
	black.Visible = false
end)

songStopped:Connect(function(a)
	settings.Playing = false
	a.Working = false

	resetState(a)
	settings.Core = nil
end)

local function onWindow(window)
	local fields = window.Game.Fields

	local sharedData = {
		Fields = {
			Left = {
				LanesCount = 0,
				Lanes = { },
			},
			Right = {
				LanesCount = 0,
				Lanes = { }
			},
		},

		MyBlackNotes = 0,
		EnemyBlackNotes = 0,
		MyNotes = 0,
		EnemyNotes = 0,

		Notes = 0,

		Working = true,
		StoppedWorking = event.new(),
		Window = window
	}

	songStarted:Fire(sharedData)
	sharedData.StoppedWorking:Once(function()
		songStopped:Fire(sharedData)
	end)

	for i, v in sharedData.Fields do
		local s, obj = pcall(waitForChildError, fields, i)
		if not s then
			sharedData.StoppedWorking:Fire()
			return
		else
			spawn(onField, obj, sharedData.Fields[i], sharedData, i)
		end
	end

	while window.Parent do
		if bridge and bridge[5] and bridge[6] and settings.UseFramework then
			wait(1 / 30)
			continue
		end

		local needsFlush = false
		if bridge and bridge[25] then
			bridge[25] = false

			globalScrollSpeed = 0
			globalScrollSpeedBuffer = { }
			needsFlush = true

			for _, field in sharedData.Fields do
				for _, lane in field.Lanes do
					lane.ScrollSpeed = 0
					lane.ScorllSpeedBuffer = { }
				end
			end
		end

		local myField = sharedData.Fields[side]
		local oppositeField = sharedData.Fields[side == "Left" and "Right" or "Left"]

		local mineHasNotes = not settings.CopyEnemyNotes
		if not mineHasNotes then		
			for _, lane in myField.Lanes do
				for _, note in lane.Notes do
					if canHit(note, lane, true) then
						mineHasNotes = true
						break
					end
				end

				if mineHasNotes then
					break
				end
			end
		end

		local targetField = mineHasNotes and myField or oppositeField

		finishes = 0
		local need = 0

		for i, v in myField.Lanes do
			need += 1
			spawn(processLane, v, sharedData, myField == targetField)
		end

		for i, v in oppositeField.Lanes do
			need += 1
			spawn(processLane, v, sharedData, oppositeField == targetField)
		end

		if needsFlush then
			for i, v in renderQueue do
				flushRenderQueue(v, i)
			end
		end

		while finishes ~= need do
			fe:Wait()
		end
	end

	sharedData.StoppedWorking:Fire()
end

local function vf(ch)
	if ch.ClassName == "InputContext" then
		hookInputs(ch)
	elseif ch.Name == "Window" and ch:WaitForChild("Game", 1) and ch.Game:WaitForChild("Fields", 1) then
		onWindow(ch)
	end
end

pgui.ChildAdded:Connect(vf)
for i, v in pgui:GetChildren() do
	spawn(vf, v)
end

global[key] = settings
re:Wait()

return settings
