-- Проба «Ты сам чудовище»: робот играет партии на настоящем острове, ловит сеткой и меряет темп охоты.
-- luau -O2 --codegen tests/trial_wolf.luau                          проверка: по 3 партии за тех, с кого начинают, по одной за пойманных
-- luau -O2 --codegen tests/trial_wolf.luau -a 1 15 show StoneGolem  подробный замер партий с 1 по 15 за голема
local Hunt = require("../trials/wolf/Hunt")
local Isle = require("../trials/common/Isle")
local Plaza = require("../trials/common/Plaza")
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
Isle.raise(Land, Layout)
Plaza.raise(Land, Layout)
local DT = 1 / 30
local LIMIT = 2700 -- дольше партию не ведём, секунд: слабому роботу поражения стоят времени

-- Остров для новой партии. bare: без деревьев и камней.
local function fresh(bare: boolean?)
	return Isle.place(if bare then {} else Rocks(Layout, Isle.id))
end
local dry, HOME = Isle.free, fresh(true).home

-- Дорога в обход реки, скал и деревьев: расстояние от цели по клеткам в 4 стада, робот идёт туда, где оно меньше.
local CELL, SIDE = 4, 260
local function cell(x: number, z: number): number
	return (x // CELL + SIDE // 2) * SIDE + z // CELL + SIDE // 2
end
local function middle(at: number): (number, number)
	return (at // SIDE - SIDE // 2 + 0.5) * CELL, (at % SIDE - SIDE // 2 + 0.5) * CELL
end
local land = table.create(SIDE * SIDE, false)
for i = 1, SIDE - 2 do
	for j = 1, SIDE - 2 do
		land[i * SIDE + j] = dry(middle(i * SIDE + j))
	end
end
local AROUND = { 1, -1, SIDE, -SIDE, SIDE + 1, SIDE - 1, 1 - SIDE, -1 - SIDE }
-- Где пройдёт и взрослый зверь: без преград.
local function passable(rocks): { boolean }
	local open = table.clone(land)
	for _, rock in rocks do
		local reach = rock.r + 4
		for x = rock.x - reach, rock.x + reach, 2 do
			for z = rock.z - reach, rock.z + reach, 2 do
				local cx, cz = middle(cell(x, z))
				if (cx - rock.x) ^ 2 + (cz - rock.z) ^ 2 < reach * reach then
					open[cell(x, z)] = false
				end
			end
		end
	end
	return open
end
local function guide(world)
	local open = passable(world.rocks)
	local field, goal, when = {}, 0, -9
	-- отвечает, в какую точку шагать сейчас
	return function(x: number, z: number, tx: number, tz: number): (number, number)
		local long, clear = math.sqrt((tx - x) ^ 2 + (tz - z) ^ 2), true
		for step = 2, long - 6, 3 do
			if not open[cell(x + (tx - x) * step / long, z + (tz - z) * step / long)] then
				clear = false
				break
			end
		end
		if clear then
			return tx, tz
		end
		local here, there = cell(x, z), cell(tx, tz)
		if world.time - when > (if math.abs(goal // SIDE - there // SIDE) + math.abs(goal % SIDE - there % SIDE) > 5 then 0.5 else 4) then
			goal, when, field = there, world.time, {}
			local queue, first, enough = {}, 1, math.huge
			for i = -2, 2 do
				for j = -2, 2 do
					field[there + i * SIDE + j] = 0
					table.insert(queue, there + i * SIDE + j)
				end
			end
			while first <= #queue and first < enough do
				local at = queue[first]
				first += 1
				if at == here then
					enough = first + 300 -- дошли до робота, дальше искать незачем
				end
				for index, side in AROUND do
					local next = at + side
					if (open[next] or next == here) and not field[next] and (index < 5 or (open[at + math.sign(side) * SIDE] and open[next - math.sign(side) * SIDE])) then
						field[next] = field[at] + 1
						table.insert(queue, next)
					end
				end
			end
		end
		local best, score = here, field[here] or math.huge
		for index, side in AROUND do
			local next = here + side
			if (field[next] or math.huge) < score and (index < 5 or (open[here + math.sign(side) * SIDE] and open[next - math.sign(side) * SIDE])) then
				best, score = next, field[next]
			end
		end
		return middle(best)
	end
end

-- Игрок средней руки: skill от 0 до 1, как часто замечает удар и уворачивается и как точно затягивает сетку.
local function brain(world, skill: number)
	local seen, tired, beat, press = {}, false, nil, 0
	local fears, fell, last = {}, 0, nil :: any -- кто сколько раз победил: после двух раз к нему не лезет
	local stuck, sx, sz = 0, 0, 0 -- сколько секунд топчется на месте
	local path = guide(world)
	local function toward(x: number, z: number): (number, number, number)
		local dx, dz = x - world.you.x, z - world.you.z
		local long = math.max(1e-3, math.sqrt(dx * dx + dz * dz))
		return dx / long, dz / long, long
	end
	return function()
		local you = world.you
		local input = { mx = 0, mz = 0, ax = you.fx, az = you.fz }
		if world.deaths > fell then
			fell = world.deaths
			if last then
				fears[last] = (fears[last] or 0) + 1
			end
		end
		local net = world.net
		if net and net.on then -- ждёт, пока кольцо сожмётся, и немного ошибается
			if net.lead > 0 then
				beat = nil
			elseif not beat then
				beat = true
				press = net.beat + (math.random() + math.random() + math.random() - 1.5) * (0.62 - 0.5 * skill)
			end
			input.net = beat ~= nil and net.time >= press
			return input
		end
		-- опасные круги и полосы под ногами. passed: сколько секунд уже видно, left: сколько осталось до удара
		local function threat(key, zone, low: boolean?, passed: number, left: number)
			if not Hunt.inside(zone, you) then
				return false
			end
			if not seen[key] then
				seen[key] = if math.random() < skill then passed + 0.2 + math.random() * 0.25 else math.huge
			end
			if passed <= seen[key] or (low and you.y == 0 and left > 0.15 and left < 0.7) then -- ждёт удобного мига для прыжка
				return false
			end
			if zone.shape == "line" then
				input.mx, input.mz = -zone.dz, zone.dx
			else
				input.mx, input.mz = toward(zone.x, zone.z)
				input.mx, input.mz = -input.mx, -input.mz
			end
			input.jump = low
			input.dash = not low
			return true
		end
		for _, beast in world.beasts do
			local act = beast.act
			if act and act.name == "wind" and threat(act, act.zone, act.way.low, act.time, act.long - act.time) then
				return input
			end
		end
		for _, danger in world.dangers do
			danger.seen = (danger.seen or 0) + DT
			if threat(danger, danger.zone, danger.way.low, danger.seen, danger.left) then
				return input
			end
		end
		-- ранен: отбегает и ждёт, пока заживёт
		tired = you.hp < you.max * (if tired then 0.75 else 0.3)
		if tired then
			local near, dx, dz = 40, 0, 0
			for _, beast in world.beasts do
				local x, z, away = toward(beast.x, beast.z)
				if beast ~= you and away < near then
					near, dx, dz = away, -x, -z
				end
			end
			if not dry(you.x + dx * 8, you.z + dz * 8) then
				dx, dz = -dz, dx
			end
			input.mx, input.mz, input.dash = dx, dz, near < 12
			if near < 40 then
				return input
			end
		end
		local best, score, bx, bz = nil, math.huge, 0, 0
		local crowd = 0 -- сколько врагов рядом: по толпе бьёт способностями
		for _, ember in world.embers do
			local _, _, away = toward(ember.x, ember.z)
			if away < 45 and away * 0.6 < score then
				best, score, bx, bz = ember, away * 0.6, ember.x, ember.z
			end
		end
		for _, beast in world.beasts do
			local _, _, away = toward(beast.x, beast.z)
			local ahead = beast.level - you.level
			crowd += if beast ~= you and away < 8 + 6 * Hunt.sizeOf(you) then 1 else 0
			local value = if beast.kind == "prey" and ahead <= 2 then away + 14 * math.max(0, -ahead - 1)
				elseif beast.kind == "rival" and ahead <= 1 and ((fears[beast] or 0) < 2 or you.level > beast.level) then away * 0.4
				elseif beast.kind == "rival" and beast.target == you then away * 0.8
				elseif beast.kind == "boss" and you.level >= Hunt.BOSS_AT then away * 0.2
				else math.huge
			if value < score then
				best, score, bx, bz = beast, value, beast.x, beast.z
			end
		end
		last = best
		if best then
			local dx, dz, away = toward(bx, bz)
			input.mx, input.mz, input.ax, input.az = dx, dz, dx, dz
			if away > 8 then
				input.mx, input.mz = toward(path(you.x, you.z, bx, bz))
			end
			stuck += DT
			if (you.x - sx) ^ 2 + (you.z - sz) ^ 2 > 4 ^ 2 then
				stuck, sx, sz = 0, you.x, you.z
			end
			if stuck > 6 and away > 8 then -- упёрся в дерево: обходит
				input.mx, input.mz = -dz, dx
				return input
			end
			if best.species then
				local size = Hunt.sizeOf(you)
				local shoots = Hunt.heroes[you.species].bite[1].way == "shot"
				input.bite = away < (if shoots then 20 + 7 * size else 6 + 7 * size)
				if best.kind == "prey" and crowd >= 3 then
					input.first = away < 6 + 6 * size
					input.second = away < 10 + 7 * size
				elseif best.kind ~= "prey" then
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
		input.net = prize ~= nil and Hunt.ripe(world, prize) == true and math.random() < 0.2
		return input
	end
end

-- От входа по земле можно дойти до каждого лагеря, до вепря и до обеих арок.
local function checkIsle()
	local place = fresh()
	local open = passable(place.rocks)
	local start = cell(place.home[1], place.home[2])
	local reached, queue, first = { [start] = true }, { start }, 1
	while first <= #queue do
		for index = 1, 4 do
			local next = queue[first] + AROUND[index]
			if open[next] and not reached[next] then
				reached[next] = true
				table.insert(queue, next)
			end
		end
		first += 1
	end
	local function check(name: string, x: number, z: number, near: number)
		local found = false
		for i = -near, near do
			for j = -near, near do
				found = found or reached[cell(x, z) + i * SIDE + j] == true
			end
		end
		assert(found, `{name} ({x}, {z}): не дойти от входа`)
	end
	for index, camp in place.camps do
		check(`лагерь {index}`, camp.x, camp.z, 1)
	end
	check("логово вепря", place.lair[1], place.lair[2], 1)
	for _, arch in Isle.ARCHES do
		check("арка", arch[1], arch[2], 3)
	end
	-- за скалами арены нет ям: куда бы в бою ни занесло, оттуда можно выйти к вепрю
	local lair, spots = place.lair, {}
	for x = -190, 96, 2 do -- вместе с подъёмом и землёй у подножия горы
		for z = -96, 130, 2 do
			local px, pz = lair[1] + x, lair[2] + z
			local free = place.dry(px, pz)
			for _, rock in if free then place.rocks else {} do
				free = free and (rock.x - px) ^ 2 + (rock.z - pz) ^ 2 > (rock.r + 2) ^ 2
			end
			spots[x * 1000 + z] = free or nil
		end
	end
	local walk, at = { 0 }, 1
	spots[0] = nil
	while walk[at] do
		for _, side in { 2000, -2000, 2, -2 } do
			if spots[walk[at] + side] then
				spots[walk[at] + side] = nil
				table.insert(walk, walk[at] + side)
			end
		end
		at += 1
	end
	for spot in spots do
		local x = math.round(spot / 1000)
		local z = spot - x * 1000
		assert(x * x + z * z > 86 ^ 2, `яма за скалами арены: ({lair[1] + x}, {lair[2] + z})`)
	end
	local levels = {}
	for _, camp in place.camps do
		levels[camp.level] = true
	end
	assert(#levels == 9, "на острове нет лагерей какого-то уровня")
	-- в логово не войти, пока вепрь спит
	local world = Hunt.new(fresh(), "AshWolf")
	local function walk(seconds: number): number -- от чаш у входа идёт прямо к вепрю. Отвечает, сколько не дошёл
		world.you.x, world.you.z, world.you.hp, world.wait = lair[1] - 110, lair[2], world.you.max, math.huge
		for _ = 1, seconds / DT do
			Hunt.step(world, DT, { mx = 1, mz = 0, ax = 1, az = 0, dash = true, jump = true })
			world.you.hp = world.you.max
		end
		return lair[1] - world.you.x
	end
	world.time = 100
	assert(walk(8) > 80, "вошёл в закрытое логово")
	world.you.level = Hunt.BOSS_AT
	assert(walk(8) < 60 and world.boss, "логово не открылось")
	print(`Остров в порядке: до всех {#place.camps} лагерей, вепря и арок можно дойти, предметов {#Layout.props}`)
end

-- На площади от места, где игрок появляется, можно дойти до каждого питомца и каждого портала.
local function checkPlaza()
	local STEP, HALF, BODY = 2, 75, 1.5
	local rocks = Rocks(Layout, Plaza.id)
	local function key(x: number, z: number): number
		return math.round(x / STEP) * 1000 + math.round(z / STEP)
	end
	local function free(x: number, z: number): boolean
		for _, rock in rocks do
			if (Plaza.X + x - rock.x) ^ 2 + (Plaza.Z + z - rock.z) ^ 2 < (rock.r + BODY) ^ 2 then
				return false
			end
		end
		return math.max(math.abs(x), math.abs(z)) < HALF and Land.height(Plaza.X + x, Plaza.Z + z) > 2
	end
	for _, side in Plaza.STARTS do
		assert(free(Plaza.ARRIVAL[1] + side, Plaza.ARRIVAL[2]), "игрок появляется внутри предмета")
	end
	local x, z = Plaza.ARRIVAL[1] // STEP * STEP, Plaza.ARRIVAL[2] // STEP * STEP
	local reached, queue, first = { [key(x, z)] = true }, { { x, z } }, 1
	while first <= #queue do
		for _, way in { { STEP, 0 }, { -STEP, 0 }, { 0, STEP }, { 0, -STEP } } do
			local i, j = queue[first][1] + way[1], queue[first][2] + way[2]
			if not reached[key(i, j)] and free(i, j) then
				reached[key(i, j)] = true
				table.insert(queue, { i, j })
			end
		end
		first += 1
	end
	local function check(name: string, px: number, pz: number, near: number)
		for _, spot in queue do
			if (spot[1] - px) ^ 2 + (spot[2] - pz) ^ 2 < near * near then
				return
			end
		end
		error(`{name}: не дойти`)
	end
	for index, seat in Plaza.SEATS do
		check(`питомец {index}`, seat[1], seat[2], 8)
	end
	for _, portal in Plaza.PORTALS :: { any } do
		check(`портал «{portal.title}»`, portal.x - Plaza.X, portal.z - Plaza.Z, 3)
	end
	print(`Площадь в порядке: до питомцев и порталов можно дойти, преград {#rocks}`)
end

-- Сетка по шагам: кого держит, кого нет, как её затягивают, что бывает после поимки и после неудачи.
local function checkNet()
	math.randomseed(7)
	local world, you
	local IDLE = { mx = 0, mz = 0, ax = 0, az = -1 }
	local function start(hero: string, pack: { string }?, ranks: { [string]: number }?)
		world = Hunt.new(fresh(), hero, pack, ranks)
		you = world.you
		world.wait = math.huge -- чужие не приходят
	end
	local function guest(species: string, rarity: number)
		local beast = Hunt.visit(world)
		beast.species, beast.rarity, beast.tough = species, rarity, Hunt.RARITY[rarity].tough
		beast.level, beast.max = you.level, Hunt.health(you.level) * beast.tough
		beast.hp = beast.max
		return beast
	end
	-- бросает в этого зверя и ждёт, чем кончится. share: сколько у него здоровья, miss: на столько секунд мимо такта
	local function cast(beast, share: number?, miss: number?): (string, any, number)
		you.hp, you.cools.net = you.max, 0
		for index = #world.beasts, 1, -1 do -- никто не мешает
			if world.beasts[index] ~= you and world.beasts[index] ~= beast then
				table.remove(world.beasts, index)
			end
		end
		beast.x, beast.z, beast.hp, beast.stun = you.x, you.z - 9, if share then beast.max * share else beast.hp, 0
		local pulls = 0
		for step = 1, 40 / DT do
			local net = world.net
			local pull = net and net.on and net.lead <= 0 and net.time >= net.beat + (miss or 0)
			for _, event in Hunt.step(world, DT, { mx = 1, mz = 0, ax = 0, az = -1, net = step == 1 or pull, bite = step > 12 }) do
				if event.kind == "slip" or event.kind == "caught" or event.kind == "free" or event.kind == "fall" then
					return event.kind, event, pulls
				elseif event.kind == "great" or event.kind == "good" or event.kind == "miss" then
					pulls += 1
				end
				assert(not (event.kind == "hurt" and beast.net), "пока держим сетку, кого-то ранили")
			end
		end
		return "нет ответа", nil, pulls
	end
	start("AshWolf")
	local panther = guest("ShadowPanther", 1)
	assert(Hunt.ripe(world, panther) == false, "здорового питомца уже можно поймать")
	for _, beast in world.beasts do
		assert(beast.kind ~= "prey" or Hunt.ripe(world, beast) == nil, "мелочь ловится сеткой")
	end
	local kind, event, pulls = cast(panther, 0.95)
	assert(kind == "slip" and event.why == "strong", `здоровый под сеткой: {kind}`)
	assert(you.cools.net <= Hunt.NET.again, "соскользнувшая сетка перезаряжается как брошенная впустую")
	kind = cast(panther, 0.2, -0.6)
	assert(kind == "free" and panther.hp > panther.max * 0.4, `после трёх промахов: {kind}`)
	for rarity, info in Hunt.RARITY do
		start("AshWolf")
		kind, event, pulls = cast(guest("ShadowPanther", rarity), 0.2, 0.01)
		assert(kind == "caught" and pulls == math.ceil(info.need / 2), `точные рывки, редкость {rarity}: {kind}, рывков {pulls}`)
		start("AshWolf")
		kind, event, pulls = cast(guest("ShadowPanther", rarity), 0.2, -0.2)
		assert(kind == "caught" and pulls == info.need, `неточные рывки, редкость {rarity}: {kind}, рывков {pulls}`)
	end
	assert(table.concat(world.pack, " ") == "AshWolf ShadowPanther" and world.ranks.ShadowPanther == 4, "пойманный не попал в отряд")
	assert(#world.beasts == 1, "пойманный остался на острове")
	-- такой же уже не нужен, а более редкий заменяет прежнего
	you.hp = you.max / 2
	Hunt.swap(world, "ShadowPanther")
	assert(you.species == "ShadowPanther" and math.abs(you.hp / you.max - 0.5) < 1e-6, "не превратился в пойманного")
	kind, event = cast(guest("ShadowPanther", 4), 0.2)
	assert(kind == "slip" and event.why == "own", `такой же под сеткой: {kind}`)
	start("AshWolf", { "AshWolf", "Cerberus" }, { AshWolf = 1, Cerberus = 1 })
	local before = you.max
	kind, event = cast(guest("AshWolf", 3), 0.2)
	assert(kind == "caught" and not event.fresh and #world.pack == 2 and world.ranks.AshWolf == 3 and you.max > before, `более редкий не заменил прежнего: {kind}`)
	-- нужного не убить, он падает без сил, а через время уходит насовсем
	for _, late in { false, true } do
		start("AshWolf")
		local bear = guest("FrostBear", 2)
		bear.x, bear.z, bear.hp = you.x, you.z - 7, 1
		local seen = {}
		for step = 1, 14 / DT do
			for _, item in Hunt.step(world, DT, { mx = 0, mz = 0, ax = bear.x - you.x, az = bear.z - you.z, bite = not bear.down }) do
				if item.beast == bear then
					seen[item.kind] = true
				end
			end
			if bear.down and not late then
				break
			end
		end
		assert(seen.down, "нужный питомец не упал без сил")
		if late then
			assert(seen.die and bear.dead, "лежит без сил вечно")
		else
			kind = cast(bear, nil, 0.01)
			assert(kind == "caught", `без сил под сеткой: {kind}`)
		end
	end
	start("AshWolf")
	you.level, world.time = Hunt.BOSS_AT, 100
	Hunt.step(world, DT, IDLE)
	kind, event = cast(world.boss, 0.1)
	assert(kind == "slip" and event.why == "boss", `вепрь под сеткой: {kind}`)
	print("Сетка в порядке: здорового, такого же и вепря не держит, ослабленного надо удержать, редкий заменяет обычного")
end

-- Уровень у каждого питомца свой и навсегда, а каждый следующий достаётся дольше.
local function checkLevels()
	for level = 2, Hunt.LAST do
		local now, before = Hunt.need(level) / Hunt.worth(level), Hunt.need(level - 1) / Hunt.worth(level - 1)
		assert(now > before + 6.9, `уровень {level} достаётся не дольше прежнего`)
		assert(level <= Hunt.BOSS_AT or now > before * 1.2, `после вепря уровень {level} слишком лёгкий`)
	end
	local world = Hunt.new(fresh(true), "AshWolf")
	local you = world.you
	you.level, you.food, world.pack, world.ranks.FrostBear, world.grown.FrostBear = 6, 11, { "AshWolf", "FrostBear" }, 2, { 3, 5 }
	Hunt.swap(world, "FrostBear")
	assert(you.level == 3 and you.food == 5 and math.abs(you.max - Hunt.health(3) * you.tough) < 1e-6, "у медведя не свой уровень")
	you.food = 7
	Hunt.swap(world, "AshWolf")
	assert(you.level == 6 and you.food == 11, "волк забыл свой уровень")
	Hunt.keep(world)
	world = Hunt.new(fresh(true), "FrostBear", world.pack, world.ranks, world.grown)
	assert(world.you.level == 3 and world.you.food == 7, "в новой охоте уровень пропал")
	Hunt.swap(world, "AshWolf")
	assert(world.you.level == 6, "в новой охоте пропал уровень остальных")
	print("Уровни в порядке: у каждого питомца свой, остаётся навсегда, каждый следующий дольше")
end

-- Поражение: упавшего сменяет другой, дикий уходит, а когда сменить некому, игрок встаёт у входа ослабленный.
local function checkDeath()
	math.randomseed(3)
	local world = Hunt.new(fresh(true), "AshWolf", { "AshWolf", "FrostBear", "Cerberus" }, { AshWolf = 1, FrostBear = 1, Cerberus = 1 }, { AshWolf = { 6, 50 }, FrostBear = { 3, 5 }, Cerberus = { 5, 0 } })
	local you = world.you
	world.wait = math.huge
	local function alone(...) -- на острове только игрок и эти звери
		local keep = { you, ... }
		for index = #world.beasts, 1, -1 do
			if not table.find(keep, world.beasts[index]) then
				table.remove(world.beasts, index)
			end
		end
	end
	local function run(seconds: number): { [string]: any }
		local seen = {}
		for _ = 1, seconds / DT do
			for _, event in Hunt.step(world, DT, { mx = 0, mz = 0, ax = 0, az = -1 }) do
				seen[event.kind] = event
			end
		end
		return seen
	end
	local function kill(by): { [string]: any }
		you.safe, you.burn, you.x, you.z = 0, { left = 1, by = by, power = 1e9, tick = 0 }, HOME[1], HOME[2] - 120
		return run(3.2)
	end
	local foe, other = Hunt.visit(world), nil
	repeat -- visit ставит где придётся, нужен второй подальше
		other = Hunt.visit(world)
	until other.species ~= foe.species
	local boss = Hunt.visit(world)
	boss.kind, boss.target = "boss", you
	alone(foe, other, boss)
	foe.x, foe.z, other.x, other.z, other.bored = HOME[1] + 20, HOME[2] - 120, HOME[1], HOME[2] - 20, math.huge
	boss.x, boss.z, boss.stun = world.lair[1], world.lair[2], 99
	local seen = kill(foe)
	assert(seen.die.quits[1] == foe and #seen.die.quits == 1, "уходит не тот, с кем бился игрок")
	assert(seen.gone and seen.gone.won and seen.gone.beast == foe and foe.dead and not table.find(world.beasts, foe), "победивший питомец не ушёл")
	assert(not other.dead and not boss.dead, "ушёл тот, кто не дрался, или вепрь")
	assert(seen.back.fell == "AshWolf" and you.species == "Cerberus" and you.level == 5 and you.hp == you.max, "упавшего сменил не самый взрослый или не полный сил")
	assert(world.grown.AshWolf[1] == 6 and math.abs(world.grown.AshWolf[2] - 35) < 1e-6, "упавший потерял не треть опыта или уровень")
	assert(Hunt.tired(world, "AshWolf") > 100 and Hunt.tired(world, "Cerberus") == 0, "упавший не отдыхает")
	alone()
	you.rage = 1
	kill(you)
	assert(you.species == "FrostBear" and Hunt.tired(world, "Cerberus") > 100, "второго упавшего не сменил последний")
	seen = kill(you)
	assert(you.species == "FrostBear" and not seen.back.fell and Hunt.tired(world, "FrostBear") == 0, "когда сменить некому, тот же питомец должен встать сам")
	assert(you.rage == 0 and you.hp < you.max * 0.6, "встал без потерь")
	assert((you.x - HOME[1]) ^ 2 + (you.z - HOME[2]) ^ 2 < 15 ^ 2, "встал не у входа")
	seen = run(125)
	assert(seen.rested and Hunt.tired(world, "AshWolf") == 0 and Hunt.tired(world, "Cerberus") == 0, "отдых не кончается")
	print("Поражение в порядке: упавший отдыхает, его сменяет другой, дикий уходит, вепрь остаётся")
end

-- Кто оказался внутри стоящего игрока, отступает, а игрок остаётся на месте.
local function checkInside()
	local world = Hunt.new(fresh(true), "AshWolf")
	local you, beast = world.you, Hunt.visit(world)
	beast.x, beast.z, beast.stun = you.x, you.z, 99
	for _ = 1, 1.2 / DT do
		Hunt.step(world, DT, { mx = 0, mz = 0, ax = 0, az = -1 })
	end
	assert(you.x == HOME[1] and you.z == HOME[2], "игрока сдвинули")
	assert(math.sqrt((beast.x - you.x) ^ 2 + (beast.z - you.z) ^ 2) > 3, "питомец стоит внутри игрока")
end

-- Особый удар любого питомца вплотную не убивает здорового игрока того же уровня.
local function checkSpecials()
	for species in Hunt.heroes do
		for rarity = 1, #Hunt.RARITY do
			local world = Hunt.new(fresh(true), "AshWolf")
			local you, beast = world.you, Hunt.visit(world)
			world.wait = math.huge
			for index = #world.beasts, 1, -1 do
				if world.beasts[index] ~= you and world.beasts[index] ~= beast then
					table.remove(world.beasts, index)
				end
			end
			beast.species, beast.rarity, beast.tough, beast.level = species, rarity, Hunt.RARITY[rarity].tough, 4
			you.level, you.max, you.hp = 4, Hunt.health(4) * you.tough, Hunt.health(4) * you.tough
			beast.max, beast.hp, beast.turn, beast.cool = Hunt.health(4) * beast.tough, Hunt.health(4) * beast.tough, 12, 0
			beast.x, beast.z, beast.brave, beast.target = you.x, you.z - 7, math.huge, you
			local blows = 0
			for _ = 1, 3 / DT do
				local one = 0
				for _, event in Hunt.step(world, DT, { mx = 0, mz = 0, ax = 0, az = -1 }) do
					one += if event.kind == "hurt" and event.beast == you then 1 else 0
				end
				assert(one <= 1, `{species}: один миг ранит {one} раз`)
				blows += one
			end
			assert(blows > 0, `{species} редкости {rarity} не попал в стоящего вплотную`)
			assert(not you.dead, `{species} редкости {rarity} убил здорового одним особым ударом, ран {blows}`)
		end
	end
	print("Особые удары в порядке: здорового с одного раза не убивают")
end

-- Игрок проходит сквозь толпу и никого не сдвигает.
local function checkCrowd()
	local world = Hunt.new(fresh(true), "AshWolf")
	local you = world.you
	local wall = {}
	for _, beast in world.beasts do
		if beast.kind == "prey" and #wall < 9 then
			table.insert(wall, beast)
		end
	end
	for index, beast in wall do
		beast.x, beast.z = you.x + (index - 5) * 3.2, you.z - 12
	end
	for _, beast in world.beasts do
		beast.stun = if beast ~= you then 99 else 0
	end
	local places = {}
	for step = 1, 1.6 / DT do
		if step == 10 then
			for index, beast in wall do
				places[index] = { beast.x, beast.z }
			end
		end
		Hunt.step(world, DT, { mx = 0, mz = -1, ax = 0, az = -1 })
	end
	assert(you.z < HOME[2] - 20, "толпа не пропустила игрока")
	for index, beast in wall do
		assert(math.abs(beast.x - places[index][1]) + math.abs(beast.z - places[index][2]) < 0.1, "игрок сдвинул зверя")
	end
	print("Толпа в порядке: игрок проходит насквозь и никого не толкает")
end

-- Метеорит волка: на охоте вместо бури, бьёт толпу, а не одиночку, волка в это время не ранить. В бою двоих его нет.
-- Кого ударили, тот отвечает, даже далеко от лагеря. Рудокопы первыми не нападают.
local function checkTemper()
	for _, species in Hunt.prey do
		for _, far in { 5, 70 } do
			local world = Hunt.new(fresh(true), "AshWolf")
			local you, beast = world.you, nil
			for index = #world.beasts, 1, -1 do
				local one = world.beasts[index]
				if one ~= you then
					if not beast and one.kind == "prey" then
						beast = one
					else
						table.remove(world.beasts, index)
					end
				end
			end
			world.wait = math.huge
			beast.species, beast.level, beast.max, beast.hp = species, 1, 1e5, 1e5
			beast.x, beast.z = you.x, you.z - 12
			beast.herd.camp = { x = beast.x, z = beast.z - far }
			local function wait(seconds: number, hit: boolean): number
				local hurts = 0
				for step = 1, seconds / DT do
					for _, event in Hunt.step(world, DT, { mx = 0, mz = 0, ax = 0, az = -1, bite = hit and step % 20 == 1 }) do
						hurts += if event.kind == "hurt" and event.beast == you then 1 else 0
					end
				end
				return hurts
			end
			local first = wait(5, false)
			if Hunt.kinds[species].peace then
				assert(first == 0, `{species} напал первым`)
			elseif far < 50 then
				assert(first > 0, `{species} не заметил игрока`)
			end
			beast.x, beast.z = you.x, you.z - 5
			beast.hp = beast.max
			assert(wait(6, true) > 0, `{species} в {far} шагах от лагеря не ответил на удары`)
			assert(beast.hp < beast.max, `{species}: робот не попал`)
		end
	end
	print("Характер в порядке: кого ударили, тот дерётся, рудокопы первыми не нападают")
end

-- Ультимейт со сценкой: бьёт толпу, а не одиночку, и сразу. У дрейка волна накрывает и тех, кто стоит по дороге.
local function checkScene(hero: string)
	local world = Hunt.new(fresh(), hero)
	local you = world.you
	you.level, you.rage = 7, 1
	local crowd, lone, near = {}, nil, nil
	for index = #world.beasts, 1, -1 do
		local beast = world.beasts[index]
		if beast ~= you and beast.kind == "prey" and not near then
			if #crowd < 4 then -- толпа впереди и чуть сбоку
				table.insert(crowd, beast)
				beast.x, beast.z = you.x + 9 + #crowd, you.z - 17 - #crowd % 2
			elseif not lone then
				lone = beast -- этот ближе, но один и за спиной
				beast.x, beast.z = you.x - 4, you.z + 21
			else
				near = true
				table.remove(world.beasts, index)
			end
		elseif beast ~= you then
			table.remove(world.beasts, index)
		end
	end
	local struck, skilled, alive = 0, nil, lone.hp
	for step = 1, 2.5 / DT do
		for _, event in Hunt.step(world, DT, { mx = 0, mz = 0, ax = 0, az = -1, best = step == 1 }) do
			if event.kind == "skill" and event.use == "best" then
				skilled = event.skill
				assert(step == 1, `{hero}: сценка началась не сразу`)
				assert(event.act.wave == 0, "удар раньше сценки")
			elseif event.kind == "hit" and event.skill == skilled then
				assert(step == 2, `удар на шаге {step}: после сценки он должен быть сразу`)
				struck += event.touched
			end
		end
		if you.act and you.act.name == "scene" then
			assert(you.hp == you.max, `{hero}: ранили посреди сценки`)
		end
	end
	assert(skilled and skilled.way == "scene", `{hero}: на охоте нет сценки`)
	assert(struck == #crowd, `{hero}: сценка задела {struck} из {#crowd}`)
	assert(lone.hp == alive, `{hero}: сценка выбрала одиночку`)
	assert(you.act == nil and you.rage < 1, `{hero}: сценка не кончилась`)
	assert(Hunt.best(Hunt.ring(fresh()), hero) == Hunt.heroes[hero].best, "в бою двоих не должно быть сценки")
	print(`{hero}: ультимейт со сценкой в порядке, бьёт толпу сразу после неё, в бою двоих его нет`)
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
					local world = Hunt.new(fresh(), hero)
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
	local world = Hunt.new(fresh(), hero)
	local think = brain(world, skill)
	local log = { levels = { 0 }, first = nil, idle = 0, rivals = 0, dodges = 0, smashed = 0, caught = 0, torn = 0, came = 0, ranks = {} :: { number }, downs = 0, prey = 0, duel = {} :: { [any]: { number } }, duels = {} :: { string }, worst = 0, winds = 0, fight = 0, broken = 0, used = {} :: { [string]: number }, boss = nil :: number? }
	local quiet = 0
	while world.time < LIMIT and not world.won do
		quiet += DT
		if world.you.species ~= hero and Hunt.tired(world, hero) == 0 and not world.you.dead and not (world.net and world.net.on) then
			Hunt.swap(world, hero) -- свой отдохнул
		end
		for _, event in Hunt.step(world, DT, think()) do
			if event.kind == "die" and event.by == world.you then
				log.first = log.first or world.time
				if event.beast.kind == "rival" then
					log.rivals += 1
				else
					log.prey += 1
				end
			elseif event.kind == "grow" and event.beast == world.you then
				log.levels[world.you.level] = log.levels[world.you.level] or world.time
			elseif event.kind == "dodge" then
				log.dodges += 1
			elseif event.kind == "caught" then
				log.caught += 1
				table.insert(log.ranks, event.beast.rarity)
				table.insert(log.duels, `{math.floor(log.duel[event.beast][1])}`)
			elseif event.kind == "appear" then
				log.came += 1
			elseif event.kind == "down" then
				log.downs += 1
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
				local other = if event.by == world.you then event.beast else event.by
				if other.kind == "rival" then -- сколько секунд длится бой с этим питомцем
					local duel = log.duel[other] or { 0, world.time }
					log.duel[other] = { duel[1] + math.min(5, world.time - duel[2]), world.time }
				end
				if event.by ~= world.you or event.beast.kind ~= "prey" then
					log.fight += math.min(quiet, 2)
				end
				log.worst, quiet = math.max(log.worst, quiet), 0
			end
		end
		if quiet > 6 then
			log.idle += DT
		end
		local wild = 0
		for _, beast in world.beasts do
			assert(beast.x == beast.x and dry(beast.x, beast.z), `{beast.species} оказался в воде`)
			assert(beast.fx ~= 0 or beast.fz ~= 0, "зверь потерял направление")
			assert(beast.hp > 0 and beast.hp <= beast.max + 1e-6, "здоровье вне границ")
			wild += if beast.kind == "rival" then 1 else 0
		end
		assert(#world.beasts < 8 * #world.camps and wild <= 2, "зверей становится всё больше")
		assert(#world.shots < 20 and #world.pools < 4 and #world.dangers < 30, "снаряды не исчезают")
		assert(world.you.rage >= 0 and world.you.rage <= 1, "шкала ультимейта вне границ")
	end
	return world, log
end

local function clock(seconds: number?): string
	return if seconds then string.format("%d:%02d", seconds // 60, seconds % 60) else "нет"
end

checkIsle()
checkPlaza()
checkLevels()
checkNet()
checkInside()
checkDeath()
checkSpecials()
checkCrowd()
checkTemper()
for hero, kit in Hunt.heroes do
	if kit.scene then
		checkScene(hero)
	end
end
checkPress()
local total, victories = 0, 0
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
		assert(#world.pack <= 1 + log.caught, "отряд не сходится с пойманными")
		assert(log.first and log.first < 25, "первая добыча далеко")
		for _, use in { "bite", "heavy", "first", "second", "best" } do
			assert(log.used[use], `{name}: ни разу не пригодился приём {use}`)
		end
		if SHOW then
			local marks, uses = {}, {}
			for level = 2, 13 do
				table.insert(marks, clock(log.levels[level]))
			end
			for use, count in log.used do
				table.insert(uses, `{use} {count}`)
			end
			print(
				`{name}, сноровка {skill}: победа {clock(world.won)}, уровень {world.best}, смертей {world.deaths}, добыто мелочи {log.prey}, питомцев {log.rivals}, приходило питомцев {log.came}, упало без сил {log.downs}, поймано {log.caught} (редкости {table.concat(log.ranks, " ")}, бои по {table.concat(log.duels, " ")} с), вырвалось {log.torn}, уворотов {log.dodges}, сбито {log.broken}, сломано {log.smashed}, первая добыча {clock(log.first)}, без драки {math.floor(log.idle)} с, самая долгая пауза {math.floor(log.worst)} с, замахов на игрока {log.winds}, в драках с крупными {math.floor(log.fight)} с, вепрь проснулся {clock(log.boss)}\n   рост: {table.concat(marks, " ")}\n   приёмы: {table.concat(uses, ", ")}`
			)
		end
	end
	table.sort(times)
	print(`{name}: охота в порядке. Робот победил вепря в {won} партиях из {games}, обычно на {clock(times[(#times + 1) // 2])}, поймал {caught}`)
	if games > 1 then
		total, victories = total + games, victories + won
	end
	assert(games < 2 or caught > 0, "робот никого не поймал")
end
-- Судим по всем партиям вместе: обычно побеждают в четырёх из пяти, а по трём партиям одного питомца решал бы случай.
-- На разных компьютерах жребий один, но синусы чуть разные, и партии идут по-разному.
assert(total < 6 or victories >= total * 0.5, `робот слишком редко доходит до победы: {victories} из {total}`)
