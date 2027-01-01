-- Проба «Ты сам чудовище»: робот играет партии на настоящем острове, ловит сеткой и меряет темп охоты.
-- luau -O2 tests/trial_wolf.luau                          проверка: по 3 партии за тех, с кого начинают, по одной за пойманных
-- luau -O2 tests/trial_wolf.luau -a 1 15 show StoneGolem  подробный замер партий с 1 по 15 за голема
local Hunt = require("../trials/wolf/Hunt")
local Rocks = require("../trials/common/Rocks")
local Land = require("../src/shared/Land")
local Layout = require("../src/shared/Layout")

local args = { ... }
local FROM, TO, SHOW = tonumber(args[1]) or 1, tonumber(args[2]) or 3, args[3] == "show"
local HEROES = if args[4] then { args[4] } else table.clone(Hunt.order)
if not args[4] then
	for hero in Hunt.heroes do
		if not table.find(HEROES, hero) then
			table.insert(HEROES, hero)
		end
	end
	table.sort(HEROES, function(a, b)
		return (table.find(Hunt.order, a) or 9) < (table.find(Hunt.order, b) or 9) or (not table.find(Hunt.order, a) and not table.find(Hunt.order, b) and a < b)
	end)
end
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
		local prize = Hunt.prize(world, input)
		input.net = prize ~= nil and Hunt.chance(world, prize) :: number >= 0.5
		return input
	end
end

-- Сетка по шагам: кого держит, кого нет, что бывает после поимки и после неудачи.
local function checkNet()
	math.randomseed(7)
	local world = Hunt.new(dry, Rocks(Layout, "GreenHills"), HOME, LAIR, "AshWolf")
	local you = world.you
	local function find(kind: string, species: string?)
		for _, beast in world.beasts do
			if beast.kind == kind and (not species or beast.species == species) then
				return beast
			end
		end
		return nil
	end
	-- бросает в этого зверя и ждёт, чем кончится. share: сколько у него здоровья
	local function cast(beast, share: number): (string, any)
		you.hp, you.cools.net = you.max, 0
		for _, other in world.beasts do -- остальные далеко и не мешают
			if other ~= you and other ~= beast and other.kind ~= "prey" and (other.x - you.x) ^ 2 + (other.z - you.z) ^ 2 < 60 ^ 2 then
				other.x, other.z = LAIR[1], LAIR[2]
			end
		end
		beast.x, beast.z, beast.hp, beast.stun = you.x, you.z - 9, beast.max * share, 0
		for step = 1, 120 do
			for _, event in Hunt.step(world, DT, { mx = 0, mz = 0, ax = 0, az = -1, net = step == 1, bite = step > 12 }) do
				if event.kind == "slip" or event.kind == "caught" or event.kind == "free" or event.kind == "fall" then
					return event.kind, event
				end
				assert(not (event.kind == "hurt" and event.beast == beast and beast.net), "зверя под сеткой ранили")
			end
		end
		return "нет ответа", nil
	end
	local panther = find("rival", "ShadowPanther")
	assert(Hunt.chance(world, panther) == 0, "здорового соперника уже можно поймать")
	assert(Hunt.chance(world, find("prey")) == nil, "мелочь ловится сеткой")
	local kind, event = cast(panther, 0.95)
	assert(kind == "slip" and event.why == "strong", `здоровый под сеткой: {kind}`)
	assert(you.cools.net <= Hunt.NET.again, "соскользнувшая сетка перезаряжается как брошенная впустую")
	local tries, before = 0, 0
	repeat
		tries += 1
		kind = cast(panther, 0.45)
		if kind == "free" then
			local chance = Hunt.chance(world, panther) :: number
			assert(chance > before, "после неудачи следующая сетка не вернее")
			before = chance
		end
	until kind ~= "free" or tries > 6
	assert(kind == "caught", `ослабленный под сеткой: {kind}`)
	assert(table.concat(world.pack, " ") == "AshWolf ShadowPanther", "пойманный не попал в отряд")
	assert(not table.find(world.beasts, panther), "пойманный остался на острове")
	you.hp = you.max / 2
	Hunt.swap(world, "ShadowPanther")
	assert(you.species == "ShadowPanther" and math.abs(you.hp / you.max - 0.5) < 1e-6, "не превратился в пойманного")
	for _ = 1, 12 / DT do
		you.hp = you.max
		Hunt.step(world, DT, { mx = 0, mz = 0, ax = 0, az = -1 })
	end
	assert(find("rival", "StoneGolem") and not find("rival", "ShadowPanther"), "на место пойманного не пришёл дикий голем")
	local boar = Hunt.new(dry, Rocks(Layout, "GreenHills"), HOME, LAIR, "AshWolf", { "AshWolf", "Sabertooth" })
	world, you = boar, boar.you
	assert(find("rival", "StoneGolem") and not find("rival", "Sabertooth"), "новая охота не помнит пойманных")
	you.level = Hunt.BOSS_AT
	Hunt.step(world, DT, { mx = 0, mz = 0, ax = 0, az = -1 })
	kind, event = cast(world.boss, 0.1)
	assert(kind == "slip" and event.why == "boss", `вепрь под сеткой: {kind}`)
	print("Сетка в порядке: здорового и вепря не держит, ослабленного ловит, в пойманного превращаемся")
end

-- Короткое нажатие посреди любого приёма должно сработать, как только приём закончится.
local function checkPress()
	local lost, all = {}, 0
	for hero in Hunt.heroes do
		for _, busy in { "bite", "heavy", "first", "second", "best" } do
			for _, press in { "heavy", "first", "second", "best" } do
				for share = 1, 9, 4 do
					if busy == press then
						continue
					end
					local world = Hunt.new(dry, Rocks(Layout, "GreenHills"), HOME, LAIR, hero)
					local you = world.you
					you.level, you.rage, you.hp = 7, 1, you.max
					for index = #world.beasts, 1, -1 do -- никто не мешает
						if world.beasts[index] ~= you then
							table.remove(world.beasts, index)
						end
					end
					local started, count, long, at = nil, 0, 0, 0
					for step = 1, 4 / DT do
						local input = { mx = 0, mz = 0, ax = 0, az = -1 } :: any
						input[busy] = step == 1
						input[press] = started ~= nil and step == at
						for _, event in Hunt.step(world, DT, input) do
							if event.kind == "skill" and event.use == busy and not started then
								started, long, you.rage = step, event.skill.long, 1
								at = step + math.max(1, math.floor(long * share / 10 / DT))
							elseif event.kind == "skill" and event.use == press then
								count += 1
								assert(step <= started + long / DT + 3, `{hero}: {press} посреди {busy} сработал слишком поздно`)
							end
						end
					end
					assert(started, `{hero}: {busy} не начался`)
					assert(count <= 1, `{hero}: одно нажатие {press} сработало {count} раза`)
					all += 1
					if count == 0 then
						lost[`{busy} → {press}`] = (lost[`{busy} → {press}`] or 0) + 1
					end
				end
			end
		end
	end
	local list = {}
	for name, count in lost do
		table.insert(list, `{name} {count}`)
	end
	assert(#list == 0, `нажатия пропали, всего проверено {all}: {table.concat(list, ", ")}`)
	print(`Нажатия в порядке: {all} раз нажали посреди другого приёма, ни одно не пропало`)
end

local function play(hero: string, skill: number)
	local world = Hunt.new(dry, Rocks(Layout, "GreenHills"), HOME, LAIR, hero)
	local think = brain(world, skill)
	local log = { levels = { 0 }, first = nil, idle = 0, rivals = 0, dodges = 0, smashed = 0, caught = 0, torn = 0, worst = 0, winds = 0, fight = 0, broken = 0, used = {} :: { [string]: number }, boss = nil :: number? }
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
			elseif event.kind == "caught" then
				log.caught += 1
			elseif event.kind == "free" then
				log.torn += 1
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

checkNet()
checkPress()
for _, hero in HEROES do
	local won, times, caught, name = 0, {}, 0, Hunt.heroes[hero].name
	local last = if args[2] or table.find(Hunt.order, hero) then TO else FROM
	local games = last - FROM + 1
	for game = FROM, last do
		math.randomseed(game)
		local skill = ({ 0.35, 0.6, 0.85 })[game % 3 + 1]
		local world, log = play(hero, skill)
		if world.won then
			won += 1
			table.insert(times, world.won)
		end
		caught += log.caught
		assert(#world.pack == 1 + log.caught, "отряд не сходится с пойманными")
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
				`{name}, сноровка {skill}: победа {clock(world.won)}, размер {world.best}, смертей {world.deaths}, добыто {world.kills}, соперников {log.rivals}, поймано {log.caught}, вырвалось {log.torn}, уворотов {log.dodges}, сбито {log.broken}, сломано {log.smashed}, первая добыча {clock(log.first)}, без драки {math.floor(log.idle)} с, самая долгая пауза {math.floor(log.worst)} с, замахов на игрока {log.winds}, в драках с крупными {math.floor(log.fight)} с, вепрь проснулся {clock(log.boss)}\n   рост: {table.concat(marks, " ")}\n   приёмы: {table.concat(uses, ", ")}`
			)
		end
	end
	table.sort(times)
	print(`{name}: охота в порядке. Робот победил вепря в {won} партиях из {games}, обычно на {clock(times[(#times + 1) // 2])}, поймал {caught}`)
	assert(games < 3 or won >= games * 0.5, "робот слишком редко доходит до победы")
	assert(caught > 0, "робот никого не поймал")
end
