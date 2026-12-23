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
local ASK_SECONDS = 20 -- сколько действует вызов на дуэль
local AUTOSAVE_SECONDS = 120
local DAY_SECONDS = 24 * 60 * 60

local sessions = {} -- [Player] = { profile, saves, battle?, wild, spawn?, turn, duel?, side? }
local asks = {} -- [кого вызвали] = { from, at }
local pendingSaves = 0

-- Коллекция

local function sendProfile(player, session)
	local board = player:FindFirstChild("leaderstats") -- таблица игроков Roblox показывает эту папку сама
	if not board then
		board = Instance.new("Folder")
		board.Name = "leaderstats"
		for _, name in { "Рейтинг", "Башня", "Существа" } do
			local value = Instance.new("IntValue")
			value.Name = name
			value.Parent = board
		end
		board.Parent = player
	end
	board["Рейтинг"].Value = session.profile.rating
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

local finishDuel, answerDuel

local function leave(player)
	local session = sessions[player]
	if session and session.duel then
		finishDuel(session.duel, 3 - session.side, {})
	end
	sessions[player], asks[player] = nil, nil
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
	elseif kind == "duel" then
		answerDuel(player, a == true)
		return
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

local function teamOf(session)
	local team = {}
	for _, id in session.profile.team do
		table.insert(team, Pets.find(session.profile, id))
	end
	return team
end

local function freeSession(player)
	local session = sessions[player]
	return if session and not session.battle then session else nil
end

-- Дуэль: { battle, players, actions, turn }. Ход считается, когда решили оба или вышло время.

-- Каждый игрок видит себя стороной 1.
local function mirror(events)
	local result = {}
	for index, event in events do
		local show = table.clone(event.show)
		for _, key in { "actor", "on", "enters" } do
			show[key] = show[key] and 3 - show[key]
		end
		result[index] = {
			text = event.text,
			show = show,
			seconds = event.seconds,
			active = { event.active[2], event.active[1] },
			health = { event.health[2], event.health[1] },
		}
	end
	return result
end

local function sendDuel(duel, events, winner: number?, results: { { string } }?)
	local battle = duel.battle
	for side, player in duel.players do
		local session = sessions[player]
		session.turn += 1
		BattleEvent:FireClient(player, {
			turn = session.turn,
			seconds = TURN_SECONDS,
			duel = duel.players[3 - side].DisplayName,
			location = "Square",
			events = if side == 1 then events else mirror(events),
			sides = if side == 1 then battle.sides else { battle.sides[2], battle.sides[1] },
			noTrap = true,
			trapChance = 0,
			mustReplace = Battle.mustReplace(battle, side),
			wait = not Battle.expects(battle, side),
			result = results and results[side],
			won = winner == side,
		})
	end
end

local resolveDuel

local function nextTurn(duel, events)
	duel.actions = {}
	duel.turn += 1
	sendDuel(duel, events)
	local showing, turn = 0, duel.turn
	for _, event in events do
		showing += event.seconds
	end
	task.delay(TURN_SECONDS + showing + 2, function()
		if duel.over or duel.turn ~= turn then
			return
		end
		for side = 1, 2 do
			if Battle.expects(duel.battle, side) and not duel.actions[side] then
				duel.actions[side] = Battle.defaultAction(duel.battle, side)
			end
		end
		resolveDuel(duel)
	end)
end

function resolveDuel(duel)
	local events = Battle.resolve(duel.battle, duel.actions[1], duel.actions[2])
	local winner = Battle.winner(duel.battle)
	if winner then
		finishDuel(duel, winner, events)
	else
		nextTurn(duel, events)
	end
end

function finishDuel(duel, winner: number, events)
	duel.over = true
	local best, other = sessions[duel.players[winner]], sessions[duel.players[3 - winner]]
	local stake = Pets.ratingStake(best.profile.rating, other.profile.rating)
	best.profile.rating += stake
	other.profile.rating = math.max(0, other.profile.rating - stake)
	local results = {}
	results[winner] = { "Победа в дуэли!", `Рейтинг: {best.profile.rating} (+{stake})` }
	results[3 - winner] = { "Дуэль проиграна", `Рейтинг: {other.profile.rating} (-{stake})` }
	sendDuel(duel, events, winner, results)
	for _, player in duel.players do
		local session = sessions[player]
		session.battle, session.duel, session.side = nil, nil, nil
		setFrozen(player, false)
		sendProfile(player, session)
	end
end

local function duelAction(session, action)
	local duel, side = session.duel, session.side
	if not duel.actions[side] and Battle.expects(duel.battle, side) and Battle.isValid(duel.battle, side, action.kind, action.index) then
		duel.actions[side] = action
		for other = 1, 2 do
			if Battle.expects(duel.battle, other) and not duel.actions[other] then
				return
			end
		end
		resolveDuel(duel)
	end
end

local function challenge(player, target)
	local mine, theirs = freeSession(player), freeSession(target)
	local ask = asks[player]
	if player == target or not mine then
		return
	elseif not mine.profile.tutorial then
		say(player, "Дуэли откроются после боя с наставником")
	elseif not theirs or not theirs.profile.tutorial then
		say(player, `{target.DisplayName} сейчас не может сражаться`)
	elseif ask and ask.from == target and os.clock() - ask.at < ASK_SECONDS then
		answerDuel(player, true) -- встречный вызов и есть согласие
	elseif asks[target] and os.clock() - asks[target].at < ASK_SECONDS then
		say(player, `{target.DisplayName} уже думает над вызовом`)
	else
		asks[target] = { from = player, at = os.clock() }
		say(player, `Вызов отправлен: {target.DisplayName}`)
		ProfileEvent:FireClient(target, nil, nil, nil, { name = player.DisplayName, rating = mine.profile.rating, seconds = ASK_SECONDS })
	end
end

function answerDuel(player, agreed: boolean)
	local ask = asks[player]
	asks[player] = nil
	if not ask or os.clock() - ask.at > ASK_SECONDS + 2 then
		return
	end
	local mine, theirs = freeSession(player), freeSession(ask.from)
	if not agreed then
		if theirs then
			say(ask.from, `{player.DisplayName} отказывается от дуэли`)
		end
	elseif not mine or not theirs then
		say(player, "Соперник уже занят")
	else
		local duel = { battle = Battle.duel(teamOf(theirs), teamOf(mine)), players = { ask.from, player }, actions = {}, turn = 0, over = false }
		for side, session in { theirs, mine } do
			session.battle, session.duel, session.side = duel.battle, duel, side
			setFrozen(duel.players[side], true)
		end
		nextTurn(duel, {})
	end
end

BattleEvent.OnServerEvent:Connect(function(player, turn, kind, index)
	local session = sessions[player]
	if not session or not session.battle or session.turn ~= turn then
		return
	end
	if session.duel then
		if kind == "flee" then
			finishDuel(session.duel, 3 - session.side, {})
		else
			duelAction(session, { kind = kind, index = index })
		end
	elseif kind == "flee" then
		sendTurn(player, session, {}, rewards(session, true))
	elseif Battle.isValid(session.battle, 1, kind, index) then
		act(player, session, { kind = kind, index = index })
	end
end)

local function startBattle(player, session, wild, spawn, options)
	session.wild, session.spawn = wild, spawn
	session.battle = Battle.new(teamOf(session), wild, nil, options)
	setFrozen(player, true)
	sendTurn(player, session, {})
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

local function welcome(player)
	task.spawn(World.challenge, player, function(from)
		challenge(from, player)
	end)
	join(player)
end

Players.PlayerAdded:Connect(welcome)
Players.PlayerRemoving:Connect(leave)
for _, player in Players:GetPlayers() do
	task.spawn(welcome, player)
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
	for player, session in table.clone(sessions) do
		session.duel = nil -- сервер закрывается: дуэль без победителя
		task.spawn(leave, player)
	end
	while pendingSaves > 0 do
		task.wait()
	end
end)
