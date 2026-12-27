-- Проба «Живой бой»: робот проводит бои умело и неумело. Проверяет, что бои кончаются, длятся в меру и что уворот решает.
-- luau -O2 tests/trial_live.luau [-a show]
local Data = require("../src/shared/Data")
local Pets = require("../src/shared/Pets")
local Battle = require("../src/shared/Battle")
local Duel = require("../trials/live/Duel")(Data)

local show = ({ ... })[1] == "show"

local function girth(pet): number
	return if pet.stage then 5 else 3.2
end

-- skill: 1 уворачивается почти всегда, 0 стоит на месте и только жмёт способности
local function play(team, wild, options, skill: number, catch: boolean?)
	local battle = Battle.new(team, wild, nil, options)
	local duel = Duel.new(battle.sides, girth, { noTrap = battle.noTrap, sure = battle.sureTrap })
	local x, z, count = duel.you.x, duel.you.z, { special = 0, heart = 0, neat = 0, wind = 0, trap = 0, spark = 0, broken = 0, swap = 0 }
	local react, seen = 0, nil
	while not duel.over do
		assert(duel.time < 400, `бой не кончается: {wild.species}`)
		local input: any = { x = x, z = z }
		local mine, foe = duel.units[1], duel.units[2]
		-- куда бежать: из-под удара, иначе за искрой, иначе держаться поодаль
		local gx, gz = 0, 0
		local danger, sure = nil, nil
		for _, zone in duel.zones do
			if zone.shape and Duel.inside(zone, x, z, 1.5) then
				danger = zone
			end
			if zone.shape and Duel.inside(zone, mine.x, mine.z, 1) and zone.left < 0.35 then
				sure = zone
			end
		end
		if danger ~= seen then
			seen, react = danger, if math.random() < skill then 0.25 else 9
		end
		react -= 1 / 30
		if danger and react <= 0 then
			if danger.shape == "line" then
				local side = if (x - danger.x) * danger.dz - (z - danger.z) * danger.dx > 0 then 1 else -1
				gx, gz = danger.dz * side, -danger.dx * side
			else
				gx, gz = x - danger.x, z - danger.z
			end
			input.dash = danger.left < 0.3
		elseif skill > 0 then
			local near, best = nil, 1e9
			for _, spark in duel.sparks do
				local gap = (spark.x - x) ^ 2 + (spark.z - z) ^ 2
				if gap < best then
					near, best = spark, gap
				end
			end
			if near then
				gx, gz = near.x - x, near.z - z
			end
		end
		local long = math.sqrt(gx * gx + gz * gz)
		if long > 0.3 then
			local speed = if duel.you.rush > 0 then 70 else Duel.SPEED
			x += gx / long * speed / 30
			z += gz / long * speed / 30
		end
		x += duel.you.kx / 30
		z += duel.you.kz / 30
		local out = math.sqrt(x * x + z * z)
		if out > Duel.EDGE then
			x, z = x / out * Duel.EDGE, z / out * Duel.EDGE
		end
		input.back = sure ~= nil and math.random() < skill * 0.5
		for slot, left in mine.cools do
			if left == 0 and math.random() < 0.05 then
				input.order = slot
			end
		end
		if catch and Duel.trapChance(duel) > 0.45 then
			input.trap = true
		end
		if duel.rage == Duel.RAGE and not duel.over then
			duel.rage = 0
			count.special += 1
			Duel.best(duel)
		end
		for _, event in Duel.step(duel, 1 / 30, input) do
			if count[event.kind] then
				count[event.kind] += 1
			end
		end
		for _, own in duel.units do
			for _, value in { own.x, own.z, own.fx, own.fz, own.pet.health } do
				assert(value == value, "не число")
			end
			assert(own.x ^ 2 + own.z ^ 2 < 26 ^ 2, "ушёл с арены")
			assert(own.fx ^ 2 + own.fz ^ 2 > 0.9, "некуда смотреть")
			assert(own.pet.health >= 0 and own.pet.health <= own.pet.maxHealth, "здоровье")
		end
	end
	return duel, count
end

local function team(level: number, size: number)
	local list = {}
	for index, species in { "AshWolf", "SeaSerpent", "StoneGolem" } do
		if index <= size then
			table.insert(list, Pets.new(species, 1, level))
		end
	end
	return list
end

local function try(name: string, skill: number, games: number, make: () -> (any, any, any, boolean?))
	local won, times, sums = 0, {}, {}
	for _ = 1, games do
		local mine, wild, options, catch = make()
		local duel, count = play(mine, wild, options, skill, catch)
		won += if duel.over == "lost" then 0 else 1
		table.insert(times, duel.time)
		for key, value in count do
			sums[key] = (sums[key] or 0) + value / games
		end
	end
	table.sort(times)
	local middle = times[math.ceil(#times / 2)]
	if show then
		print(string.format("%-34s умение %.1f: побед %3d%%, бой %3.0f с (от %.0f до %.0f), сердец потеряно %.1f, особых %.1f, искр %.1f, отскоков %.1f, замахов %.0f, смен %.1f",
			name, skill, won / games * 100, middle, times[1], times[#times], sums.heart, sums.special, sums.spark, sums.neat, sums.wind, sums.swap))
	end
	return won / games, middle
end

local rolls = { "GoblinRaider", "ForestSpirit", "ShadowPanther", "Sabertooth", "KoboldMiner", "FrostBear" }
local function wild(level: number)
	return Pets.new(rolls[math.random(#rolls)], 1, level)
end

local GAMES = 40
local good, long = try("первый бой, один волк", 1, GAMES, function() return team(1, 1), Pets.new(Data.tutorial.species, 1, 1), { sureTrap = true }, true end)
assert(good == 1, "обучение проиграно")
good = try("обучение без уворотов", 0, GAMES, function() return team(1, 1), Pets.new(Data.tutorial.species, 1, 1), { sureTrap = true }, true end)
good, long = try("дикий своего уровня, отряд из 2", 0.85, GAMES, function() return team(3, 2), wild(3), nil end)
assert(good > 0.85 and long > 18 and long < 70, "обычный бой")
local bad = try("то же, стоит на месте", 0, GAMES, function() return team(3, 2), wild(3), nil end)
assert(bad < 0.35, "без уворотов побеждать нельзя")
good, long = try("хранитель холмов, отряд из 3", 0.9, GAMES, function()
	local guard = Data.locations[1].guardian
	local foe = Pets.new(guard.species, 3, guard.level)
	foe.abilities = table.clone(guard.abilities)
	return team(10, 3), foe, { health = guard.health, noTrap = true }
end)
assert(good > 0.4 and long > 45 and long < 150, "хранитель")
-- любое существо против любого: ничего не ломается
for species in Data.species do
	for _, level in { 1, 40 } do
		local foe = Pets.new(species, 2, level)
		foe.abilities = { 2, 4, 5 }
		play({ Pets.new(species, 1, level) }, foe, nil, 0.7)
		play(team(level, 3), Pets.new(species, 1, level), nil, 0.7, true)
	end
end
print("Живой бой в порядке")
