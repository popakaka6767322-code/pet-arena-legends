local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = require(ReplicatedStorage.Shared.Data)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Daily = require(ReplicatedStorage.Shared.Daily)
local Battle = require(ReplicatedStorage.Shared.Battle)
local Tower = require(ReplicatedStorage.Shared.Tower)
local Store = require(script.Store)
local World = require(script.World)

local BattleEvent = ReplicatedStorage.BattleEvent
local ProfileEvent = ReplicatedStorage.ProfileEvent

local TURN_SECONDS = 20
local AUTOSAVE_SECONDS = 120
local DAY_SECONDS = 24 * 60 * 60

local sessions = {} -- [Player] = { profile, saves, battle?, wild, spawn?, turn }
local pendingSaves = 0

-- Коллекция

local function sendProfile(player, session)
	local board = player:FindFirstChild("leaderstats") -- таблица игроков Roblox показывает эту папку сама
	if not board then
		board = Instance.new("Folder")
		board.Name = "leaderstats"
		for _, name in { "Башня", "Существа" } do
			local value = Instance.new("IntValue")
			value.Name = name
			value.Parent = board
		end
		board.Parent = player
	end
	board["Башня"].Value = session.profile.tower
	board["Существа"].Value = #session.profile.pets
	local first = Pets.find(session.profile, session.profile.team[1])
	Daily.refresh(session.profile, os.time() // DAY_SECONDS)
	player:SetAttribute("Companion", first and first.species) -- кто идёт рядом, видят все
	ProfileEvent:FireClient(player, session.profile, session.saves)
end

-- Короткое сообщение игроку поверх игры.
local function say(player, text: string)
	ProfileEvent:FireClient(player, nil, nil, text)
end

local function save(player, session)
	if session.saves then
		pendingSaves += 1
		Store.save(player.UserId, session.profile)
		pendingSaves -= 1
	end
end

local function join(player)
	local profile, saves = Store.load(player.UserId)
	if not profile then
		player:Kick("Не удалось загрузить ваших существ. Они целы, зайдите ещё раз через минуту.")
	elseif player.Parent then
		sessions[player] = { profile = profile, saves = saves, turn = 0 }
		sendProfile(player, sessions[player])
	end
end

local function leave(player)
	local session = sessions[player]
	sessions[player] = nil
	if session then
		save(player, session)
	end
end

ProfileEvent.OnServerEvent:Connect(function(player, kind, a, b)
	local session = sessions[player]
	if not session or session.battle then
		return
	end
	if kind == "starter" then
		Pets.chooseStarter(session.profile, a)
	elseif kind == "team" then
		Pets.toggleTeam(session.profile, a)
	elseif kind == "ability" then
		Pets.toggleAbility(session.profile, a, b)
	elseif kind == "release" then
		Pets.release(session.profile, a)
	end
	sendProfile(player, session)
end)

-- Бой

local function setFrozen(player, frozen: boolean)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		root.Anchored = frozen
	end
end

-- Опыт за бой и задания дня
local function train(session, xp: number, lines: { string })
	local profile, wild = session.profile, session.wild
	local kinds = { win = true, hunt = true, catch = session.battle.caught, tower = session.spawn and session.spawn.floor }
	for _, task in Daily.count(profile, kinds, wild.species) do
		table.insert(lines, `Задание дня выполнено: {Daily.describe(task)}`)
		xp += 3 * Pets.xpForWin(Pets.find(profile, profile.team[1]).level)
	end
	table.insert(lines, `Опыт отряду: +{xp}`)
	for _, id in profile.team do
		local pet = Pets.find(profile, id)
		if Pets.gainXp(pet, xp) > 0 then
			table.insert(lines, `{Data.species[pet.species].name}: уровень {pet.level}!`)
		end
	end
	local gift = Daily.gift(profile)
	if gift then
		Pets.add(profile, gift)
		table.insert(lines, `Все задания дня! Подарок: {Data.species[gift.species].name}, ур. {gift.level}`)
	end
end

local function rewards(session, fled: boolean): { string }
	local battle, profile, spawn = session.battle, session.profile, session.spawn
	if fled then
		return { "Вы вышли из боя" }
	elseif not battle.caught and Battle.winner(battle) == 2 then
		return { "Поражение", "Отряд уже отдохнул, попробуйте ещё раз" }
	end

	local lines = { if battle.caught then "Существо поймано!" else "Победа!" }
	local floor = spawn and spawn.floor
	local xp = Pets.xpForWin(session.wild.level) * (if floor then 2 else 1)
	train(session, xp, lines)
	if floor then
		lines[1] = `Башня: этаж {floor} пройден!`
		profile.tower = floor
		local gift = Tower.reward(floor)
		if gift then
			Pets.add(profile, gift) -- место проверено на входе
			table.insert(lines, `Подарок: {Data.species[gift.species].name}, ур. {gift.level}, редкость {Data.rarities[gift.rarity].name}`)
		end
		return lines
	end
	if spawn and spawn.guardian then
		local location, index = Data.location(spawn.location)
		local following = Data.locations[index + 1]
		lines[1] = `Хранитель повержен: {location.name}`
		if not profile.guardians[location.id] then
			profile.guardians[location.id] = true
			table.insert(
				lines,
				if following then `Открыт портал: {following.name}` else "Теперь испытайте себя в башне на площади"
			)
		end
		return lines
	end
	local name = Data.species[session.wild.species].name
	table.insert(lines, if Pets.add(profile, session.wild) then `{name} теперь ваш боец, редкость {Data.rarities[session.wild.rarity].name}` else "В коллекции нет места")
	if not spawn then
		profile.tutorial = true
		table.insert(lines, "Портал в Зелёные холмы открыт!")
	end
	return lines
end

local act

local function sendTurn(player, session, events, result: { string }?)
	session.turn += 1
	BattleEvent:FireClient(player, {
		turn = session.turn,
		seconds = TURN_SECONDS,
		tutorial = session.spawn == nil,
		floor = session.spawn and session.spawn.floor,
		guardian = session.spawn ~= nil and session.spawn.guardian == true,
		location = if session.spawn then session.spawn.location else "Square",
		events = events,
		sides = session.battle.sides,
		noTrap = session.battle.noTrap,
		trapChance = Battle.trapChance(session.battle),
		mustReplace = Battle.mustReplace(session.battle),
		result = result,
		won = session.battle.caught or Battle.winner(session.battle) == 1,
	})
	local showing = 0
	for _, event in events do
		showing += event.seconds
	end
	if result then
		session.battle = nil
		setFrozen(player, false)
		sendProfile(player, session)
		return
	end
	local turn = session.turn
	task.delay(TURN_SECONDS + showing + 2, function()
		if sessions[player] == session and session.battle and session.turn == turn then
			act(player, session, Battle.defaultAction(session.battle, 1))
		end
	end)
end

function act(player, session, action)
	local battle = session.battle
	local events = Battle.resolve(battle, action)
	local over = battle.caught or Battle.winner(battle) ~= nil
	sendTurn(player, session, events, if over then rewards(session, false) else nil)
end

BattleEvent.OnServerEvent:Connect(function(player, turn, kind, index)
	local session = sessions[player]
	if not session or not session.battle or session.turn ~= turn then
		return
	end
	if kind == "flee" then
		sendTurn(player, session, {}, rewards(session, true))
	elseif Battle.isValid(session.battle, 1, kind, index) then
		act(player, session, { kind = kind, index = index })
	end
end)

local function startBattle(player, session, wild, spawn, options)
	local team = {}
	for _, id in session.profile.team do
		table.insert(team, Pets.find(session.profile, id))
	end
	session.wild, session.spawn = wild, spawn
	session.battle = Battle.new(team, wild, nil, options)
	setFrozen(player, true)
	sendTurn(player, session, {})
end

local function freeSession(player)
	local session = sessions[player]
	return if session and not session.battle then session else nil
end

task.spawn(World.build, {
	fight = function(player, spawn)
		local session = freeSession(player)
		if not session or not Pets.unlocked(session.profile, spawn.location) then
			return
		end
		local rarity = if spawn.guardian then 2 else Pets.rollRarity(math.random)
		local wild = Pets.new(spawn.species, rarity, spawn.level)
		local options = nil
		if spawn.guardian then
			local guardian = Data.location(spawn.location).guardian
			wild.abilities = table.clone(guardian.abilities)
			options = { health = guardian.health, noTrap = true }
		end
		startBattle(player, session, wild, spawn, options)
	end,

	mentor = function(player)
		local session = freeSession(player)
		if not session then
			return
		elseif #session.profile.pets == 0 then
			say(player, "Наставник: «Сначала выберите первого бойца у одного из четырёх алтарей»")
		elseif not session.profile.tutorial then
			local lesson = Data.tutorial
			local wild = Pets.new(lesson.species, 1, lesson.level)
			startBattle(player, session, wild, nil, { health = lesson.health, sureTrap = true })
		else
			for index, location in Data.locations do
				if not session.profile.guardians[location.id] then
					local guardian = Data.species[location.guardian.species].name
					local reward = if Data.locations[index + 1] then ", и откроется следующий портал" else ""
					say(player, `Наставник: «{location.name}, хранитель {guardian}. Победите его{reward}»`)
					return
				end
			end
			say(player, "Наставник: «Все хранители повержены. Башня испытаний ждёт, вершины у неё нет»")
		end
	end,

	tower = function(player)
		local session = freeSession(player)
		if not session then
			return
		elseif not session.profile.tutorial then
			say(player, "Башня закрыта. Сначала поговорите с наставником у фонтана")
			return
		end
		local floor = session.profile.tower + 1
		if Tower.reward(floor) and #session.profile.pets >= Data.maxPets then
			say(player, "За этот этаж дарят существо, а в коллекции нет места. Отпустите кого-нибудь")
			return
		end
		local foe, options = Tower.foe(floor)
		startBattle(player, session, foe, { location = "Tower", floor = floor }, options)
	end,

	portal = function(player, portal)
		local session = freeSession(player)
		if not session then
			return
		elseif portal.to == "Square" or (portal.to and Pets.unlocked(session.profile, portal.to)) then
			World.teleport(player, portal.to)
		elseif not portal.to then
			say(player, "Этот портал ещё спит")
		elseif not session.profile.tutorial then
			say(player, "Портал закрыт. Сначала поговорите с наставником у фонтана")
		else
			local _, index = Data.location(portal.to)
			say(player, `Портал закрыт. Победите хранителя: {Data.locations[index - 1].name}`)
		end
	end,
})

-- Игроки

Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_SECONDS)
		for player, session in table.clone(sessions) do
			-- пока сохраняли остальных, игрок мог выйти: старая запись затёрла бы новую
			if sessions[player] == session then
				save(player, session)
			end
		end
	end
end)

game:BindToClose(function()
	for player in table.clone(sessions) do
		task.spawn(leave, player)
	end
	while pendingSaves > 0 do
		task.wait()
	end
end)
