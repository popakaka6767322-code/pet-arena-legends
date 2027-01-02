-- Бой двух питомцев на арене: раунды, счёт, соперник-компьютер и то, что сервер и игроки говорят друг другу.
-- Сами удары и движение те же, что на охоте: их считает Hunt.luau. Без Roblox API, чтобы бои играл робот из tests/.
--
-- Раны, счёт и место бойцов решает сервер (Bout.new, Bout.tick). Игрок шлёт ему кадры: что нажато и сколько длился кадр.
-- Чтобы питомец слушался сразу, игрок считает те же кадры и у себя (Bout.join, Bout.play). Сервер отвечает снимком: каким
-- боец был после такого-то кадра. Игрок ставит бойца так и повторяет кадры, которых сервер ещё не видел.
return function(Hunt)
	local Bout = {}

	Bout.WINS = 2 -- столько раундов надо выиграть
	Bout.LONG = 80 -- раунд не дольше, секунд: потом побеждает тот, у кого осталась большая доля здоровья
	local READY, OVER = 3, 3.2 -- отсчёт перед раундом и отдых после него
	local TOUGH = 14 -- во столько раз бойцы крепче, чем на охоте, на первом уровне
	local FADE = 1.24 / 1.3 -- и насколько меньше с каждым уровнем: здоровье растёт быстрее укуса, а раунд должен длиться одинаково
	local OPEN = 5 -- ниже этого уровня в бою никто не бывает: открыты все приёмы
	local ELDER, MOST = 0.01, 0.05 -- настолько старший сильнее за каждый уровень разницы и не больше чем настолько
	-- Насколько вид сильнее в бою один на один, чем на охоте. Подобрано роботом, чтобы никто не побеждал всегда.
	Bout.FIT = {
		AshWolf = 1,
		StoneGolem = 0.89,
		RiverDrake = 0.91,
		ShadowPanther = 1.17,
		Sabertooth = 1.06,
		StormGriffin = 1.14,
		Cerberus = 0.98,
		FrostBear = 1.04,
		RuneRhino = 0.85,
	} :: { [string]: number }
	-- Компьютер трёх сложностей. Здоровье и раны у него честные, отличается только то, как он играет.
	-- skill: как точно целится и как часто уходит от ударов. late: на сколько секунд позже видит соперника. burst: сколько секунд подряд
	-- наседает, rest: сколько потом отдыхает и не бьёт. slip: как часто тратит приём впустую. gain: сколько опыта за победу, доля уровня.
	Bout.BOTS = {
		{ name = "Лёгкий", short = "лёгкий", about = "медлит и часто промахивается", skill = 0.1, late = 0.45, burst = { 1.6, 3 }, rest = { 1.4, 2.4 }, slip = 0.3, gain = 0.08 },
		{ name = "Обычный", short = "обычный", about = "нападает, но устаёт и ошибается", skill = 0.3, late = 0.32, burst = { 2.5, 4.5 }, rest = { 0.9, 1.6 }, slip = 0.15, gain = 0.12 },
		{ name = "Трудный", short = "трудный", about = "быстрый, почти не отдыхает", skill = 0.5, late = 0.2, burst = { 4, 7 }, rest = { 0.5, 0.9 }, slip = 0.05, gain = 0.18 },
	}
	local DRAWS = 2 -- столько раундов можно переиграть при ничьей
	local LATE = 0.35 -- насколько старое место соперника сервер примет от игрока
	Bout.BACK = 0.1 -- на столько секунд игрок видит соперника в прошлом, чтобы тот шёл ровно

	local of, girth, sizeOf = Hunt.of, Hunt.girth, Hunt.sizeOf
	local BUTTONS = { "best", "second", "first", "heavy", "bite", "dash", "jump", "auto" }

	local function flat(x: number, z: number): (number, number, number)
		local long = math.sqrt(x * x + z * z)
		if long < 1e-4 then
			return 0, 0, 0
		end
		return x / long, z / long, long
	end

	-- Уровень в бою один на двоих, по старшему, а старший ещё и чуть сильнее. Редкость действует полностью.
	function Bout.match(sides)
		local a, b = sides[1], sides[2]
		local top = math.max(a.level, b.level, OPEN)
		for _, side in sides do
			side.fight, side.edge = top, 1 + math.clamp((side.level * 2 - a.level - b.level) * ELDER, 0, MOST)
		end
	end

	local function enlist(world, side)
		local beast = Hunt.enlist(world, side.species, side.fight, side.rank, {
			gift = side.edge * (Bout.FIT[side.species] or 1),
			tough = TOUGH * FADE ^ (side.fight - 1),
		})
		beast.name = side.name
		return beast
	end
	local function stand(place, beast, index: number)
		local start = place.starts[index]
		beast.x, beast.z, beast.fx, beast.fz = start[1], start[2], start[3], start[4]
		beast.y, beast.vx, beast.vz, beast.kx, beast.kz = 0, 0, 0, 0, 0
		beast.act, beast.hop, beast.next, beast.flee, beast.burn, beast.dead = nil, nil, nil, nil, nil, false
		beast.stun, beast.slow, beast.safe, beast.firm = 0, 0, 0, 0
		beast.hp = beast.max
		local rage = beast.rage -- ультимейт копится весь бой
		Hunt.arm(beast)
		beast.rage = rage
	end
	local function still(input, beast)
		return { mx = 0, mz = 0, ax = input.ax or beast.fx, az = input.az or beast.fz }
	end

	-- Сервер

	-- place: { dry, rocks, starts = { { x, z, куда смотрит: fx, fz }, ... } }
	-- sides: двое { species, level, rank, name, bot = строка из Bout.BOTS, если это компьютер }
	function Bout.new(place, sides)
		local world = Hunt.ring(place)
		Bout.match(sides)
		local bout = {
			world = world,
			place = place,
			sides = sides,
			heroes = { enlist(world, sides[1]), enlist(world, sides[2]) },
			brains = {},
			phase = "wait", -- wait, ready, fight, over, end
			left = 0,
			round = 0,
			draws = 0,
			wins = { 0, 0 },
			champion = 0,
			queue = { {}, {} } :: { { any } }, -- кадры игроков, которые ещё не посчитаны
			purse = { 0, 0 }, -- сколько секунд кадров можно посчитать: быстрее настоящего времени никто не живёт
			silent = { 0, 0 }, -- сколько секунд от игрока ничего нет
			done = { 0, 0 }, -- сколько кадров посчитано
			past = { {}, {} } :: { { any } }, -- где бойцы были только что
		} :: any
		for index, side in sides do
			stand(place, bout.heroes[index], index)
			if side.bot then
				bout.brains[index] = Bout.brain(bout, index, side.bot)
			end
		end
		return bout
	end

	local function phase(bout, name: string, left: number, more)
		bout.phase, bout.left = name, left
		bout.world.mute = name ~= "fight"
		local event = more or {}
		event.kind, event.phase, event.left, event.round, event.wins = "phase", name, left, bout.round, { bout.wins[1], bout.wins[2] }
		table.insert(bout.world.events, event)
	end
	local function start(bout)
		bout.round += 1
		for index, hero in bout.heroes do
			stand(bout.place, hero, index)
			table.clear(bout.past[index])
		end
		for _, list in { bout.world.shots, bout.world.pools } do
			for _, item in list do
				item.gone = true
			end
			table.clear(list)
		end
		phase(bout, "ready", READY)
	end

	-- Оба игрока на арене: бой начинается.
	function Bout.begin(bout)
		if bout.phase == "wait" then
			start(bout)
		end
	end
	-- Игрок вышел: победа другому.
	function Bout.quit(bout, index: number)
		if bout.phase ~= "end" then
			bout.champion = 3 - index
			phase(bout, "end", 0, { quit = index })
		end
	end

	local function between(list: { any }, time: number): any
		for index = #list, 1, -1 do
			local a, b = list[index], list[index + 1]
			if a.time <= time then
				if not b then
					return a
				end
				local share = (time - a.time) / (b.time - a.time)
				local mixed = { time = time }
				for key, value in a do
					mixed[key] = if key == "time" then time elseif type(value) == "number" then value + (b[key] - value) * share else value
				end
				return mixed
			end
		end
		return list[1]
	end

	-- Один кадр игрока. see: какое время соперника он видел на экране. Сервер проверяет удар по этому месту.
	local function command(bout, index: number, input, dt: number, see: number?)
		local world, me, foe = bout.world, bout.heroes[index], bout.heroes[3 - index]
		if bout.phase ~= "fight" and bout.phase ~= "over" then
			input = still(input, me)
		end
		local x, z, y, vx, vz = foe.x, foe.z, foe.y, foe.vx, foe.vz
		local was = see and between(bout.past[3 - index], math.clamp(see, world.time - LATE, world.time))
		if was then
			foe.x, foe.z, foe.y, foe.vx, foe.vz = was.x, was.z, was.y, was.vx, was.vz
		end
		Hunt.fighter(world, me, input, dt)
		foe.x, foe.z, foe.y, foe.vx, foe.vz = x, z, y, vx, vz
	end

	-- Пришли кадры от игрока.
	function Bout.receive(bout, index: number, frames: { any })
		for _, frame in frames do
			if #bout.queue[index] < 240 then
				table.insert(bout.queue[index], frame)
			end
		end
	end

	-- Шаг боя. Возвращает, что случилось.
	function Bout.tick(bout, dt: number): { any }
		local world = bout.world
		local early = world.events -- то, что случилось между шагами: начало боя, выход игрока
		world.events = {}
		world.time += dt
		for index, hero in bout.heroes do
			local brain = bout.brains[index]
			if brain then
				command(bout, index, brain(dt), dt)
				continue
			end
			local queue = bout.queue[index]
			bout.purse[index] = math.min(bout.purse[index] + dt, 0.5)
			bout.silent[index] += dt
			while queue[1] and bout.purse[index] >= queue[1].dt - 0.01 do
				local frame = table.remove(queue, 1)
				bout.purse[index] -= frame.dt
				bout.silent[index] = 0
				bout.done[index] += 1
				command(bout, index, frame, frame.dt, frame.see)
			end
			if bout.silent[index] > 0.5 then -- связь пропала: стоит на месте, но часы идут
				command(bout, index, still({}, hero), dt)
			end
		end
		Hunt.shots(world, dt)
		Hunt.pools(world, dt)
		for index, hero in bout.heroes do
			local past = bout.past[index]
			table.insert(past, { time = world.time, x = hero.x, z = hero.z, y = hero.y, vx = hero.vx, vz = hero.vz })
			if past[1].time < world.time - LATE - 0.2 then
				table.remove(past, 1)
			end
		end

		bout.left = math.max(0, bout.left - dt)
		local a, b = bout.heroes[1], bout.heroes[2]
		if bout.phase == "ready" and bout.left == 0 then
			phase(bout, "fight", Bout.LONG)
		elseif bout.phase == "fight" and (a.dead or b.dead or bout.left == 0) then
			local first, second = if a.dead then 0 else a.hp / a.max, if b.dead then 0 else b.hp / b.max
			local winner = if math.abs(first - second) < 1e-3 then 0 elseif first > second then 1 else 2
			if winner == 0 then
				bout.draws += 1
				if bout.draws > DRAWS then
					winner = math.random(2)
				end
			end
			if winner > 0 then
				bout.wins[winner] += 1
			end
			phase(bout, "over", OVER, { winner = winner, late = not (a.dead or b.dead) })
		elseif bout.phase == "over" and bout.left == 0 then
			if math.max(bout.wins[1], bout.wins[2]) >= Bout.WINS then
				bout.champion = if bout.wins[1] > bout.wins[2] then 1 else 2
				phase(bout, "end", 0)
			else
				start(bout)
			end
		end
		table.move(world.events, 1, #world.events, #early + 1, early)
		world.events = {}
		return early
	end

	-- Соперник-компьютер: возвращает, что он нажал бы сейчас. style: строка из Bout.BOTS или просто skill от 0 до 1, тогда
	-- он не отдыхает и видит всё сразу (так бьются роботы в проверках).
	function Bout.brain(bout, index: number, style: any): (number) -> any
		local skill = if type(style) == "number" then style else style.skill
		local human = type(style) == "table"
		local function roll(pair: { number }): number
			return pair[1] + math.random() * (pair[2] - pair[1])
		end
		local time, trail, press, tired = 0, {}, if human then roll(style.burst) else 0, 0
		local side, turn, wait, seen, react, off, back = 1, 0, 0, nil, 0, 0, 0
		local held = {} -- кнопка нажимается и отпускается, как у человека
		return function(dt: number)
			local me, foe = bout.heroes[index], bout.heroes[3 - index]
			local hero, size = Hunt.heroes[me.species], sizeOf(me)
			if human then -- видит соперника таким, каким тот был чуть раньше
				time += dt
				table.insert(trail, setmetatable({ at = time, x = foe.x, z = foe.z, act = foe.act or false }, { __index = foe }) :: any)
				while trail[2] and trail[2].at <= time - style.late do
					table.remove(trail, 1)
				end
				foe = trail[1]
			end
			local dx, dz, away = flat(foe.x - me.x, foe.z - me.z)
			local input = { mx = 0, mz = 0, ax = if away == 0 then me.fx else dx, az = if away == 0 then me.fz else dz } :: any
			if bout.phase ~= "fight" or me.dead or foe.dead then
				return input
			end
			local gap = away - girth(foe)
			turn -= dt
			wait -= dt
			react -= dt
			back -= dt
			if turn <= 0 then
				turn, side, off = 0.7 + math.random() * 1.1, if math.random() < 0.5 then 1 else -1, (math.random() - 0.5) * (1.1 - skill) * 0.7
				if math.random() < 0.22 then
					back = 0.5 + math.random() * 0.5 -- иногда отходит: так бой не превращается в толкотню
				end
			end
			local cos, sin = math.cos(off), math.sin(off)
			input.ax, input.az = input.ax * cos - input.az * sin, input.ax * sin + input.az * cos

			local shoots, far = hero.bite[1].way == "shot", Hunt.heroes[foe.species].bite[1].way == "shot"
			local near = if shoots then of(hero.bite[1].far, size) * 0.55 else of(hero.bite[1].reach or hero.bite[1].radius, size) * 0.8
			-- куда идти
			if human and tired > 0 then
				tired -= dt
				if tired <= 0 then
					press = roll(style.burst)
				end
			elseif human and gap < near * 1.8 then
				press -= dt
				if press <= 0 then -- выдохся
					tired = roll(style.rest)
				end
			end
			local ahead = if tired > 0 then (if gap < near * 1.6 then -0.5 else 0) elseif back > 0 then -0.7 elseif gap > near * 1.25 then 1 elseif gap < near * (if shoots then 0.55 else 0.3) then -0.8 else 0.1
			local across = if gap > near * 2.5 then 0.25 else 0.8
			input.mx, input.mz = flat(dx * ahead - dz * side * across, dz * ahead + dx * side * across)
			local mx, mz = input.mx, input.mz
			if not bout.place.dry(me.x + mx * 7, me.z + mz * 7) then -- упёрся в край
				side = -side
				input.mx, input.mz = flat(dx * 0.6 - dz * side * across, dz * 0.6 + dx * side * across)
			end

			-- увидел замах: через миг уходит рывком в сторону
			local act = foe.act
			if act and act ~= seen and act.skill and act.wave == 0 then
				seen = act
				react = if tired <= 0 and math.random() < 0.25 + 0.6 * skill and (act.skill.heavy or act.skill.way == "breath") then 0.3 - 0.16 * skill else -1
			end
			local scare = act and act == seen and act.skill and of(act.skill.reach or act.skill.ahead or act.skill.radius or { 5, 4 }, sizeOf(foe)) + 4 or 0
			if react > 0 and react <= dt and act == seen and me.cools.dash <= 0 and (gap < scare or act.skill.far) then
				input.mx, input.mz = -dz * side, dx * side
				input.dash = true
				return input
			elseif tired > 0 then -- стоит открытым: бейте
				table.clear(held)
				input.mx, input.mz = input.mx * 0.7, input.mz * 0.7
				return input
			elseif gap > near * (if far then 1.5 else 3.2) and me.cools.dash <= 0 and not shoots and math.random() < dt * (if far then 5 else 1.5) then
				input.mx, input.mz = dx, dz
				input.dash = true
			end

			-- чем бить
			local function good(name: string): boolean
				local move = hero[name]
				if me.cools[name] > 0 or me.level < (Hunt.UNLOCK[name] or 1) or (name == "best" and me.rage < 1) then
					return false
				end
				if human and name ~= "best" and gap < near * 3 and math.random() < style.slip * 0.3 then -- поторопился: не достанет
					return true
				end
				local way = move.way
				if way == "leap" then
					return gap > 5 and away < of(move.far, size) + of(move.radius, size) * 0.5
				elseif way == "breath" or way == "swing" then
					return gap < of(move.reach, size) * 0.85 + (if move.slide then of(move.slide, size) * 0.5 else 0)
				elseif way == "ring" then
					return gap < of(move.radius, size) * 0.85
				elseif way == "line" then
					return gap < of(move.ahead, size) * 0.85
				elseif way == "shot" then
					return gap < of(move.far, size) * 0.85
				end
				return gap < (if move.far then of(move.far, size) * 0.7 else 0) + of(move.radius, size) * 0.8 -- буря и водоворот
			end
			if wait <= 0 and not me.act then
				for _, name in { "best", "second", "first", "heavy" } do
					if good(name) and not held[name] and math.random() < 0.55 then
						input[name], held[name] = true, true
						wait = 0.25 + math.random() * (1.3 - skill)
						return input
					end
				end
				wait = 0.12
			end
			table.clear(held)
			input.bite = back <= 0 and gap < near * (if shoots then 1.5 else 1.35)
			return input
		end
	end

	-- Разговор сервера с игроком

	local FIELDS = { "x", "z", "y", "fx", "fz", "vx", "vz", "kx", "kz", "hp", "safe", "stun", "slow", "fury", "guard", "chain", "combo", "rage", "acts" }
	local COOLS = { "best", "second", "first", "heavy", "bite", "dash", "jump" }
	local SEEN = { "x", "z", "y", "fx", "fz", "vx", "vz", "hp", "slow", "stun", "guard", "fury" } -- что видно про соперника
	local ACT = { "time", "dx", "dz", "speed", "wave", "tick", "far", "slide", "high" }

	local function skillOf(beast, use: string, combo: number)
		local move = Hunt.heroes[beast.species][use]
		return if use == "bite" then move[combo] else move
	end

	-- Снимок боя для игрока index: время, сколько его кадров посчитано, он сам целиком и соперник. Одни числа подряд.
	function Bout.snap(bout, index: number): { number }
		local me, foe = bout.heroes[index], bout.heroes[3 - index]
		local list = { bout.world.time, bout.done[index] } :: { number }
		local function put(value: any)
			table.insert(list, if type(value) == "number" then value elseif value then 1 else 0)
		end
		for _, key in SEEN do
			put(foe[key])
		end
		put(foe.burn)
		for _, key in FIELDS do
			put(me[key])
		end
		for _, name in COOLS do
			put(me.cools[name])
		end
		put(me.burn)
		put(me.dead)
		put(me.flee)
		put(table.find(Hunt.ORDER, me.next) or 0)
		local keys = 0
		for bit, name in Hunt.ORDER do
			keys += if me.keys[name] then 2 ^ bit else 0
		end
		put(keys)
		put(if me.hop then me.hop.time else -1)
		local act = me.act
		if act then
			put(act.id)
			put(if act.name == "dash" then 0 else table.find(Hunt.ORDER, act.use))
			put(act.met and next(act.met))
			for _, key in ACT do
				put(act[key])
			end
		end
		return list
	end

	local EPISODES = { skill = true, hit = true, jump = true, touch = true, dash = true, ring = true, boom = true } -- своё игрок показал сам
	-- Новости для игрока index: только то, чего он не может знать сам.
	function Bout.news(bout, events: { any }, index: number): { any }
		local me, list = bout.heroes[index], {}
		for _, event in events do
			local who = event.beast or (event.shot and event.shot.by)
			if event.kind == "phase" then -- wins: сперва свои победы
				local item = table.clone(event)
				item.wins = { event.wins[index], event.wins[3 - index] }
				item.won = if event.winner then event.winner == index elseif event.phase == "end" then bout.champion == index else nil
				item.fled = event.quit ~= nil -- кто-то вышел из игры или сдался
				table.insert(list, item)
				continue
			elseif event.kind == "fade" or (EPISODES[event.kind] and who == me) then
				continue
			end
			local item = { kind = event.kind, mine = who == me, time = bout.world.time } :: any
			for _, key in { "use", "wave", "touched", "heavy", "x", "z", "radius", "amount", "struck", "zone" } do
				item[key] = event[key]
			end
			if event.by then
				item.own = event.by == me
			end
			if event.kind == "skill" then
				local act = event.act
				item.combo, item.dx, item.dz, item.far, item.high = event.combo, act.dx, act.dz, act.far, act.high
			elseif event.kind == "hit" and event.use == "bite" then
				item.combo = who.combo
			end
			if event.shot then
				local shot = event.shot
				item.shot = { id = shot.id, x = shot.x, z = shot.z, dx = shot.dx, dz = shot.dz, far = shot.far, radius = shot.radius, size = shot.size }
			elseif event.pool then
				item.pool = { x = event.pool.x, z = event.pool.z, radius = event.pool.radius }
			end
			table.insert(list, item)
		end
		return list
	end

	-- Игрок

	-- Бой на экране игрока index. world годится для показа: world.you он сам, world.foe соперник.
	function Bout.join(place, sides, index: number)
		local world = Hunt.ring(place)
		world.mute = true
		local view = {
			world = world,
			place = place,
			index = index,
			phase = "wait",
			left = 0,
			round = 0,
			wins = { 0, 0 }, -- свои победы и чужие
			frames = {} :: { any }, -- кадры, про которые сервер ещё не ответил
			unsent = {} :: { any },
			count = 0, -- сколько кадров было
			snaps = {} :: { any }, -- где был соперник
			later = {} :: { any }, -- новости ждут, пока соперник на экране до них дойдёт
			now = nil :: number?, -- какое время соперника на экране
			x = 0, -- где боец на самом деле. На экране он догоняет это место плавно
			z = 0,
			offX = 0,
			offZ = 0,
			acts = {} :: { any },
			burning = false,
			gone = false,
		} :: any
		world.you, world.foe = enlist(world, sides[index]), enlist(world, sides[3 - index])
		world.foe.kind = "foe"
		stand(place, world.you, index)
		stand(place, world.foe, 3 - index)
		view.x, view.z = world.you.x, world.you.z
		return view
	end

	-- Приёмы узнаём по номеру: после ответа сервера это должен быть тот же самый, иначе его картинка оборвётся.
	local function keep(view, you)
		local act = you.act
		if not act then
			return
		end
		local known = view.acts[act.id]
		if known and known ~= act and known.name == act.name then
			for key, value in act do
				known[key] = value
			end
			you.act = known
		else
			view.acts[act.id] = act
			view.acts[act.id - 12] = nil
		end
	end

	local function load(view, you, list: { number }, at: number)
		local function take(): number
			at += 1
			return list[at]
		end
		for _, key in FIELDS do
			you[key] = take()
		end
		for _, name in COOLS do
			you.cools[name] = take()
		end
		view.burning = take() == 1
		you.dead = take() == 1
		you.flee = take() == 1
		you.next = Hunt.ORDER[take()]
		local keys = take()
		for bit, name in Hunt.ORDER do
			you.keys[name] = keys // 2 ^ bit % 2 == 1
		end
		local hop, hero = take(), Hunt.heroes[you.species]
		you.hop = if hop < 0 then nil else { time = hop, long = hero.jump.long, high = of(hero.jump.high, sizeOf(you)) }
		you.act = nil
		if list[at + 1] then
			local id, use, met = take(), Hunt.ORDER[take()], take()
			local skill = use and skillOf(you, use, you.combo)
			local act = { id = id, name = if use then skill.way else "dash", use = use, skill = skill, long = if use then skill.long else 0.26, met = {} } :: any
			if met ~= 0 then
				act.met[view.world.foe] = true
			end
			for _, key in ACT do
				act[key] = take()
			end
			you.act = act
		end
	end

	local function repeated(view, frame)
		local world, foe = view.world, view.world.foe
		local x, z, y, vx, vz = foe.x, foe.z, foe.y, foe.vx, foe.vz
		foe.x, foe.z, foe.y, foe.vx, foe.vz = frame.foe.x, frame.foe.z, frame.foe.y, frame.foe.vx, frame.foe.vz
		Hunt.fighter(world, world.you, if frame.held then still(frame, world.you) else frame, frame.dt)
		world.you.x += frame.px
		world.you.z += frame.pz
		foe.x, foe.z, foe.y, foe.vx, foe.vz = x, z, y, vx, vz
	end

	-- Пришёл снимок боя.
	function Bout.snapped(view, list: { number })
		local time, done = list[1], list[2]
		local last = view.snaps[#view.snaps]
		if last and last.time >= time then -- опоздал
			return
		end
		local snap = { time = time } :: any
		for index, key in SEEN do
			snap[key] = list[2 + index]
		end
		snap.burn = list[3 + #SEEN] == 1
		table.insert(view.snaps, snap)
		while #view.snaps > 30 do
			table.remove(view.snaps, 1)
		end

		local world, you = view.world, view.world.you
		while view.frames[1] and view.frames[1].number <= done do
			table.remove(view.frames, 1)
		end
		local x, z, events = view.x, view.z, world.events
		load(view, you, list, 3 + #SEEN)
		world.quiet, world.events = true, {}
		you.burn = nil -- раны от огня считает сервер, у игрока только языки пламени
		for _, frame in view.frames do
			repeated(view, frame)
		end
		world.quiet, world.events = false, events
		you.burn = if view.burning then view else nil
		keep(view, you)
		view.x, view.z = you.x, you.z
		view.offX += x - you.x
		view.offZ += z - you.z
		if view.offX ^ 2 + view.offZ ^ 2 > 12 ^ 2 then -- перенёсся: новый раунд
			view.offX, view.offZ = 0, 0
		end
		you.x += view.offX
		you.z += view.offZ
	end

	function Bout.heard(view, items: { any })
		table.move(items, 1, #items, #view.later + 1, view.later)
	end

	-- Новость от сервера становится таким же событием, какие даёт охота.
	local function tell(view, item): any
		local world = view.world
		local you, foe = world.you, world.foe
		local who = if item.mine then you else foe
		local event = item
		event.beast = who
		if item.own ~= nil then
			event.by = if item.own then you else foe
		end
		if item.use then
			local combo = item.combo or 1
			if item.use == "bite" then
				who.combo = combo
			end
			event.skill, event.combo = skillOf(who, item.use, combo), combo
		end
		if item.kind == "skill" then
			foe.act = { name = event.skill.way, use = item.use, skill = event.skill, time = 0, long = event.skill.long, dx = item.dx, dz = item.dz, far = item.far, high = item.high, wave = 0 }
			event.act = foe.act
		elseif item.kind == "jump" then
			foe.hop = { time = 0, long = Hunt.heroes[foe.species].jump.long }
		elseif item.kind == "dash" or item.kind == "stagger" or item.kind == "die" then
			who.act = if item.mine then who.act else nil
		end
		if item.kind == "boom" then
			for index, shot in world.shots do
				if shot.ghost and shot.id == item.shot.id then
					table.remove(world.shots, index)
					shot.gone, shot.x, shot.z = true, item.shot.x, item.shot.z
					event.shot, event.beast = shot, nil
					return event
				end
			end
			return nil
		elseif item.shot then
			local shot = item.shot
			shot.by, shot.use, shot.skill, shot.way, shot.met, shot.ghost = foe, item.use, event.skill, 0, {}, true
			table.insert(world.shots, shot)
		elseif item.pool then
			local pool = item.pool
			pool.by, pool.use, pool.skill, pool.left, pool.tick = foe, item.use, event.skill, event.skill.lasts, 0
			table.insert(world.pools, pool)
		end
		return event
	end

	local function setPhase(view, item)
		view.phase, view.left, view.round, view.wins = item.phase, item.left, item.round, item.wins
		if item.phase == "ready" then
			for _, beast in { view.world.you, view.world.foe } do
				beast.dead = false
			end
			for _, list in { view.world.shots, view.world.pools } do
				for _, other in list do
					other.gone = true
				end
				table.clear(list)
			end
		end
	end

	-- Кадр на экране игрока. Возвращает, что показать. Что отправить серверу, копится в view.unsent.
	function Bout.play(view, input, dt: number): { any }
		local world = view.world
		local you, foe = world.you, world.foe
		world.events = {}
		world.time += dt

		-- соперник: каким он был чуть раньше, между двумя снимками
		local last = view.snaps[#view.snaps]
		if last then
			local want = last.time - Bout.BACK
			view.now = if not view.now or math.abs(want - view.now) > 0.4 then want else view.now + dt + (want - view.now) * math.min(1, dt * 1.5)
			local snap = between(view.snaps, view.now)
			for _, key in SEEN do
				foe[key] = snap[key]
			end
			foe.burn = if snap.burn then snap else nil
		end
		for _, name in { "act", "hop" } do
			local going = foe[name]
			if going then
				going.time += dt
				if going.time >= going.long then
					foe[name] = nil
				end
			end
		end

		-- свой боец: сразу, не дожидаясь сервера
		view.count += 1
		local frame = {
			number = view.count,
			dt = dt,
			see = view.now,
			held = view.phase ~= "fight" and view.phase ~= "over",
			foe = { x = foe.x, z = foe.z, y = foe.y, vx = foe.vx, vz = foe.vz },
			px = 0,
			pz = 0,
			mx = input.mx,
			mz = input.mz,
			ax = input.ax,
			az = input.az,
		} :: any
		for _, name in BUTTONS do
			frame[name] = input[name] and true or nil
		end
		you.x, you.z, you.burn = view.x, view.z, nil
		Hunt.fighter(world, you, if frame.held then still(frame, you) else frame, dt)
		keep(view, you)
		Hunt.shots(world, dt)
		local x, z = you.x, you.z
		Hunt.pools(world, dt) -- чужой водоворот тянет к себе
		frame.px, frame.pz = you.x - x, you.z - z
		table.insert(view.frames, frame)
		if #view.frames > 240 then
			table.remove(view.frames, 1)
		end
		table.insert(view.unsent, frame)
		view.x, view.z = you.x, you.z
		local fade = math.exp(-dt * 10)
		view.offX *= fade
		view.offZ *= fade
		you.x += view.offX
		you.z += view.offZ
		you.burn = if view.burning then view else nil

		local events = world.events
		view.left = math.max(0, view.left - dt)
		for index = 1, #view.later do
			local item = view.later[1]
			local now = item.kind == "phase" or item.own -- свои попадания видны сразу
			if not now and item.time > (view.now or 0) then
				break
			end
			table.remove(view.later, 1)
			if item.kind == "phase" then
				setPhase(view, item)
				table.insert(events, item)
			else
				local event = tell(view, item)
				if event then
					table.insert(events, event)
				end
			end
		end
		world.events = {}
		return events
	end

	-- Кадры для сервера и обратно: одни числа подряд.
	local WIDE = 7
	function Bout.pack(view): { number }?
		if #view.unsent == 0 then
			return nil
		end
		local list = {}
		for _, frame in view.unsent do
			local keys = 0
			for bit, name in BUTTONS do
				keys += if frame[name] then 2 ^ bit else 0
			end
			for _, value in { frame.dt, frame.see or -1, frame.mx, frame.mz, frame.ax, frame.az, keys } do
				table.insert(list, value)
			end
		end
		view.unsent = {}
		return list
	end
	-- Серверу приходит что угодно: негодное выбрасываем.
	function Bout.unpack(list: any): { any }
		local frames = {}
		if type(list) ~= "table" or #list % WIDE ~= 0 or #list > WIDE * 240 then
			return frames
		end
		for at = 0, #list - 1, WIDE do
			for index = 1, WIDE do
				local value = list[at + index]
				if type(value) ~= "number" or value ~= value or math.abs(value) > 1e9 then
					return frames
				end
			end
			local ax, az, aimed = flat(list[at + 5], list[at + 6])
			local keys = list[at + 7]
			local frame = {
				dt = math.clamp(list[at + 1], 0, 0.05),
				see = if list[at + 2] >= 0 then list[at + 2] else nil,
				mx = list[at + 3],
				mz = list[at + 4],
				ax = if aimed == 0 then 0 else ax,
				az = if aimed == 0 then 1 else az,
			} :: any
			for bit, name in BUTTONS do
				frame[name] = keys // 2 ^ bit % 2 == 1 or nil
			end
			table.insert(frames, frame)
		end
		return frames
	end

	-- Числа в письме: по четыре байта каждое.
	function Bout.wrap(list: { number }): buffer
		local made = buffer.create(#list * 4)
		for index, value in list do
			buffer.writef32(made, index * 4 - 4, value)
		end
		return made
	end
	function Bout.unwrap(letter: any): { number }?
		if type(letter) ~= "buffer" or buffer.len(letter) % 4 ~= 0 then
			return nil
		end
		local list = table.create(buffer.len(letter) // 4)
		for at = 0, buffer.len(letter) - 4, 4 do
			table.insert(list, buffer.readf32(letter, at))
		end
		return list
	end

	return Bout
end
