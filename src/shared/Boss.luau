-- Общий босс на площади. Здоровье у него одно на всех и считается в долях от целого, поэтому новичок и сотый уровень
-- помогают одинаково. Без Roblox API.
local Data = require("./Data")
local Match = require("./Match")
local Pets = require("./Pets")

local Boss = {}

-- turn: который это босс по счёту, players: сколько призывателей на сервере
function Boss.new(turn: number, players: number)
	local list = Data.boss.species
	return {
		species = list[(turn - 1) % #list + 1],
		health = Data.boss.health * math.max(1, players),
		left = 1, -- сколько здоровья осталось, от 1 до 0
		hits = {} :: { [number]: number }, -- [игрок] = какую долю здоровья снял
	}
end

-- Соперник для одного боя: уровень как в среднем у отряда. Второе: настройки для Battle.new.
function Boss.foe(boss, team)
	local level = 0
	for _, pet in team do
		level += pet.level / #team
	end
	local foe: any = Pets.new(boss.species, 2, math.round(level))
	foe.stage, foe.abilities = Data.boss.stage, table.clone(Data.boss.abilities)
	return foe, { health = boss.health, left = boss.left, power = Data.boss.power, noTrap = true }
end

-- Перед ходом: пока этот игрок думал, босса ранили другие.
function Boss.sync(boss, battle)
	local foe = battle.sides[2].pets[1]
	foe.health = math.ceil(foe.maxHealth * boss.left)
end

-- После хода: общее здоровье и вклад игрока.
function Boss.land(boss, battle, id: number)
	local foe = battle.sides[2].pets[1]
	local left = math.min(boss.left, foe.health / foe.maxHealth)
	boss.hits[id] = (boss.hits[id] or 0) + boss.left - left
	boss.left = left
end

-- Кто снял больше всех и сколько.
function Boss.best(boss): (number?, number)
	local best, most = nil, 0
	for id, part in boss.hits do
		if part > most then
			best, most = id, part
		end
	end
	return best, most
end

-- Награда, когда всё кончилось: строки, опыт, монеты и подарок. Кто не бил, не получает ничего.
function Boss.reward(boss, profile, id: number)
	local part = boss.hits[id] or 0
	if part < Data.boss.least then
		return nil
	end
	local team = {}
	for _, pet in profile.team do
		table.insert(team, Pets.find(profile, pet))
	end
	local won, level = boss.left <= 0, Match.level(team)
	local prize = if won then Data.boss.won else Data.boss.lost
	local lines = {
		if won then `Босс повержен: {Data.species[boss.species].name}!` else "Босс ушёл за врата",
		`Ваш вклад: {math.max(1, math.round(part * 100))}%`,
	}
	local gift
	if won then
		profile.bosses += 1
		if profile.bosses < Data.boss.wins then
			table.insert(lines, `Побед над боссами до подарка: {profile.bosses} из {Data.boss.wins}`)
		else
			gift = Pets.new(boss.species, 3, level)
			if Pets.add(profile, gift) then
				profile.bosses = 0
				table.insert(lines, `Подарок: {Data.species[gift.species].name}, ур. {level}, редкость {Data.rarities[3].name}!`)
			else
				gift = nil -- победы остаются, подарок придёт в следующий раз
				table.insert(lines, "Подарок ждёт: освободите место в коллекции и победите ещё одного босса")
			end
		end
	end
	return lines, prize.xp * Pets.xpForWin(level), prize.coins * Pets.coinsForWin(level), gift
end

return Boss
