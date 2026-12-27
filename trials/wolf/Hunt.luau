-- Правила пробы «Лавовый волк»: кто куда бежит, кого кусает и как растёт.
-- Без Roblox API: на этих же правилах в tests/trial_wolf.luau играет робот, и видно темп охоты.
-- shortcut: вся охота считается у игрока, для пробы в одиночку. Для общей игры её надо перенести на сервер.
local Hunt = {}

Hunt.LAST = 12 -- самый большой размер
Hunt.BOSS_AT = 8 -- на этом размере просыпается вепрь
Hunt.UNLOCK = { bite = 1, dash = 1, breath = 3, leap = 5 }
Hunt.COOL = { bite = 0.36, dash = 2.2, breath = 9, leap = 12 }
local GRACE = 25 -- первые секунды соперники новичка не трогают
local HUNTERS = 2 -- столько соперников сразу могут гнаться за игроком
local DODGE = 2.2 -- столько секунд после удачного уворота укусы сильнее

-- body: во сколько раз крупнее или мельче волка того же размера, ways: чем бьёт, по кругу
Hunt.kinds = {
	AshWolf = { body = 1 },
	GoblinRaider = { body = 0.78 },
	KoboldMiner = { body = 0.76 },
	ShadowPanther = { body = 1.05, ways = { "lunge", "lunge", "pounce" } },
	Sabertooth = { body = 0.85, ways = { "lunge", "pounce" } },
	FrostBear = { body = 0.74, ways = { "slam", "lunge" } },
	Cerberus = { body = 1, ways = { "lunge", "slam" } },
	StormGriffin = { body = 0.86, ways = { "pounce", "pounce", "slam" } },
	RuneRhino = { body = 0.74, ways = { "charge", "slam" } },
	MossBoar = { body = 0.8, ways = { "charge", "slam", "pounce", "charge", "charge" } },
}

-- Удары соперников. Сперва на земле видно, куда придётся удар (wind секунд), потом сам удар и передышка (rest).
-- line: полоса вперёд, circle: круг, at: "self" вокруг себя, "target" там, где стоит цель. Размеры: { на размер, запас }.
Hunt.ways = {
	lunge = { shape = "line", wind = 0.55, rest = 0.75, long = { 6, 5 }, wide = { 1.5, 0.8 }, power = 1 },
	charge = { shape = "line", wind = 0.85, rest = 1.1, long = { 14, 9 }, wide = { 2, 1 }, power = 1.35 },
	slam = { shape = "circle", at = "self", wind = 0.75, rest = 1, radius = { 5, 2 }, power = 1.25 },
	pounce = { shape = "circle", at = "target", wind = 0.7, rest = 0.9, radius = { 3, 1.6 }, far = { 9, 9 }, power = 1.1 },
}

function Hunt.size(level: number): number
	return 0.6 + 0.16 * (level - 1)
end
function Hunt.health(level: number): number
	return 60 * 1.3 ^ (level - 1)
end
function Hunt.bite(level: number): number
	return 12 * 1.24 ^ (level - 1)
end
function Hunt.speed(level: number): number
	return 22 + 1.7 * (level - 1)
end
-- Сколько углей надо съесть, чтобы вырасти.
function Hunt.need(level: number): number
	return 10 * 1.5 ^ (level - 1)
end
-- Место в таблице: размер и доля до следующего.
function Hunt.rank(beast): number
	return beast.level + beast.food / Hunt.need(beast.level)
end

local function of(pair, size: number): number
	return pair[1] * size + pair[2]
end
local function sizeOf(beast): number
	return Hunt.size(beast.level) * (if beast.kind == "boss" then 1.2 else 1)
end
Hunt.sizeOf = sizeOf
-- Половина толщины тела: на столько ближе достаёт удар.
local function girth(beast): number
	return 2.1 * sizeOf(beast) * (if beast.kind == "prey" then 0.6 else 1)
end

local RIVALS = {
	{ "ShadowPanther", "Ночная Тень", 1 },
	{ "Sabertooth", "Клык", 2 },
	{ "StormGriffin", "Гроза", 2 },
	{ "Cerberus", "Триголов", 3 },
	{ "FrostBear", "Ледолом", 4 },
	{ "RuneRhino", "Таран", 5 },
}
local HERDS, HERD = 6, 3
Hunt.prey = { "GoblinRaider", "KoboldMiner" }
Hunt.rivals = RIVALS

local function say(world, kind: string, more)
	more.kind = kind
	table.insert(world.events, more)
end

local function flat(x: number, z: number): (number, number, number)
	local long = math.sqrt(x * x + z * z)
	if long < 1e-4 then
		return 0, 0, 0
	end
	return x / long, z / long, long
end

local function spawn(world, kind: string, species: string, level: number, x: number, z: number, more)
	world.count += 1
	local beast = {
		id = world.count,
		kind = kind,
		species = species,
		level = level,
		food = 0,
		x = x,
		z = z,
		y = 0,
		fx = 0, -- куда смотрит
		fz = 1,
		vx = 0, -- как бежит
		vz = 0,
		kx = 0, -- куда отбросило
		kz = 0,
		calm = 9, -- секунд с последней раны
		safe = 0,
		stun = 0,
		tough = if kind == "prey" then 0.36 elseif kind == "rival" then 3 elseif kind == "boss" then 15 else 1,
	} :: any
	for key, value in more or {} do
		beast[key] = value
	end
	beast.max = Hunt.health(level) * beast.tough
	beast.hp = beast.max
	table.insert(world.beasts, beast)
	return beast
end

-- Свободное сухое место не ближе near и не дальше far от точки.
local function spot(world, x: number, z: number, near: number, far: number): (number, number)
	for try = 1, 60 do
		local angle, r = math.random() * 2 * math.pi, near + math.random() * (far - near)
		local px, pz = x + math.cos(angle) * r, z + math.sin(angle) * r
		local free = world.dry(px, pz)
		for _, rock in if free then world.rocks else {} do
			if (rock.x - px) ^ 2 + (rock.z - pz) ^ 2 < (rock.r + 3) ^ 2 then
				free = false
				break
			end
		end
		if free then
			return px, pz
		end
	end
	return world.home[1], world.home[2]
end

local function newHerd(world, x: number?, z: number?)
	local you = world.you
	if not x or not z then
		x, z = spot(world, you.x, you.z, 70, 230)
	end
	local level = math.max(1, you.level - math.random(0, 2))
	local herd = { x = x, z = z, species = Hunt.prey[math.random(#Hunt.prey)], level = level, left = 0 }
	for index = 1, HERD + math.random(0, 1) do
		local px, pz = spot(world, herd.x, herd.z, 0, 9)
		spawn(world, "prey", herd.species, level, px, pz, { herd = herd, wind = 2, wait = math.random() * 3 })
		herd.left += 1
	end
	table.insert(world.herds, herd)
end

local function newRival(world, info, level: number, near: number)
	local x, z = spot(world, world.you.x, world.you.z, near, 260)
	spawn(world, "rival", info[1], math.clamp(level, 1, Hunt.LAST), x, z, {
		name = info[2],
		info = info,
		turn = 1, -- какой удар следующий
		cool = 1,
		think = math.random() * 0.4,
		grow = 0.5 + math.random() * 0.25, -- сам прибавляет столько размеров в минуту
	})
end

-- dry(x, z): можно ли тут стоять, home: где появляется игрок, lair: поляна вепря, rocks: преграды из common/Rocks
function Hunt.new(dry: (number, number) -> boolean, rocks, home: { number }, lair: { number })
	local world = {
		time = 0,
		count = 0,
		beasts = {},
		herds = {},
		embers = {},
		events = {},
		later = {}, -- { время, дело }
		dry = dry,
		rocks = rocks,
		home = home,
		lair = lair,
		kills = 0,
		deaths = 0,
		best = 1,
		boss = nil :: any,
		won = nil :: number?,
	} :: any
	world.you = spawn(world, "you", "AshWolf", 1, home[1], home[2], {
		fz = -1,
		name = "Вы",
		cools = { bite = 0, dash = 0, breath = 0, leap = 0 },
		combo = 0,
		fury = 0,
	})
	newHerd(world, spot(world, home[1], home[2] - 38, 0, 8)) -- первая добыча прямо по дороге
	newHerd(world, spot(world, home[1], home[2] - 80, 0, 30))
	for _ = 3, HERDS do
		newHerd(world)
	end
	for _, info in RIVALS do
		newRival(world, info, info[3], 110)
	end
	return world
end

local function after(world, seconds: number, act: () -> ())
	table.insert(world.later, { at = world.time + seconds, act = act })
end

local function feed(world, beast, amount: number)
	beast.food += amount
	while beast.level < Hunt.LAST and beast.food >= Hunt.need(beast.level) do
		beast.food -= Hunt.need(beast.level)
		beast.level += 1
		local share = beast.hp / beast.max
		beast.max = Hunt.health(beast.level) * beast.tough
		beast.hp = beast.max * (if beast.kind == "you" then 1 else share)
		say(world, "grow", { beast = beast })
	end
	if beast.level == Hunt.LAST then
		beast.food = math.min(beast.food, Hunt.need(beast.level))
	end
end

local function drop(world, x: number, z: number, total: number, count: number)
	for index = 1, count do
		local angle = (index + math.random()) / count * 2 * math.pi
		local push = 9 + math.random() * 10
		world.count += 1
		table.insert(world.embers, {
			id = world.count,
			x = x,
			z = z,
			vx = math.cos(angle) * push,
			vz = math.sin(angle) * push,
			food = total / count,
			age = 0,
		})
	end
end

local function die(world, beast, by)
	beast.dead = true
	table.remove(world.beasts, table.find(world.beasts, beast) :: number)
	say(world, "die", { beast = beast, by = by })
	local you = world.you
	if beast.kind == "you" then
		world.deaths += 1
		if beast.level > 1 then -- теряет размер, часть углей остаётся там, где упал
			beast.level -= 1
			drop(world, beast.x, beast.z, Hunt.need(beast.level) * 0.6, 10)
		else
			beast.food = 0
		end
		after(world, 3, function()
			beast.x, beast.z = spot(world, beast.x, beast.z, 70, 130)
			beast.dead, beast.safe, beast.stun, beast.act, beast.burn = false, 2.5, 0, nil, nil
			beast.y, beast.kx, beast.kz, beast.vx, beast.vz = 0, 0, 0, 0, 0
			beast.max = Hunt.health(beast.level)
			beast.hp = beast.max
			table.insert(world.beasts, beast)
			say(world, "back", { beast = beast })
		end)
		return
	end
	local value = Hunt.need(beast.level) * (if beast.kind == "prey" then 0.16 elseif beast.kind == "rival" then 0.6 else 3)
	if by == you then
		world.kills += 1
		drop(world, beast.x, beast.z, value, if beast.kind == "prey" then 4 elseif beast.kind == "rival" then 12 else 24)
	elseif by then
		feed(world, by, value * 0.4)
		by.hp = math.min(by.max, by.hp + by.max * 0.15)
	end
	if beast.kind == "prey" then
		beast.herd.left -= 1
		if beast.herd.left == 0 then
			table.remove(world.herds, table.find(world.herds, beast.herd) :: number)
			after(world, 4, function()
				newHerd(world)
			end)
		end
	elseif beast.kind == "rival" then
		after(world, 10, function()
			newRival(world, beast.info, you.level + math.random(-1, 1), 120)
		end)
	elseif beast.kind == "boss" and by == you then
		world.won = world.time
		say(world, "win", {})
	end
end

-- Рана. push: насколько отбрасывает, heavy: сбивает замах. Возвращает false, если цель увернулась.
local function hurt(world, by, to, amount: number, dx: number, dz: number, push: number, heavy: boolean?): boolean
	if to.dead then
		return false
	end
	local act = to.act
	if to.safe > 0 or (act and (act.name == "dash" or act.name == "leap")) then
		return false
	end
	to.hp -= amount
	to.calm = 0
	to.anger = by
	if to.kind ~= "boss" then
		to.kx += dx * push
		to.kz += dz * push
		if heavy and act and to.kind == "rival" and world.time > (to.firm or 0) then -- сбить замах можно, но не подряд
			to.act, to.stun, to.firm = nil, 0.6, world.time + 6
			say(world, "stagger", { beast = to })
		end
	end
	say(world, "hurt", { beast = to, by = by, amount = amount, heavy = heavy })
	if to.hp <= 0 then
		die(world, to, by)
	end
	return true
end

local function foes(world, beast): { any }
	local result = {}
	for _, other in world.beasts do
		if other ~= beast and not (beast.kind == "boss" and other.kind ~= "you") then
			table.insert(result, other)
		end
	end
	return result
end

-- Всех, кто перед мордой не дальше reach. cone: косинус половины угла. Возвращает, сколько задело.
local function sweep(world, beast, reach: number, cone: number, power: number, push: number, heavy: boolean?): number
	local touched = 0
	for _, other in foes(world, beast) do
		local dx, dz, away = flat(other.x - beast.x, other.z - beast.z)
		if away < reach + girth(other) and (dx * beast.fx + dz * beast.fz > cone or away < girth(beast) + girth(other)) then
			if hurt(world, beast, other, power, dx, dz, push, heavy) then
				touched += 1
			end
		end
	end
	return touched
end

local function ignite(world, by, to, seconds: number)
	if not to.dead then
		to.burn = { left = seconds, by = by, power = Hunt.bite(by.level) * 0.45, tick = 0.5 }
	end
end

-- Задевает ли удар этого зверя.
local function inside(zone, other): boolean
	local x, z = other.x - zone.x, other.z - zone.z
	local thick = girth(other) * 0.6
	if zone.shape == "circle" then
		return x * x + z * z < (zone.radius + thick) ^ 2
	end
	local along, across = x * zone.dx + z * zone.dz, math.abs(x * zone.dz - z * zone.dx)
	return along > -thick and along < zone.long + thick and across < zone.wide + thick
end
Hunt.inside = inside

-- Ближайший, на кого смотрит игрок: к нему сам дотягивается укус и прыжок.
local function aimed(world, you, ax: number, az: number, reach: number)
	local best, score = nil, math.huge
	for _, other in foes(world, you) do
		local dx, dz, away = flat(other.x - you.x, other.z - you.z)
		local gap = away - girth(other)
		local ahead = dx * ax + dz * az
		if gap < reach and (ahead > 0.1 or gap < 2) then
			local value = gap * (1.6 - ahead)
			if value < score then
				best, score = other, value
			end
		end
	end
	return best
end

local function stepYou(world, you, input, dt: number): (number, number, number)
	local size, cools = sizeOf(you), you.cools
	for name, left in cools do
		cools[name] = math.max(0, left - dt)
	end
	you.fury = math.max(0, you.fury - dt)
	you.chain = math.max(0, (you.chain or 0) - dt)
	local mx, mz, much = flat(input.mx, input.mz)
	much = math.min(much, 1)
	local ax, az = input.ax, input.az
	local act = you.act
	local function can(name: string): boolean
		return input[name] == true and cools[name] <= 0 and you.level >= Hunt.UNLOCK[name]
	end
	if you.stun > 0 then
		return 0, 0, 0
	end

	if can("dash") and not (act and act.name == "leap") then -- рывок прерывает всё, кроме прыжка
		local dx, dz = if much > 0 then mx else you.fx, if much > 0 then mz else you.fz
		act = { name = "dash", time = 0, long = 0.24, dx = dx, dz = dz, speed = (13 + 9 * size) / 0.24, met = {} }
		you.act, cools.dash = act, Hunt.COOL.dash
		for _, other in world.beasts do -- рванул из-под занесённого удара: если не заденет, это уворот
			if other.act and other.act.name == "wind" and inside(other.act.zone, you) then
				other.act.zone.slip = true
			end
		end
		say(world, "dash", { beast = you })
	elseif not act and can("leap") then
		local target = aimed(world, you, ax, az, 16 + 11 * size)
		local dx, dz, far = ax, az, 12 + 7 * size
		if target then
			dx, dz, far = flat(target.x - you.x, target.z - you.z)
		end
		act = { name = "leap", time = 0, long = 0.7, dx = dx, dz = dz, speed = far / 0.7, high = 5 + 5 * size }
		you.act, cools.leap = act, Hunt.COOL.leap
		say(world, "leap", { beast = you })
	elseif not act and can("breath") then
		act = { name = "breath", time = 0, long = 1.2, tick = 0.15 }
		you.act, cools.breath = act, Hunt.COOL.breath
		say(world, "breath", { beast = you })
	elseif not act and can("bite") then
		you.combo = if you.chain > 0 then you.combo % 3 + 1 else 1
		local target = aimed(world, you, ax, az, 7 + 5 * size)
		local dx, dz, slide = ax, az, 0
		if target then
			local away
			dx, dz, away = flat(target.x - you.x, target.z - you.z)
			slide = math.clamp(away - girth(target) - 2.6 * size, 0, 7 + 5 * size)
		end
		local heavy = you.combo == 3
		local hit = if heavy then 0.16 else 0.1
		local speed = slide / hit
		if not target and much > 0 then -- укус в пустоту на бегу не тормозит, иначе добычу не догнать
			speed = Hunt.speed(you.level) * much
		end
		act = { name = "bite", time = 0, long = if heavy then 0.42 else 0.28, hit = hit, dx = dx, dz = dz, speed = speed, heavy = heavy }
		you.act, you.chain = act, 0.95
		cools.bite = if heavy then Hunt.COOL.bite * 1.4 else Hunt.COOL.bite
		say(world, "bite", { beast = you, combo = you.combo })
	end

	local run = Hunt.speed(you.level)
	if not act then
		return mx * much, mz * much, run
	end
	act.time += dt
	local power = Hunt.bite(you.level) * (if you.fury > 0 then 1.5 else 1)
	if act.name == "dash" then
		you.fx, you.fz = act.dx, act.dz
		for _, other in foes(world, you) do
			local dx, dz, away = flat(other.x - you.x, other.z - you.z)
			if not act.met[other] and away < girth(you) + girth(other) + 0.5 then
				act.met[other] = true
				hurt(world, you, other, power * 0.7, dx, dz, 14)
			end
		end
		if act.time >= act.long then
			you.act = nil
		end
		return act.dx, act.dz, act.speed
	elseif act.name == "leap" then
		you.fx, you.fz = act.dx, act.dz
		local share = math.min(1, act.time / act.long)
		you.y = 4 * act.high * share * (1 - share)
		if share == 1 then
			you.act, you.y = nil, 0
			local reach = 3 + 5 * size
			for _, other in foes(world, you) do
				local dx, dz, away = flat(other.x - you.x, other.z - you.z)
				if away < reach + girth(other) then
					if hurt(world, you, other, power * 2.4, dx, dz, 34, true) then
						ignite(world, you, other, 3)
						other.stun = if other.kind == "boss" then 0 else 0.9
					end
				end
			end
			say(world, "land", { beast = you, reach = reach })
		end
		return act.dx, act.dz, act.speed
	elseif act.name == "breath" then
		act.tick -= dt
		you.fx, you.fz = flat(you.fx + (ax - you.fx) * math.min(1, dt * 9), you.fz + (az - you.fz) * math.min(1, dt * 9))
		if act.tick <= 0 then
			act.tick += 0.15
			for _, other in foes(world, you) do
				local dx, dz, away = flat(other.x - you.x, other.z - you.z)
				if away < 7 + 8 * size + girth(other) and dx * you.fx + dz * you.fz > 0.8 then
					if hurt(world, you, other, power * 0.42, dx, dz, 3) then
						ignite(world, you, other, 3)
					end
				end
			end
		end
		if act.time >= act.long then
			you.act = nil
		end
		return mx * much, mz * much, run * 0.55
	end
	-- укус: подскок к цели и удар
	you.fx, you.fz = act.dx, act.dz
	if not act.done and act.time >= act.hit then
		act.done = true
		local touched = sweep(world, you, 1.5 + 3.6 * size, 0.35, power * (if act.heavy then 1.9 else 1), if act.heavy then 30 else 9, act.heavy)
		say(world, "snap", { beast = you, touched = touched, heavy = act.heavy })
	end
	if act.time >= act.long then
		you.act = nil
	end
	if act.time < act.hit then
		return act.dx, act.dz, act.speed
	end
	return mx * much, mz * much, run * (if act.heavy then 0.6 else 0.9)
end

local function stepPrey(world, beast, dt: number): (number, number, number)
	local size = sizeOf(beast)
	beast.think = (beast.think or 0) - dt
	if beast.think <= 0 then -- кто рядом страшный
		beast.think = 0.2
		beast.fear = nil
		local close = math.huge
		for _, other in world.beasts do
			if other.kind ~= "prey" then
				local away = (other.x - beast.x) ^ 2 + (other.z - beast.z) ^ 2
				local sees = 15 + 5 * sizeOf(other) + (if beast.calm < 3 then 14 else 0)
				if away < sees * sees and away < close then
					beast.fear, close = other, away
				end
			end
		end
		if beast.fear and not beast.scared then
			say(world, "scare", { beast = beast })
		end
		beast.scared = beast.fear ~= nil
	end
	local top = Hunt.speed(beast.level)
	if beast.fear then
		beast.wind -= dt
		local dx, dz = flat(beast.x - beast.fear.x, beast.z - beast.fear.z)
		-- держится своих, но не бежит навстречу
		local hx, hz, off = flat(beast.herd.x - beast.x, beast.herd.z - beast.z)
		local pull = if off > 60 then 0.5 else 0
		if not world.dry(beast.x + dx * 7, beast.z + dz * 7) then -- впереди вода: вдоль берега
			dx, dz = -dz, dx
			if not world.dry(beast.x + dx * 7, beast.z + dz * 7) then
				dx, dz = -dx, -dz
			end
		end
		dx, dz = flat(dx + hx * pull, dz + hz * pull)
		return dx, dz, top * (if beast.wind > 0 then 0.88 else 0.6)
	end
	beast.wind = math.min(1.8, beast.wind + dt * 0.5)
	beast.wait -= dt
	if beast.goal then
		local dx, dz, away = flat(beast.goal[1] - beast.x, beast.goal[2] - beast.z)
		if away < 1 or beast.wait < -6 then
			beast.goal, beast.wait = nil, 1.5 + math.random() * 4
			return 0, 0, 0
		end
		return dx, dz, 5 * size + 1
	elseif beast.wait <= 0 then
		beast.goal = { spot(world, beast.herd.x, beast.herd.z, 0, 11) }
	end
	return 0, 0, 0
end

-- Сколько соперников уже гонятся за игроком.
local function chasing(world): number
	local count = 0
	for _, other in world.beasts do
		if other.kind == "rival" and other.target == world.you then
			count += 1
		end
	end
	return count
end

local function choose(world, beast)
	local you, size = world.you, sizeOf(beast)
	if beast.target and (beast.target.dead or (beast.target.safe or 0) > 0) then
		beast.target = nil
	end
	local weak = beast.hp < beast.max * 0.28
	-- от сильного и раненым убегает
	beast.flee = nil
	for _, other in world.beasts do
		if other ~= beast and other.kind ~= "prey" and other.kind ~= "boss" then
			local away = math.sqrt((other.x - beast.x) ^ 2 + (other.z - beast.z) ^ 2)
			if away < 34 and (other.level >= beast.level + 3 or (weak and other.level >= beast.level - 1 and beast.calm < 6)) then
				beast.flee, beast.target = other, nil
				return
			end
		end
	end
	if beast.anger and not beast.anger.dead and beast.calm < 4 and beast.anger.kind ~= "boss" then
		beast.target, beast.chase = beast.anger, 0
	end
	local target = beast.target
	if target then
		local away = math.sqrt((target.x - beast.x) ^ 2 + (target.z - beast.z) ^ 2)
		if away > 75 or (beast.chase or 0) > 14 then
			beast.target, beast.bored = nil, 6
		else
			return
		end
	end
	local best, score = nil, math.huge
	for _, other in world.beasts do
		local away = math.sqrt((other.x - beast.x) ^ 2 + (other.z - beast.z) ^ 2)
		local value = math.huge
		if other == you then
			if world.time > GRACE and away < 30 + 8 * size and beast.level >= you.level - 1 and beast.level <= you.level + 4
				and (beast.bored or 0) <= 0 and chasing(world) < HUNTERS then
				value = away * 0.7
			end
		elseif other.kind == "prey" and away < 70 then
			value = away
		elseif other.kind == "rival" and other ~= beast and other.level < beast.level and away < 36 then
			value = away * 1.5
		end
		if value < score then
			best, score = other, value
		end
	end
	beast.target, beast.chase = best, 0
	if not best and not beast.goal then
		beast.goal = { spot(world, beast.x, beast.z, 30, 90) }
	end
end

-- Замах: запоминает, куда придётся удар. Клиент рисует это на земле.
local function windUp(world, beast, target, name: string)
	local way, size = Hunt.ways[name], sizeOf(beast)
	local dx, dz, away = flat(target.x - beast.x, target.z - beast.z)
	beast.fx, beast.fz = dx, dz
	local quick = if beast.kind == "boss" and beast.hp < beast.max * 0.5 then 0.75 else 1
	local zone = { shape = way.shape, x = beast.x, z = beast.z, dx = dx, dz = dz } :: any
	if way.shape == "line" then
		zone.long, zone.wide = of(way.long, size), of(way.wide, size)
	else
		zone.radius = of(way.radius, size)
		if way.at == "target" then
			local far = math.min(away, of(way.far, size))
			zone.x, zone.z = beast.x + dx * far, beast.z + dz * far
		end
	end
	beast.act = { name = "wind", way = way, zone = zone, time = 0, long = way.wind * quick, target = target }
	say(world, "wind", { beast = beast, zone = zone, seconds = beast.act.long, target = target })
end

local function strike(world, beast, act)
	local zone, way = act.zone, act.way
	local power = Hunt.health(beast.level) * 0.2 * way.power * (if beast.kind == "boss" then 1.15 else 1)
	local you = world.you
	for _, other in foes(world, beast) do
		if inside(zone, other) then
			local dx, dz = flat(other.x - beast.x, other.z - beast.z)
			if hurt(world, beast, other, power, dx, dz, 22 * way.power, true) and other == you then
				zone.slip = false
			end
		end
	end
	if zone.slip and not you.dead then
		you.fury, you.cools.dash = DODGE, 0
		say(world, "dodge", { beast = you, by = beast })
	end
	say(world, "strike", { beast = beast, zone = zone })
end

-- Соперник и вепрь в бою: подходят, замахиваются, бьют, отдыхают.
local function stepFighter(world, beast, dt: number): (number, number, number)
	local size, top = sizeOf(beast), Hunt.speed(beast.level) * 0.93
	beast.cool = math.max(0, beast.cool - dt)
	beast.bored = math.max(0, (beast.bored or 0) - dt)
	if beast.stun > 0 then
		return 0, 0, 0
	end
	local act = beast.act
	if act then
		act.time += dt
		if act.name == "wind" then
			if act.time >= act.long then
				local zone, long = act.zone, 0.2
				local dx, dz, far = flat(zone.x - beast.x, zone.z - beast.z)
				if zone.shape == "line" then
					dx, dz, far = zone.dx, zone.dz, zone.long * 0.85
				end
				beast.act = { name = "strike", time = 0, long = long, dx = dx, dz = dz, speed = far / long, zone = zone, way = act.way, high = if act.way.at == "target" then 2 + 3 * size else 0 }
			end
			return 0, 0, 0
		elseif act.name == "strike" then
			local share = math.min(1, act.time / act.long)
			beast.y = 4 * act.high * share * (1 - share)
			if not act.done and share > 0.45 then
				act.done = true
				strike(world, beast, act)
				if beast.dead then
					return 0, 0, 0
				end
			end
			if share == 1 then
				beast.y = 0
				beast.act = { name = "rest", time = 0, long = act.way.rest * (if beast.kind == "boss" then 0.8 else 1) }
			end
			return act.dx, act.dz, act.speed
		elseif act.time >= act.long then
			beast.act = nil
		end
		return 0, 0, 0
	end

	beast.think -= dt
	if beast.kind == "boss" then
		local you = world.you
		local far = math.sqrt((you.x - world.lair[1]) ^ 2 + (you.z - world.lair[2]) ^ 2)
		beast.target = if not you.dead and far < 85 then you else nil
	elseif beast.think <= 0 then
		beast.think = 0.3 + math.random() * 0.2
		choose(world, beast)
	end

	if beast.flee and not beast.flee.dead then
		local dx, dz = flat(beast.x - beast.flee.x, beast.z - beast.flee.z)
		if not world.dry(beast.x + dx * 9, beast.z + dz * 9) then
			dx, dz = -dz, dx
		end
		return dx, dz, top * (if beast.flee == world.you then 0.76 else 1) -- раненого игрок догоняет
	end
	local target = beast.target
	if target and not target.dead then
		beast.goal = nil
		beast.chase = (beast.chase or 0) + dt
		local dx, dz, away = flat(target.x - beast.x, target.z - beast.z)
		local gap = away - girth(target) - 2.4 * size
		if target.kind == "prey" then -- мелочь просто кусает
			if gap < 1.5 and beast.cool <= 0 then
				beast.cool, beast.fx, beast.fz = 0.7, dx, dz
				say(world, "bite", { beast = beast, combo = 1 })
				hurt(world, beast, target, Hunt.bite(beast.level), dx, dz, 8)
			end
			return dx, dz, if gap < 0.5 then 0 else top
		end
		local ways = Hunt.kinds[beast.species].ways
		local name = ways[(beast.turn - 1) % #ways + 1]
		local way = Hunt.ways[name]
		local reach = if way.shape == "line" then of(way.long, size) * 0.75 elseif way.at == "target" then of(way.far, size) else of(way.radius, size) * 0.7
		if beast.cool <= 0 and gap < reach then
			beast.turn += 1
			beast.cool = if beast.kind == "boss" then 1.2 else 1.6 + math.random() * 0.8
			beast.chase = 0
			windUp(world, beast, target, name)
			return 0, 0, 0
		end
		local side = if beast.id % 2 == 0 then 1 else -1
		if beast.cool > 0 and gap < 6 + 4 * size then -- кружит, пока копит силы
			local back = if gap < 2 + 2 * size then -0.6 else 0.15
			dx, dz = flat(dx * back - dz * side, dz * back + dx * side)
			return dx, dz, top * 0.5
		end
		return dx, dz, top
	end
	if beast.kind == "boss" then
		beast.hp = math.min(beast.max, beast.hp + beast.max * 0.02 * dt)
		local dx, dz, away = flat(world.lair[1] - beast.x, world.lair[2] - beast.z)
		return dx, dz, if away > 3 then 14 else 0
	end
	if beast.goal then
		local dx, dz, away = flat(beast.goal[1] - beast.x, beast.goal[2] - beast.z)
		beast.lost = (beast.lost or 0) + dt
		if away < 3 or beast.lost > 9 then
			beast.goal, beast.lost = nil, 0
		end
		return dx, dz, top * 0.45
	end
	return 0, 0, 0
end

-- Сдвигает зверя: преграды обтекает, в воду не идёт, крупный ломает то, что ему по силам.
local function move(world, beast, dx: number, dz: number, speed: number, dt: number)
	local snap = if beast.act and (beast.act.name ~= "breath") then 1 else math.min(1, dt * (if beast.kind == "you" then 13 else 7))
	beast.vx += (dx * speed - beast.vx) * snap
	beast.vz += (dz * speed - beast.vz) * snap
	local fade = math.exp(-dt * 7)
	beast.kx *= fade
	beast.kz *= fade
	if not beast.act and speed > 0 and dx * dx + dz * dz > 0.01 then
		local turn = math.min(1, dt * (if beast.kind == "you" then 14 else 8))
		local fx, fz, long = flat(beast.fx + (dx - beast.fx) * turn, beast.fz + (dz - beast.fz) * turn)
		if long > 0 then
			beast.fx, beast.fz = fx, fz
		end
	end
	local x, z = beast.x + (beast.vx + beast.kx) * dt, beast.z + (beast.vz + beast.kz) * dt
	local own, level = girth(beast) * 0.7, beast.level
	local over = beast.act and beast.act.name == "leap"
	for index = if over then 0 else #world.rocks, 1, -1 do
		local rock = world.rocks[index]
		local gx, gz = x - rock.x, z - rock.z
		local reach = rock.r + own
		if gx * gx + gz * gz < reach * reach then
			if level >= rock.soft and (beast.kind == "you" or beast.kind == "boss") then
				for other = #world.rocks, 1, -1 do -- у предмета бывает несколько кругов
					if world.rocks[other].prop == rock.prop then
						table.remove(world.rocks, other)
					end
				end
				say(world, "smash", { beast = beast, prop = rock.prop, x = rock.x, z = rock.z })
				break
			end
			local nx, nz, long = flat(gx, gz)
			if long == 0 then
				nx, nz = 1, 0
			end
			x, z = rock.x + nx * reach, rock.z + nz * reach
		end
	end
	if world.dry(x, z) then
		beast.x, beast.z = x, z
	elseif world.dry(x, beast.z) then
		beast.x = x
	elseif world.dry(beast.x, z) then
		beast.z = z
	end
end

-- Звери не стоят друг в друге.
local function part(world)
	local beasts = world.beasts
	for index = 1, #beasts do
		local a = beasts[index]
		for other = index + 1, #beasts do
			local b = beasts[other]
			local gap = (girth(a) + girth(b)) * 0.75
			local dx, dz = b.x - a.x, b.z - a.z
			if dx * dx + dz * dz < gap * gap and not (a.act and a.act.name == "dash") and a.y == 0 and b.y == 0 then
				local nx, nz, long = flat(dx, dz)
				if long == 0 then
					nx = 1
				end
				local push = (gap - long) * 0.5
				local share = girth(b) / (girth(a) + girth(b)) -- мелкого сдвигает сильнее
				local ax, az = a.x - nx * push * 2 * share, a.z - nz * push * 2 * share
				local bx, bz = b.x + nx * push * 2 * (1 - share), b.z + nz * push * 2 * (1 - share)
				if world.dry(ax, az) then
					a.x, a.z = ax, az
				end
				if world.dry(bx, bz) then
					b.x, b.z = bx, bz
				end
			end
		end
	end
end

local function stepEmbers(world, dt: number)
	local you = world.you
	local size = sizeOf(you)
	for index = #world.embers, 1, -1 do
		local ember = world.embers[index]
		ember.age += dt
		local slow = math.exp(-dt * 3.5)
		ember.vx *= slow
		ember.vz *= slow
		local dx, dz, away = flat(you.x - ember.x, you.z - ember.z)
		if not you.dead and ember.age > 0.45 and away < 11 + 8 * size then
			local pull = Hunt.speed(you.level) * 1.5 + 20 * math.min(1, ember.age - 0.45)
			ember.x += dx * math.min(away, pull * dt)
			ember.z += dz * math.min(away, pull * dt)
			if away < 1.2 + 1.6 * size then
				table.remove(world.embers, index)
				you.hp = math.min(you.max, you.hp + you.max * 0.03)
				say(world, "eat", { ember = ember })
				feed(world, you, ember.food)
				continue
			end
		else
			ember.x += ember.vx * dt
			ember.z += ember.vz * dt
		end
		if ember.age > 25 then
			table.remove(world.embers, index)
			say(world, "fade", { ember = ember })
		end
	end
end

-- input: mx, mz куда бежать, ax, az куда целиться (единичная длина), bite, dash, breath, leap
-- Возвращает, что случилось за это время: список { kind = ..., beast = ... }
function Hunt.step(world, dt: number, input): { any }
	world.events = {}
	world.time += dt
	local you = world.you
	for index = #world.later, 1, -1 do
		local item = world.later[index]
		if world.time >= item.at then
			table.remove(world.later, index)
			item.act()
		end
	end
	if you.level >= Hunt.BOSS_AT and not world.boss then
		world.boss = spawn(world, "boss", "MossBoar", 10, world.lair[1], world.lair[2], { name = "Древний вепрь", turn = 1, cool = 2, think = 0 })
		say(world, "boss", { beast = world.boss })
	end

	world.sweep = (world.sweep or 0) + dt
	if world.sweep > 3 then -- далёкое стадо, до которого игрок уже дорос, сменяет стадо крупнее
		world.sweep = 0
		for _, herd in world.herds do
			if herd.level < you.level - 2 and (herd.x - you.x) ^ 2 + (herd.z - you.z) ^ 2 > 110 ^ 2 then
				for index = #world.beasts, 1, -1 do
					if world.beasts[index].herd == herd then
						say(world, "gone", { beast = world.beasts[index] })
						world.beasts[index].dead = true
						table.remove(world.beasts, index)
					end
				end
				table.remove(world.herds, table.find(world.herds, herd) :: number)
				newHerd(world)
				break
			end
		end
	end

	for _, beast in table.clone(world.beasts) do
		if beast.dead then
			continue
		end
		beast.calm += dt
		beast.safe = math.max(0, beast.safe - dt)
		beast.stun = math.max(0, beast.stun - dt)
		local burn = beast.burn
		if burn then
			burn.left -= dt
			burn.tick -= dt
			if burn.tick <= 0 then
				burn.tick += 0.5
				hurt(world, burn.by, beast, burn.power, 0, 0, 0)
				if beast.dead then
					continue
				end
			end
			if burn.left <= 0 then
				beast.burn = nil
			end
		end
		local dx, dz, speed
		local fx, fz = beast.fx, beast.fz
		if beast.kind == "you" then
			dx, dz, speed = stepYou(world, beast, input, dt)
			if beast.calm > 4 then
				beast.hp = math.min(beast.max, beast.hp + beast.max * 0.05 * dt)
			end
		elseif beast.kind == "prey" then
			if beast.stun > 0 then
				dx, dz, speed = 0, 0, 0
			else
				dx, dz, speed = stepPrey(world, beast, dt)
			end
		else
			dx, dz, speed = stepFighter(world, beast, dt)
			if beast.kind == "rival" then
				if beast.calm > 6 then
					beast.hp = math.min(beast.max, beast.hp + beast.max * 0.04 * dt)
				end
				if beast.level < Hunt.LAST - 1 and beast.level < 5 + world.time / 60 then
					feed(world, beast, Hunt.need(beast.level) * beast.grow * (if beast.level < you.level - 1 then 3 else 1) / 60 * dt)
				end
			end
		end
		if beast.fx == 0 and beast.fz == 0 then -- цель точно под ногами: взгляд остаётся прежним
			beast.fx, beast.fz = fx, fz
		end
		if not beast.dead then
			move(world, beast, dx, dz, speed, dt)
		end
	end
	part(world)
	stepEmbers(world, dt)
	world.best = math.max(world.best, you.level)
	return world.events
end

return Hunt
