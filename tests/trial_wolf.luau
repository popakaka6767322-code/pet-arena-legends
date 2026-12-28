-- Проба «Ты сам чудовище»: робот играет партии за каждого из трёх на настоящем острове и меряет темп охоты.
-- luau -O2 tests/trial_wolf.luau                          проверка, по 3 партии за каждого
-- luau -O2 tests/trial_wolf.luau -a 1 15 show StoneGolem  подробный замер партий с 1 по 15 за голема
local Hunt = require("../trials/wolf/Hunt")
local Rocks = require("../trials/common/Rocks")
local Land = require("../src/shared/Land")
local Layout = require("../src/shared/Layout")

local args = { ... }
local FROM, TO, SHOW = tonumber(args[1]) or 1, tonumber(args[2]) or 3, args[3] == "show"
local GAMES = TO - FROM + 1
local HEROES = if args[4] then { args[4] } else Hunt.order
local ISLAND = Land.islands.GreenHills
local LAIR = { ISLAND.x + ISLAND.arena[1], ISLAND.z + ISLAND.arena[2] }
local HOME = { ISLAND.x + ISLAND.arrival[1], ISLAND.z + ISLAND.arrival[2] }
local DT = 1 / 30

local known = {}
local function dry(x: number, z: number): boolean -- по клеткам в один шаг, иначе замер идёт вчетверо дольше
	x, z = math.round(x), math.round(z)
	local key = x * 4096 + z
	if known[key] == nil then
		local height, _, inside, id = Land.at(x, z)
		known[key] = id == "GreenHills" and inside > 0.8 and height > -2.6 -- как в самой пробе: по мелководью можно
	end
	return known[key]
end

-- Игрок средней руки: skill от 0 до 1, как часто замечает удар и уворачивается.
local function brain(world, skill: number)
	local seen, react = nil, 0
	local function toward(x: number, z: number): (number, number, number)
		local dx, dz = x - world.you.x, z - world.you.z
		local long = math.max(1e-3, math.sqrt(dx * dx + dz * dz))
		return dx / long, dz / long, long
	end
	return function()
		local you = world.you
		local input = { mx = 0, mz = 0, ax = you.fx, az = you.fz }
		-- опасные круги и полосы под ногами
		for _, beast in world.beasts do
			local act = beast.act
			if act and act.name == "wind" and Hunt.inside(act.zone, you) then
				if seen ~= act then
					seen, react = act, if math.random() < skill then 0.2 + math.random() * 0.25 else math.huge
				end
				if act.time > react then
					if act.way.low and you.y == 0 and act.time < act.long - 0.15 then -- ждёт удобного мига для прыжка
						continue
					end
					input.mx, input.mz = -act.zone.dz, act.zone.dx
					input.jump = act.way.low
					input.dash = not act.way.low
					return input
				end
			end
		end
		local best, score, bx, bz = nil, math.huge, 0, 0
		for _, ember in world.embers do
			local _, _, away = toward(ember.x, ember.z)
			if away < 45 and away * 0.6 < score then
				best, score, bx, bz = ember, away * 0.6, ember.x, ember.z
			end
		end
		for _, beast in world.beasts do
			local _, _, away = toward(beast.x, beast.z)
			local value = if beast.kind == "prey" then away
				elseif beast.kind == "rival" and beast.level <= you.level then away * 0.9
				elseif beast.kind == "rival" and beast.target == you then away * 0.8
				elseif beast.kind == "boss" and you.level >= 9 then away * 0.2
				else math.huge
			if value < score then
				best, score, bx, bz = beast, value, beast.x, beast.z
			end
		end
		if best then
			local dx, dz, away = toward(bx, bz)
			input.mx, input.mz, input.ax, input.az = dx, dz, dx, dz
			if best.species then
				local size = Hunt.sizeOf(you)
				local shoots = Hunt.heroes[you.species].bite[1].way == "shot"
				input.bite = away < (if shoots then 20 + 7 * size else 6 + 7 * size)
				if best.kind ~= "prey" then
					input.first = away < 6 + 6 * size
					input.second = away < 10 + 7 * size
					input.best = away < 6 + 6 * size
					input.heavy = away < 5 + 6 * size and (skill > 0.7 or best.act == nil or best.act.name ~= "wind")
					if shoots and away < 10 + 6 * size then -- держится на расстоянии, но бьёт
						input.mx, input.mz = -dx * 0.8 - dz * 0.6, -dz * 0.8 + dx * 0.6
					end
				end
			end
		end
		return input
	end
end

local function play(hero: string, skill: number)
	local world = Hunt.new(dry, Rocks(Layout, "GreenHills"), HOME, LAIR, hero)
	local think = brain(world, skill)
	local log = { levels = { 0 }, first = nil, idle = 0, rivals = 0, dodges = 0, smashed = 0, worst = 0, winds = 0, fight = 0, broken = 0, used = {} :: { [string]: number }, boss = nil :: number? }
	local quiet = 0
	while world.time < 900 and not world.won do
		quiet += DT
		for _, event in Hunt.step(world, DT, think()) do
			if event.kind == "die" and event.by == world.you then
				log.first = log.first or world.time
				if event.beast.kind == "rival" then
					log.rivals += 1
				end
			elseif event.kind == "grow" and event.beast == world.you then
				log.levels[world.you.level] = log.levels[world.you.level] or world.time
			elseif event.kind == "dodge" then
				log.dodges += 1
			elseif event.kind == "smash" then
				log.smashed += 1
			elseif event.kind == "stagger" then
				log.broken += 1
			elseif event.kind == "skill" then
				log.used[event.use] = (log.used[event.use] or 0) + 1
			end
			if event.kind == "wind" and event.target == world.you then
				log.winds += 1
			elseif event.kind == "boss" then
				log.boss = world.time
			end
			if event.kind == "hurt" and (event.by == world.you or event.beast == world.you) then
				if event.by ~= world.you or event.beast.kind ~= "prey" then
					log.fight += math.min(quiet, 2)
				end
				log.worst, quiet = math.max(log.worst, quiet), 0
			end
		end
		if quiet > 6 then
			log.idle += DT
		end
		for _, beast in world.beasts do
			assert(beast.x == beast.x and dry(beast.x, beast.z), `{beast.species} оказался в воде`)
			assert(beast.fx ~= 0 or beast.fz ~= 0, "зверь потерял направление")
			assert(beast.hp > 0 and beast.hp <= beast.max + 1e-6, "здоровье вне границ")
		end
		assert(#world.beasts < 45, "зверей становится всё больше")
		assert(#world.shots < 20 and #world.pools < 4, "снаряды не исчезают")
		assert(world.you.rage >= 0 and world.you.rage <= 1, "шкала ультимейта вне границ")
	end
	return world, log
end

local function clock(seconds: number?): string
	return if seconds then string.format("%d:%02d", seconds // 60, seconds % 60) else "нет"
end

for _, hero in HEROES do
	local won, times, name = 0, {}, Hunt.heroes[hero].name
	for game = FROM, TO do
		math.randomseed(game)
		local skill = ({ 0.35, 0.6, 0.85 })[game % 3 + 1]
		local world, log = play(hero, skill)
		if world.won then
			won += 1
			table.insert(times, world.won)
		end
		assert(log.first and log.first < 25, "первая добыча далеко")
		for _, use in { "bite", "heavy", "first", "second", "best" } do
			assert(log.used[use], `{name}: ни разу не пригодился приём {use}`)
		end
		if SHOW then
			local marks, uses = {}, {}
			for level = 2, 12 do
				table.insert(marks, clock(log.levels[level]))
			end
			for use, count in log.used do
				table.insert(uses, `{use} {count}`)
			end
			print(
				`{name}, сноровка {skill}: победа {clock(world.won)}, размер {world.best}, смертей {world.deaths}, добыто {world.kills}, соперников {log.rivals}, уворотов {log.dodges}, сбито {log.broken}, сломано {log.smashed}, первая добыча {clock(log.first)}, без драки {math.floor(log.idle)} с, самая долгая пауза {math.floor(log.worst)} с, замахов на игрока {log.winds}, в драках с крупными {math.floor(log.fight)} с, вепрь проснулся {clock(log.boss)}\n   рост: {table.concat(marks, " ")}\n   приёмы: {table.concat(uses, ", ")}`
			)
		end
	end
	table.sort(times)
	print(`{name}: охота в порядке. Робот победил вепря в {won} партиях из {GAMES}, обычно на {clock(times[(#times + 1) // 2])}`)
	assert(won >= GAMES * 0.5, "робот слишком редко доходит до победы")
end
