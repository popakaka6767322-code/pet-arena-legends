-- Запуск: luau tests/run.luau
local Data = require("../src/shared/Data")
local Pets = require("../src/shared/Pets")
local Battle = require("../src/shared/Battle")
local Tower = require("../src/shared/Tower")
local Daily = require("../src/shared/Daily")

local function eq(actual, expected, what: string)
	assert(actual == expected, `{what}: ожидалось {expected}, получено {actual}`)
end
local function half()
	return 0.5 -- разброс урона ровно 1
end
local function duel(mine, wild, random)
	return Battle.new({ mine }, wild, random or half)
end
local function act(battle, slot: number, wildSlot: number)
	local original = Battle.wildAction
	Battle.wildAction = function()
		return { kind = "ability", index = wildSlot }
	end
	local events = Battle.resolve(battle, { kind = "ability", index = slot })
	Battle.wildAction = original
	return events
end

-- Данные
for name, s in Data.species do
	assert(math.abs(s.health / 60 + s.power / 12 + s.speed / 10 - 3) < 1e-9, name .. ": сумма очков")
	eq(#s.abilities, 6, name .. ": способности")
	for _, ability in s.abilities do
		assert(ability.fx, name .. ": у способности нет вида")
	end
end
for level, row in { [1] = { 60, 12, 10 }, [10] = { 87, 17, 15 }, [25] = { 132, 26, 22 }, [50] = { 207, 41, 35 }, [100] = { 357, 71, 60 } } do
	local s = Pets.stats({ species = "CelestialStag", rarity = 2, level = level })
	eq(s.health, row[1], `здоровье {level}`)
	eq(s.power, row[2], `сила {level}`)
	eq(s.speed, row[3], `скорость {level}`)
end
eq(Data.familyMultiplier("Water", "Fire"), 1.5, "вода бьёт огонь")
eq(Data.familyMultiplier("Fire", "Water"), 0.67, "огонь по воде")
eq(Data.familyMultiplier("Light", "Shadow"), 1.5, "свет по тени")
eq(Data.familyMultiplier("Shadow", "Light"), 1.5, "тень по свету")
eq(Data.familyMultiplier("Fire", "Earth"), 1, "нейтрально")

-- Урон, порядок по скорости, горение: 3 тика
local b = duel(Pets.new("AshWolf", 2, 1), Pets.new("SeaSerpent", 2, 1))
local fire, water = Battle.active(b, 1), Battle.active(b, 2)
eq(act(b, 2, 1)[1].show.actor, 1, "быстрый ходит первым")
eq(water.health, 66 - math.round(13 * 0.7 * 0.67) - 4, "Жар и первый тик")
eq(fire.health, 54 - 15, "Брызги с преимуществом")
fire.health = 54
act(b, 1, 1)
act(b, 1, 1)
eq(water.effects.burn, nil, "горение кончилось после трёх тиков")

-- Перезарядка 2: два хода недоступна, щит впитывает урон
b = duel(Pets.new("StoneGolem", 2, 1), Pets.new("CelestialStag", 2, 1))
act(b, 2, 1)
eq(Battle.isValid(b, 1, "ability", 2), false, "перезарядка, ход 1")
act(b, 1, 1)
eq(Battle.isValid(b, 1, "ability", 2), false, "перезарядка, ход 2")
eq(Battle.active(b, 1).health, 72 - 10, "первый удар до щита, второй в щит")
act(b, 1, 1)
eq(Battle.isValid(b, 1, "ability", 2), true, "перезарядка прошла")

-- Уклонение, оглушение без повторов
local whirl = Pets.new("StormGriffin", 2, 75)
whirl.abilities = { 1, 4, 6 }
b = duel(whirl, Pets.new("CelestialStag", 2, 75))
act(b, 2, 1)
eq(Battle.active(b, 1).health, Battle.active(b, 1).maxHealth, "уклонился")
eq(Battle.active(b, 1).effects.dodge, nil, "уклонение потрачено")
act(b, 3, 1)
eq(Battle.active(b, 1).health, Battle.active(b, 1).maxHealth, "оглушённый не ходит")
eq(Battle.active(b, 2).stunImmune, true, "второй раз подряд нельзя")

-- Ловушка и замена
b = Battle.new({ Pets.new("AshWolf", 2, 1), Pets.new("SeaSerpent", 2, 1) }, Pets.new("CelestialStag", 2, 1), half)
eq(Battle.trapChance(b), 0, "здоровый не ловится")
Battle.active(b, 2).health = 6
assert(math.abs(Battle.trapChance(b) - 0.72) < 1e-9, "шанс при 10% здоровья")
Battle.active(b, 1).health = 0
eq(Battle.mustReplace(b), true, "нужна замена")
eq(Battle.isValid(b, 1, "trap"), false, "сначала замена")
eq(Battle.defaultAction(b, 1).kind, "switch", "замена по таймеру")
Battle.resolve(b, { kind = "switch", index = 2 })
eq(Battle.active(b, 1).health, 66, "замена не тратит ход")
Battle.resolve(b, { kind = "trap" })
eq(b.caught, true, "поймали")
for _, bad in { { "ability", 9 }, { "ability", "x" }, { "ability", 0 / 0 }, { "switch", 2 }, { "switch" }, { "hack", 1 }, {} } do
	eq(Battle.isValid(b, 1, bad[1], bad[2]), false, "мусор от клиента")
end

-- Дуэли: любые отряды доходят до победы, пока один меняет бойца, другой ждёт
for index = 1, 1500 do
	local function squad()
		local pets = {}
		for slot = 1, 3 do
			local pet = Pets.new(Data.starters[math.random(#Data.starters)], math.random(4), 60 + math.random(20))
			table.insert(pets, pet)
		end
		return pets
	end
	local duel = Battle.duel(squad(), squad())
	local turns = 0
	while not Battle.winner(duel) do
		turns += 1
		assert(turns < 500, "дуэль зациклилась")
		local moves = {}
		for side = 1, 2 do
			if Battle.expects(duel, side) then
				moves[side] = Battle.defaultAction(duel, side)
				if index % 2 == 0 and turns % 3 == 0 and Battle.isValid(duel, side, "switch", 1 + turns % 3) then
					moves[side] = { kind = "switch", index = 1 + turns % 3 }
				end
			end
		end
		assert(moves[1] or moves[2], "в дуэли никто не ходит")
		Battle.resolve(duel, moves[1], moves[2])
	end
end
eq(Pets.ratingStake(1000, 1000), 16, "равные соперники")
eq(Pets.ratingStake(1400, 1000) < Pets.ratingStake(1000, 1400), true, "победа над сильным ценнее")

-- Задания дня
local days = Pets.newProfile()
Daily.refresh(days, 4)
eq(days.daily, nil, "до обучения заданий нет")
days.tutorial = true
Daily.refresh(days, 4)
local prey = days.daily.tasks[2].species
for round = 1, 5 do
	eq(Daily.gift(days), nil, "подарок только за все задания")
	local finished = Daily.count(days, { win = true, hunt = true, catch = round > 3 }, prey)
	eq(#finished, if round == 3 then 1 elseif round == 5 then 2 else 0, "выполненные задания")
end
eq(Daily.gift(days).rarity, 3, "подарок за день")
eq(Daily.gift(days), nil, "второго подарка нет")
Daily.refresh(days, 4)
eq(days.daily.gift, true, "в тот же день задания не меняются")
Daily.refresh(days, 5)
eq(days.daily.tasks[1].have, 0, "новый день, новые задания")
for _, task in days.daily.tasks do
	eq(Daily.describe(task):find("{"), nil, "описание задания без пропусков")
end

-- Коллекция
local profile = Pets.newProfile()
for floor = 1, 230 do
	local foe, options = Tower.foe(floor)
	eq(foe.level, math.min(floor, 100), "уровень этажа")
	eq(#foe.abilities > 0 and options.health >= 1.2, true, "соперник этажа готов к бою")
	eq(Tower.reward(floor) ~= nil, floor % 10 == 0, "подарок на каждом десятом этаже")
end
Pets.chooseStarter(profile, "CelestialStag")
eq(#profile.pets, 0, "олень не стартовый")
Pets.chooseStarter(profile, "AshWolf")
Pets.chooseStarter(profile, "SeaSerpent")
eq(#profile.pets, 1, "стартовый один")
Pets.toggleTeam(profile, 1)
eq(#profile.team, 1, "последнего из команды не убрать")
for _ = 1, 3 do
	Pets.add(profile, Pets.new("CelestialStag", 1, 1))
end
eq(#profile.team, 3, "команда заполняется до трёх")
eq(profile.known.CelestialStag, true, "пойманный попал в книгу")
Pets.toggleTeam(profile, 4)
eq(#profile.team, 3, "четвёртый не влезает")
local ember = Pets.find(profile, 1)
Pets.toggleAbility(profile, 1, 6)
eq(#ember.abilities, 2, "закрытую способность не взять")
Pets.toggleAbility(profile, 1, 2)
Pets.toggleAbility(profile, 1, 1)
eq(#ember.abilities, 1, "последнюю атаку не убрать")
Pets.gainXp(ember, 1e9)
eq(ember.level, 100, "предел уровня")
eq(#ember.abilities, 3, "набор дополнился")
while Pets.add(profile, Pets.new("CelestialStag", 1, 1)) do
end
eq(#profile.pets, Data.maxPets, "предел коллекции")

-- Отпустить можно только того, кто не в отряде
local before = #profile.pets
Pets.release(profile, profile.team[1])
Pets.release(profile, "x")
eq(#profile.pets, before, "из отряда не отпустить")
Pets.release(profile, profile.pets[#profile.pets].id)
eq(#profile.pets, before - 1, "отпустили")

-- Локации и хранитель
eq(Pets.unlocked(profile, "GreenHills"), false, "до обучения закрыто")
profile.tutorial = true
eq(Pets.unlocked(profile, "GreenHills"), true, "первая локация")
eq(Pets.unlocked(profile, "Нет такой"), false, "неизвестная локация")
local homes = {}
for index, location in Data.locations do
	local following = Data.locations[index + 1]
	if following then
		eq(Pets.unlocked(profile, following.id), false, following.id .. ": закрыта до хранителя")
		eq(following.min, location.max, following.id .. ": уровни идут подряд")
	end
	profile.guardians[location.id] = true
	if following then
		eq(Pets.unlocked(profile, following.id), true, following.id .. ": открыта победой")
	end
	for _, name in { location.rare, location.guardian.species, table.unpack(location.wild) } do
		assert(Data.species[name], `{location.id}: нет вида {name}`)
		assert(not homes[name] and not Data.species[name].starter, name .. ": живёт в двух местах")
		homes[name] = location.id
	end
end
b = Battle.new({ Pets.new("AshWolf", 2, 9) }, Pets.new("MossBoar", 2, 10), half, { health = 2, noTrap = true })
eq(Battle.active(b, 2).health, Battle.active(b, 2).maxHealth, "хранитель начинает здоровым")
eq(Battle.active(b, 2).maxHealth, 2 * Pets.stats(Pets.new("MossBoar", 2, 10)).health, "здоровье хранителя")
eq(Battle.isValid(b, 1, "trap"), false, "хранителя не поймать")
b = Battle.new({ Pets.new("AshWolf", 2, 1) }, Pets.new("GoblinRaider", 1, 1), half, { sureTrap = true })
eq(Battle.trapChance(b), 0, "целого не поймать и в обучении")
Battle.active(b, 2).health -= 1
eq(Battle.trapChance(b), 1, "в обучении ловушка срабатывает всегда")

-- Случайные бои до конца: не зависают, здоровье в границах
math.randomseed(1)
local order = {}
for name in Data.species do
	table.insert(order, name)
end
table.sort(order)
local rounds, wins, count = 0, 0, 6000
for i = 1, count do
	local level = math.random(1, 100)
	local function pet()
		local p = Pets.new(order[math.random(#order)], Pets.rollRarity(math.random), level)
		local open = {}
		for index, ability in Data.species[p.species].abilities do
			if index > 1 and ability.level <= level then
				table.insert(open, index)
			end
		end
		p.abilities = { 1 }
		while #p.abilities < 3 and #open > 0 do
			table.insert(p.abilities, table.remove(open, math.random(#open)))
		end
		return p
	end
	local battle = Battle.new({ pet(), pet(), pet() }, pet())
	local turns = 0
	while Battle.winner(battle) == nil do
		turns += 1
		assert(turns < 500, "бой не кончается")
		local action = if Battle.mustReplace(battle) then Battle.defaultAction(battle, 1) else nil
		while action == nil do
			local kind = if math.random() < 0.9 then "ability" else "switch"
			local index = math.random(3)
			if Battle.isValid(battle, 1, kind, index) then
				action = { kind = kind, index = index }
			end
		end
		assert(#Battle.resolve(battle, action) > 0, "ход без событий")
		for _, side in battle.sides do
			for _, p in side.pets do
				assert(p.health >= 0 and p.health <= p.maxHealth and p.health % 1 == 0, "здоровье вне границ")
			end
		end
	end
	rounds += turns
	wins += if Battle.winner(battle) == 1 then 1 else 0
end
print(`Всё в порядке. {count} случайных боёв: в среднем {rounds / count} ходов, побед {100 * wins // count}%`)
