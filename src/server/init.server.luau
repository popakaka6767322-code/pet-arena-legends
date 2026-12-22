local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = require(ReplicatedStorage.Shared.Data)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Battle = require(ReplicatedStorage.Shared.Battle)
local Store = require(script.Store)
local World = require(script.World)

local BattleEvent = ReplicatedStorage.BattleEvent
local ProfileEvent = ReplicatedStorage.ProfileEvent

local TURN_SECONDS = 20
local EVENT_SECONDS = 1 -- столько клиент показывает одно событие
local AUTOSAVE_SECONDS = 120

local sessions = {} -- [Player] = { profile, saves, battle?, turn }
local pendingSaves = 0

-- Коллекция

local function sendProfile(player, session)
	ProfileEvent:FireClient(player, session.profile, session.saves)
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
		player:Kick("Не удалось загрузить питомцев. Они целы, зайдите ещё раз через минуту.")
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

local function rewards(session, fled: boolean): { string }
	local battle, profile = session.battle, session.profile
	if fled then
		return { "Вы вышли из боя" }
	elseif not battle.caught and Battle.winner(battle) == 2 then
		return { "Поражение", "Питомцы уже отдохнули, попробуйте ещё раз" }
	end

	local lines = { if battle.caught then "Питомец пойман!" else "Победа!" }
	local xp = Pets.xpForWin(session.wild.level)
	table.insert(lines, `Опыт команде: +{xp}`)
	for _, id in profile.team do
		local pet = Pets.find(profile, id)
		if Pets.gainXp(pet, xp) > 0 then
			table.insert(lines, `{Data.species[pet.species].name}: уровень {pet.level}!`)
		end
	end
	if battle.caught or math.random() < Data.winCatchChance then
		local name = `{Data.species[session.wild.species].name} ({Data.rarities[session.wild.rarity].name})`
		table.insert(lines, if Pets.add(profile, session.wild) then `{name} теперь ваш` else "В коллекции нет места")
	else
		table.insert(lines, "Дикий питомец убежал")
	end
	return lines
end

local act

local function sendTurn(player, session, events, result: { string }?)
	session.turn += 1
	BattleEvent:FireClient(player, {
		turn = session.turn,
		seconds = TURN_SECONDS,
		eventSeconds = EVENT_SECONDS,
		events = events,
		sides = session.battle.sides,
		trapChance = Battle.trapChance(session.battle),
		mustReplace = Battle.mustReplace(session.battle),
		result = result,
	})
	if result then
		session.battle = nil
		setFrozen(player, false)
		sendProfile(player, session)
		return
	end
	local turn = session.turn
	task.delay(TURN_SECONDS + #events * EVENT_SECONDS + 1, function()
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

World.build(function(player, species)
	local session = sessions[player]
	if not session or session.battle or #session.profile.team == 0 then
		return
	end
	local team, top = {}, 1
	for _, id in session.profile.team do
		local pet = Pets.find(session.profile, id)
		table.insert(team, pet)
		top = math.max(top, pet.level)
	end
	session.wild = Pets.new(species, Pets.rollRarity(math.random), math.max(1, top - math.random(0, 2)))
	session.battle = Battle.new(team, session.wild)
	setFrozen(player, true)
	sendTurn(player, session, {})
end)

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
