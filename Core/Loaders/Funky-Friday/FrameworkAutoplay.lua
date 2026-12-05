local r = (getfenv().getrenv or getfenv)()
local isFallbackG = false

if not r then
	isFallbackG = true
	r = getfenv() or { }
end

local g = r._G
if not g then
	isFallbackG = true
	g = r.shared or _G or shared or { }
end

if g.__AutoPlayerLoaded then return end
g.__AutoPlayerLoaded = true

local bridgeKey = ...
local bridge

local isValidKey = type(bridgeKey) == "string" or type(bridgeKey) == "number"
if isValidKey then
	local GITHUB = "https://raw.githubusercontent.com/Its-Kawi/"
	local util = (getfenv().getgenv or function() return _G end)().QKUtil or (function() local url = GITHUB .. "Utilities/refs/heads/main/Utility/Main.lua" local rf, IF = getfenv().readfile or getfenv().read_file, getfenv().isfile or getfenv().is_file return loadstring(rf and IF and IF("QUtil/Utility.lua") and rf("QUtil/Utility.lua") or getfenv().request and getfenv().request({ Url = url, Method = "GET" }).Body or game:HttpGet(url))() end)()

	bridge = util:ActorBridge().new(bridgeKey):AwaitSyncedTable()
end

bridge = bridge or { }

local MAX_LANES = 16

local defaults = {
	[0] = false,				-- [POST] Failed
	[1] = false,				-- [POST] Ready
	[2] = false,				-- [BOTH] Connection test
	[3] = { },					-- [POST] KPS per lane
	[4] = 0,					-- [POST] KPS
	[5] = false,				-- [POST] Playing

	[6] = true,					-- [READ] Auto play
	[7] = false,				-- [READ] Copy enemy notes
	[8] = false,				-- [READ] KeyPress mode
	[9] = { },					-- [READ] Keycodes
	[10] = 0,					-- [READ] KPS limit per lane
	[11] = 0,					-- [READ] KPS limit
	[12] = 0.05,				-- [READ] Holding time
	[13] = 0,					-- [READ] Random holding time
	[14] = false,				-- [READ] Spray
	[15] = 0,					-- [READ] Perfect Sick
	[16] = { 100, 0, 0, 0, 0 },	-- [READ] Chances
	[17] = 0.05,				-- [READ] Unfair range
	[18] = false,				-- [READ] Score generator
	[19] = false,				-- [READ] Force fair ratings
	[20] = false,				-- [READ] Perfect timings value
	[21] = false,				-- [READ] Maximum score per hit
	[22] = false,				-- [READ] Never miss
	[23] = true,				-- [READ] Use Framework
	
	[24] = false,				-- [POST] Is SV
	[25] = false,				-- [BOTH] Scroll speed changed
	[26] = 0,					-- [POST] Hitbox Offset
}

for i, v in defaults do
	if type(bridge[i]) ~= type(v) then
		bridge[i] = v
	end
end

for i = 1, MAX_LANES do
	if bridge[9][i] == nil then
		bridge[9][i] = 0x41
	end

	if bridge[3][i] == nil then
		bridge[3][i] = 0
	end
end

bridge[3] = bridge[3] -- fire an update signal

local run = game:GetService("RunService")
local uis = game:GetService("UserInputService")
local gui = game:GetService("GuiService")

local wait = task.wait
local spawn = task.spawn
local clock = os.clock
local random = math.random
local max = math.max
local min = math.min
local abs = math.abs
local tonumber = tonumber
local type = type
local next = next
local sort = table.sort
local lower = string.lower
local create = table.create

local keypress = r.keypress or r.key_press
local keyrelease = r.keyrelease or r.key_release
local isrbxactive = r.isrbxactive or r.is_rbx_active

local menuOpen = gui.MenuIsOpen
local textFocused = uis:GetFocusedTextBox() ~= nil
local windowFocused = true
if isrbxactive then
	windowFocused = isrbxactive()
end

uis.WindowFocused:Connect(function()
	windowFocused = true
end)

uis.WindowFocusReleased:Connect(function()
	windowFocused = false
end)

uis.TextBoxFocused:Connect(function()
	textFocused = true
end)

uis.TextBoxFocusReleased:Connect(function()
	textFocused = false
end)

gui.MenuOpened:Connect(function()
	menuOpen = true
end)

gui.MenuClosed:Connect(function()
	menuOpen = false
end)

local framework
local getgc = getfenv().getgc
if not isFallbackG then
	framework = g.Client

	while not framework do
		wait()
		framework = g.Client
	end
elseif getgc then
	local getmetatable = getmetatable
	while not framework do
		for i, v in getgc(true) do
			if typeof(v) == "table" and not getmetatable(v) and v.IsClient == true and typeof(v.VSRG) == "table" then
				framework = v
				break
			end
		end

		if not framework then
			wait(1)
		end
	end
else
	bridge[0] = true
	return
end

local handler = framework.VSRG and framework.VSRG.GameHandler
local settings = framework.SettingsHandler and framework.SettingsHandler.Settings
local defaultScores = framework.Configs and framework.Configs.VSRG and framework.Configs.VSRG.Scores and framework.Configs.VSRG.Scores.Default

while not handler or not defaultScores do
	wait()
	handler = framework.VSRG and framework.VSRG.GameHandler
	settings = framework.SettingsHandler and framework.SettingsHandler.Settings
	defaultScores = framework.Configs and framework.Configs.VSRG and framework.Configs.VSRG.Scores and framework.Configs.VSRG.Scores.Default
end

local scoreCalc = framework.EventAction:Bind("ScoreCalculated")
local null = { }
local scoreCalcOriginals = { }
local insert = table.insert
local pack = table.pack
local unpack = unpack

local ignored = {
	mechanic = true,
	death = true,
	poison = true,
	["pea note"] = true,
}

local windows = {
	{ -0.025, 0.045 },
	{ 0.055, 0.09 },
	{ 0.105, 0.14 },
	{ 0.155, 0.19 },
}

local fixedWindows = { 0.04999, 0.09999, 0.14999, 0.19999 }
local defaultsWeights = { 100, 0, 0, 0, 0 }

local function num(v, d)
	return tonumber(v) or d
end

local current = bridge[16]
local function makeRoller()
	local weights = { }
	local total = 0

	local function refresh()
		local changed = false
		local sum = 0

		for i = 1, 5 do
			local weight = max(0, num(current[i], 0))
			if weight ~= weights[i] then
				changed = true
				weights[i] = weight
			end

			sum += weight
		end

		if changed then
			total = sum
		end
	end

	refresh()
	return function()
		refresh()

		if total <= 0 then
			return 1
		end

		local roll = random() * total
		local sum = 0

		for i = 1, 5 do
			sum += weights[i]
			if roll <= sum then
				return i
			end
		end

		return 1
	end
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function tonum(n)
	return tonumber(n) or n == true and 1 or 0
end

local kps = 0
local function getWindow(rating, hookedMode, b)
	if rating == 5 then
		return 0
	end

	local myWindow
	if not bridge[14] then
		myWindow = fixedWindows[rating]
	elseif bridge[11] == 0 then
		local window = windows[rating]
		myWindow = hookedMode and lerp(window[1], window[2], (rating == 1 and 0.951 or 1) - ((random() ^ 2 * (kps / 25)) % 1)) or lerp(window[1], window[2], (rating == 1 and 0.925 or 1) - (random() ^ 2 / (1 + (kps / 25))))
	else
		local window = windows[rating]
		myWindow = lerp(window[1], window[2], ((random() ^ 2) / 1.35 + (kps / bridge[11]) / 1.4) / 1.455) * (hookedMode and rating == 1 and -1 or 1)
	end

	local psick = tonum(bridge[15])
	if rating == 1 and psick and psick > 0 then
		local rng = hookedMode and 1 or (1 - (random() ^ 5) / 2) ^ 0.25
		local recalc = psick <= 1 and lerp(fixedWindows[rating], 0, psick * rng) or lerp(0, -0.45, (psick - 1) * rng)

		if recalc < myWindow then
			myWindow = recalc
		end
	end

	return myWindow
end

local function gainScore(amount, myField, rolled)
	for _, v in scoreCalcOriginals do
		spawn(v, myField, null, defaultScores[1], amount, getWindow(rolled or 1, true) * 1000, 100)
	end
end

local defaultRoller = makeRoller()
local function argHook(args)
	if not bridge[23] then
		return unpack(args, 1, args.n)
	end
	
	local rolled = defaultRoller()
	
	local b20 = bridge[20]
	local b21 = bridge[21]
	
	if bridge[19] then
		args[3] = defaultScores[rolled]
		b21 = b21 or rolled == 1
		
		if not b20 and abs(args[5]) > fixedWindows[rolled] * 1000 then
			b20 = true
		end
	end

	if b20 then
		args[5] = tonumber(b20) or rolled ~= 5 and getWindow(rolled, bridge[6]) * 1000 or 300
		args[6] = rolled ~= 5 and 100 * (rolled / (rolled ^ 1.25)) or 0
	end

	if b21 then
		args[4] = 5000
	end

	if bridge[22] and args[3].Name == "Miss" then
		args[3] = defaultScores[1]
		args[4] = 5000
		args[5] = getWindow(1, bridge[6]) * 1000
		args[6] = 100
	end

	return unpack(args, 1, args.n)
end

local hooked = setmetatable({ }, {
	__mode = "k"
})

local function hookConnection(connection)
	if hooked[connection] then
		return
	end

	local original = connection._fn
	if type(original) ~= "function" then
		return
	end

	hooked[connection] = true
	insert(scoreCalcOriginals, original)

	connection._fn = function(...)
		return original(argHook(pack(...)))
	end
end

local originalConnect = scoreCalc.Connect
local connection = scoreCalc._handlerListHead

while connection do
	hookConnection(connection)
	connection = connection._next
end

scoreCalc.Connect = function(self, callback)
	local connection = originalConnect(self, callback)
	hookConnection(connection)

	return connection
end

local function getGameData(field, game)
	local games = handler.Games
	if not games then
		return nil
	end

	local fallback
	for _, data in games do
		if type(data) == "table" and data.Notes then
			if data.Field == field or data.Game == game then
				return data
			end

			fallback = fallback or data
		end
	end

	return fallback
end

local function newQueue()
	return { { }, 1, 0 }
end

local function queueSize(q)
	return q[3] - q[2] + 1
end

local function prune(q, now)
	local data = q[1]
	local first = q[2]
	local last = q[3]

	while first <= last and now - data[first] >= 1 do
		data[first] = nil
		first += 1
	end

	if first > last then
		q[2] = 1
		q[3] = 0
	elseif first > 128 then
		local count = 0
		for i = first, last do
			count += 1
			data[count] = data[i]
		end

		for i = count + 1, last do
			data[i] = nil
		end

		q[2] = 1
		q[3] = count
	else
		q[2] = first
	end
end

local globalHits = newQueue()
local laneHits = { }
for lane = 1, MAX_LANES do
	laneHits[lane] = newQueue()
end

local function updateRate(lane, laneLimit, globalLimit)
	local globalCount = queueSize(globalHits)
	local laneCount = queueSize(laneHits[lane])
	return not (laneLimit > 0 and laneCount >= laneLimit) and not (globalLimit > 0 and globalCount >= globalLimit)
end

local function recordHit(lane, now)
	local gq = globalHits
	gq[3] += 1
	gq[1][gq[3]] = now

	local q = laneHits[lane]
	q[3] += 1
	q[1][q[3]] = now

	kps = queueSize(gq)

	bridge[4] = kps
	bridge[3][lane] = queueSize(q)
	bridge[3] = bridge[3] -- fire an update signal
end

local function refreshRate(now, lanes)
	prune(globalHits, now)

	kps = queueSize(globalHits)
	bridge[4] = kps

	for lane = 1, lanes do
		local q = laneHits[lane]
		prune(q, now)
		bridge[3][lane] = queueSize(q)
	end

	bridge[3] = bridge[3] -- fire an update signal
end

local function hitLane(f, lane, state, when)
	f:HitLane(lane, state, when or clock())
end

local laneModes = { }
local laneKeys = { }
local laneKeyCache = { }
local laneStates = { }

local function pressHitMode(f, lane, now)
	hitLane(f, lane, true, now)
	laneModes[lane] = 2
end

local function pressKeyMode(f, lane, now)
	local key = laneKeyCache[lane]
	if key == nil or key == 0 then
		pressHitMode(f, lane, now)
		return
	end

	keypress(key)
	laneModes[lane] = 1
	laneKeys[lane] = key
end

local activePress = pressHitMode

local function refreshInputDispatch()
	local keyMode = bridge[8] == true
		and type(keypress) == "function"
		and type(keyrelease) == "function"
		and not menuOpen
		and not textFocused
		and windowFocused

	local bindings = bridge[9]
	for lane = 1, MAX_LANES do
		laneKeyCache[lane] = bindings[lane]
	end

	activePress = keyMode and pressKeyMode or pressHitMode
end

local function releaseLane(f, lane, now)
	local mode = laneModes[lane]
	if mode == 1 then
		keyrelease(laneKeys[lane])
	elseif mode == 2 then
		hitLane(f, lane, false, now)
	end

	laneModes[lane] = nil
	laneKeys[lane] = nil
end

local function releaseAll(f, lanes)
	local now = clock()
	for lane = 1, lanes do
		if laneStates[lane] then
			hitLane(f, lane, false, now)
			laneStates[lane] = false
			laneModes[lane] = nil
			laneKeys[lane] = nil
		end
	end
end

local function lessNote(a, b)
	if a[1] == b[1] then
		return a[2] < b[2]
	end
	return a[1] < b[1]
end

local lastConnection
local activeField

local floor = math.floor
local function startGame(gameExpected)
	if lastConnection then
		releaseAll(activeField, MAX_LANES)
		lastConnection:Disconnect()
		lastConnection = nil
	end

	local f = handler.Field
	if not f or f.Game ~= gameExpected then
		return
	end

	local game = f.Game

	local notes = { }
	local pending = { }
	local seen = { }
	local roller = makeRoller()
	local configs
	local ignoredTypes = { }

	local function isIgnoredType(noteType)
		local key = noteType
		local cached = ignoredTypes[key or false]
		if cached ~= nil then
			return cached
		end

		local numericType = tonumber(noteType)
		local bad = numericType ~= nil and numericType >= 18 and numericType <= 30

		if not bad then
			local noteData = configs and configs[tostring(noteType)]
			local noteName = lower(tostring(noteData and (noteData.Name or noteData.Type) or ""))
			local typeName = lower(tostring(noteData and noteData.Type or ""))
			bad = ignored[noteName] == true or ignored[typeName] == true
		end

		ignoredTypes[key or false] = bad
		return bad
	end

	local function addNote(note)
		if seen[note] then
			return
		end

		local time = tonumber(note.Time)
		if time == nil then
			return
		end

		local field = note.Field
		local side = f.Team
		if field == nil or side == nil then
			return
		end

		if note.Variant then
			seen[note] = true
			return
		end

		local copyEnemy = bridge[7] == true
		local mine = field == side or field == "All"
		local enemy = copyEnemy and field ~= side and field ~= "All"
		if not (mine or enemy) or isIgnoredType(note.Type) then
			seen[note] = true
			return
		end

		local lane = tonumber(note.Direction or note.RawDirection)
		if lane == nil or lane < 1 or lane > MAX_LANES or lane % 1 ~= 0 then
			return
		end

		seen[note] = true

		local rating = roller()
		local window = getWindow(rating, false)
		pending[#pending + 1] = {
			time,
			lane,
			max(0, num(note.Length, 0)),
			window,
			rating,
			note,
		}
	end

	local function scanNotes()
		local data = getGameData(f, game)
		if not data or not data.Notes then
			return
		end

		local newConfigs = data.NoteConfigs and data.NoteConfigs.NoteData
		if newConfigs ~= configs then
			configs = newConfigs
			ignoredTypes = { }
		end

		for _, note in data.Notes do
			addNote(note)
		end
	end

	scanNotes()
	sort(pending, lessNote)
	notes = pending
	pending = { }

	local total = #notes
	local index = 1
	local lanes = MAX_LANES

	laneStates = { }
	laneModes = { }
	laneKeys = { }
	globalHits = newQueue()
	laneHits = { }

	for lane = 1, MAX_LANES do
		laneStates[lane] = false
		laneHits[lane] = newQueue()
		bridge[3][lane] = 0
	end

	bridge[4] = 0
	activeField = f

	local ready = false
	
	local hitOffset = 0
	local connection = run.RenderStepped:Connect(function(delta)
		local songTime = num(game.TimePosition, 0)
		local rate = num(game.AdjustedPlayback or game.PlaybackSpeed, 1)
		if rate <= 0 then
			rate = 1
		end

		local now = clock()
		hitOffset = num(settings.HitboxOffset, 0)
		local laneLimit = max(0, num(bridge[10], 0))
		local globalLimit = max(0, num(bridge[11], 0))
		local hold = max(0, num(bridge[12], 0.1))
		local randomHold = max(0, num(bridge[13], 0))

		refreshInputDispatch()
		refreshRate(now, lanes)

		for lane = 1, lanes do
			local state = laneStates[lane]
			if state and now >= state then
				releaseLane(f, lane, now)
				laneStates[lane] = false
			end
		end

		if #pending > 0 then
			sort(pending, lessNote)

			local pendingCount = #pending
			local remaining = total - index + 1
			local merged = create(remaining + pendingCount)
			local out = 0
			local i = index
			local j = 1

			while i <= total and j <= pendingCount do
				out += 1
				local currentNote = notes[i]

				if lessNote(pending[j], currentNote) then
					merged[out] = pending[j]
					j += 1
				else
					merged[out] = currentNote
					i += 1
				end
			end

			while i <= total do
				out += 1
				merged[out] = notes[i]
				i += 1
			end

			while j <= pendingCount do
				out += 1
				merged[out] = pending[j]
				j += 1
			end

			notes = merged
			total = out
			index = 1
			pending = { }
		end

		if songTime <= 0.01 + abs(hitOffset) then return end

		local unfair = bridge[17]
		while index <= total do
			local note = notes[index]
			local lane = note[2]
			local rating = note[6]

			if rating == 5 then
				index += 1
			else
				local rawDistance = note[1] - songTime
				if rawDistance + hitOffset > note[4] * rate + (unfair / rate) then
					break
				end

				if not updateRate(lane, laneLimit, globalLimit) then
					break
				end

				local distance = rawDistance / rate
				local pressTime = unfair > 0 and now + distance - note[4] or now

				if laneStates[lane] then
					releaseLane(f, lane, pressTime)
					laneStates[lane] = false
				end

				ready = index >= 1
				
				if bridge[6] and type(bridge[2]) == "boolean" and bridge[23] then
					activePress(f, lane, pressTime)
					recordHit(lane, pressTime)

					local duration = max(0, note[3] + (hold * rate) + (randomHold > 0 and ((random() * 1.25) - 0.25) * randomHold * rate or 0)) / rate
					if duration < 0.001 then
						releaseLane(f, lane, pressTime)
						laneStates[lane] = false
					else
						laneStates[lane] = pressTime + duration
					end
				end

				index += 1
			end
		end
	end)

	lastConnection = connection

	spawn(function()
		bridge[5] = false
		
		while connection.Connected do
			scanNotes()
			wait(0.05)
		end

		bridge[5] = false
	end)
	
	spawn(function()
		local oldSS = settings.ScrollSpeed
		while connection.Connected do
			local ss = settings.ScrollSpeed

			bridge[5] = bridge[5] or ready
			bridge[24] = activeField and activeField.SVCharts and game and game.Metadata and game.Metadata.IsSV and true or false
			bridge[25] = bridge[25] or ss ~= oldSS
			bridge[26] = floor(hitOffset)

			oldSS = ss
			
			wait(0.2)
		end
	end)

	spawn(function()
		while connection.Connected do
			local b = bridge[18]
			b = b == true and 1 or tonumber(b) or 0
			
			if bridge[23] then
				for i = 1, tonumber(b) or 1 do
					gainScore(5000, activeField)
				end
			end

			wait(b and 0.01 or 0.2)
		end
	end)
end

local trackedGame
spawn(function()
	while true do
		local f = handler.Field
		local currentGame = f and f.Game

		if currentGame ~= trackedGame then
			if lastConnection then
				releaseAll(activeField, MAX_LANES)
				lastConnection:Disconnect()
				lastConnection = nil
				activeField = nil
			end

			trackedGame = currentGame
			if currentGame then
				spawn(startGame, currentGame)
			end
		end

		wait(0.05)
	end
end)

spawn(function()
	bridge[1] = true

	if not isValidKey then
		bridge[2] = true
		return
	end

	while bridge[2] ~= 1 do wait() end
	bridge[2] = 2
	while bridge[2] ~= 1 do wait() end
	bridge[2] = true
end)
