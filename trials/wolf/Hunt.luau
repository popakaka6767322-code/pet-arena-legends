-- Правила пробы «Ты сам чудовище»: кто куда бежит, кого кусает и как растёт.
-- Без Roblox API: на этих же правилах в tests/trial_wolf.luau играет робот, и видно темп охоты.
-- shortcut: вся охота считается у игрока, для пробы в одиночку. Для общей игры её надо перенести на сервер.
local Hunt = {}

Hunt.LAST = 12 -- самый большой размер
Hunt.BOSS_AT = 8 -- на этом размере просыпается вепрь
Hunt.OVER = 1.6 -- выше этого низкий удар проходит под лапами
Hunt.UNLOCK = { first = 2, second = 4 } -- остальное доступно сразу
local GRACE = 25 -- первые секунды соперники новичка не трогают
local HUNTERS = 2 -- столько соперников сразу могут гнаться за игроком
local DODGE = 2.2 -- столько секунд после удачного уворота удары сильнее
local GUARD = 0.35 -- доля урона, которая проходит сквозь каменную кожу
-- Сетка. weak: ниже этой доли здоровья соперника уже можно удержать, hold: столько секунд он в ней бьётся,
-- again: перезарядка, если сетка соскользнула
local NET = { cool = 7, again = 1.5, speed = 60, far = { 10, 24 }, radius = { 0.8, 1.2 }, weak = 0.5, hold = 1.5 }
Hunt.NET = NET

-- Чудовища, за которых играют. Новое чудовище: ещё одна запись здесь и её показ в Show.luau.
-- Приёмы: bite обычный удар (несколько подряд), heavy тяжёлый, first и second способности, best ультимейт.
-- way: swing удар перед собой, shot снаряд, breath струя, leap прыжок на цель, line полоса вперёд, ring волны вокруг себя,
-- pool место, которое бьёт само. hit: на какой секунде бьёт, long: сколько длится, cool: перезарядка, power: во сколько раз
-- сильнее обычного укуса, walk: доля скорости, пока бьёт. Размеры { на размер, запас }. heavy сбивает соперника,
-- breaks сбивает замах даже вепрю, burn, slow и stun: сколько секунд горит, вязнет и стоит.
local function claw(power: number, hit: number, long: number, cool: number, heavy: boolean?)
	return { way = "swing", hit = hit, long = long, cool = cool, power = power, reach = { 3.6, 1.5 }, slide = { 5, 7 }, push = if heavy then 30 else 9, heavy = heavy, walk = if heavy then 0.6 else 0.9 }
end
local function fist(hit: number)
	return { way = "swing", hit = hit, long = hit + 0.26, cool = hit + 0.34, power = 1.75, reach = { 3.8, 2 }, slide = { 4, 6 }, cone = 0.1, push = 18, walk = 0.7 }
end
local function bolt(power: number, cool: number, heavy: boolean?)
	return { way = "shot", hit = 0.12, long = 0.3, cool = cool, power = power, speed = 78, far = { 8, 25 }, radius = if heavy then { 0.6, 0.6 } else { 0.35, 0.4 }, pierce = heavy, push = if heavy then 22 else 7, heavy = heavy, slow = 1.2, walk = 0.75 }
end
Hunt.heroes = {
	AshWolf = {
		name = "Лавовый волк",
		speed = 1,
		health = 1,
		dash = { cool = 2.2, far = { 9, 13 }, power = 0.7 },
		jump = { high = { 3, 5 }, long = 0.62, cool = 0.15 },
		bite = { claw(1, 0.1, 0.28, 0.36), claw(1, 0.1, 0.28, 0.36), claw(1.9, 0.16, 0.42, 0.5, true) },
		heavy = { way = "swing", hit = 0.4, long = 0.8, cool = 2.6, power = 3.2, reach = { 4.4, 2 }, slide = { 6, 9 }, cone = 0.1, push = 42, heavy = true, breaks = true, burn = 3, walk = 0.3 },
		first = { name = "Дыхание углей", icon = "Fire", way = "breath", long = 1.2, cool = 9, power = 0.42, reach = { 8, 7 }, push = 3, burn = 3, walk = 0.55 },
		second = { name = "Прыжок вулкана", icon = "star", way = "leap", long = 0.7, cool = 12, power = 2.4, radius = { 5, 3 }, far = { 11, 16 }, high = { 5, 5 }, push = 34, heavy = true, burn = 3, stun = 0.9 },
		best = { name = "Пепельная буря", way = "pool", follow = true, hit = 0.45, long = 0.8, lasts = 5, tick = 0.4, power = 0.85, radius = { 5.5, 6 }, push = 3, burn = 3, walk = 0.3 },
	},
	StoneGolem = {
		name = "Каменный голем",
		speed = 0.87,
		health = 1.4,
		dash = { cool = 2.6, far = { 7, 10 }, power = 1.4 },
		jump = { high = { 1.4, 3.4 }, long = 0.6, cool = 0.5, land = { power = 0.9, radius = { 3.2, 2 }, push = 16 } }, -- тяжёлое приземление
		bite = { fist(0.2), fist(0.2), { way = "ring", hit = 0.3, long = 0.66, cool = 0.8, power = 2.6, radius = { 4.4, 2.5 }, push = 30, heavy = true, walk = 0.35 } },
		heavy = { way = "line", hit = 0.6, long = 1.1, cool = 3.2, power = 4.2, ahead = { 11, 8 }, wide = { 1.7, 1.2 }, push = 30, heavy = true, breaks = true, stun = 0.8, walk = 0.1 },
		first = { name = "Бросок валуна", icon = "Earth", way = "shot", lob = true, hit = 0.35, long = 0.7, cool = 6, power = 3, speed = 48, far = { 12, 28 }, radius = { 3, 2.5 }, push = 26, heavy = true, walk = 0.3 },
		second = { name = "Дрожь земли", icon = "star", way = "ring", hit = 0.35, long = 0.8, cool = 11, power = 1.6, radius = { 8, 7 }, push = 8, heavy = true, stun = 1.5, slow = 4, walk = 0.1 },
		best = { name = "Землетрясение", way = "ring", hit = 0.5, long = 2, power = 2.4, radius = { 5, 4 }, waves = 3, gap = 0.55, wider = 1.45, push = 24, heavy = true, stun = 0.7, slow = 3, guard = 7, walk = 0.25 },
	},
	RiverDrake = {
		name = "Речной дрейк",
		speed = 0.97,
		health = 0.9,
		dash = { cool = 2, far = { 10, 14 }, power = 0.5 },
		jump = { high = { 3, 5 }, long = 0.8, cool = 0.15 },
		bite = { bolt(0.85, 0.4), bolt(0.85, 0.4), bolt(1.5, 0.55, true) },
		heavy = { way = "shot", hit = 0.5, long = 0.85, cool = 2.8, power = 3.4, speed = 120, far = { 13, 38 }, radius = { 0.8, 0.8 }, pierce = true, push = 36, heavy = true, breaks = true, slow = 3, walk = 0.25 },
		first = { name = "Ледяная струя", icon = "Water", way = "breath", long = 1.1, cool = 8, power = 0.4, reach = { 9, 9 }, push = 9, slow = 3, walk = 0.55 },
		second = { name = "Водоворот", icon = "star", way = "pool", hit = 0.3, long = 0.55, cool = 12, far = { 9, 18 }, lasts = 3.2, tick = 0.35, power = 0.5, radius = { 4.5, 4 }, pull = 24, slow = 1, walk = 0.5 },
		best = { name = "Большое половодье", way = "shot", hit = 0.5, long = 1, power = 6, speed = 36, far = { 12, 46 }, radius = { 4, 4 }, pierce = true, push = 60, heavy = true, stun = 1.4, slow = 4, walk = 0.2 },
	},
	-- Те, кого ловят сеткой. Удары пока простые, у каждого будут свои.
	ShadowPanther = {
		name = "Теневая пантера",
		speed = 1.1,
		health = 0.82,
		dash = { cool = 1.7, far = { 10, 14 }, power = 0.7 },
		jump = { high = { 3.4, 5.5 }, long = 0.62, cool = 0.1 },
		bite = { claw(0.8, 0.07, 0.2, 0.26), claw(0.8, 0.07, 0.2, 0.26), claw(0.8, 0.07, 0.2, 0.26), claw(1.8, 0.15, 0.4, 0.48, true) },
		heavy = { way = "swing", hit = 0.34, long = 0.7, cool = 2.4, power = 3, reach = { 4.4, 2 }, slide = { 8, 12 }, cone = 0.1, push = 30, heavy = true, breaks = true, walk = 0.3 },
		first = { name = "Дымная завеса", icon = "Shadow", way = "ring", hit = 0.3, long = 0.6, cool = 9, power = 1, radius = { 7, 5 }, push = 4, heavy = true, stun = 0.8, slow = 4, walk = 0.5 },
		second = { name = "Прыжок из мрака", icon = "star", way = "leap", long = 0.6, cool = 9, power = 2.6, radius = { 4, 2.5 }, far = { 14, 18 }, high = { 4, 4 }, push = 20, heavy = true },
		best = { name = "Затмение", way = "pool", follow = true, hit = 0.4, long = 0.7, lasts = 5, tick = 0.4, power = 0.8, radius = { 6, 6 }, slow = 1, walk = 0.4 },
	},
	Sabertooth = {
		name = "Саблезуб",
		speed = 1.05,
		health = 0.95,
		dash = { cool = 2, far = { 10, 14 }, power = 0.8 },
		jump = { high = { 3, 5 }, long = 0.6, cool = 0.15 },
		bite = { claw(1.3, 0.12, 0.34, 0.42), claw(1.3, 0.12, 0.34, 0.42), claw(2.3, 0.2, 0.5, 0.6, true) },
		heavy = { way = "swing", hit = 0.4, long = 0.8, cool = 2.6, power = 3.6, reach = { 4.4, 2 }, slide = { 9, 12 }, cone = 0.1, push = 40, heavy = true, breaks = true, walk = 0.3 },
		first = { name = "Громовой рык", icon = "Air", way = "ring", hit = 0.3, long = 0.7, cool = 10, power = 1.4, radius = { 8, 6 }, push = 10, heavy = true, stun = 1.2, walk = 0.3 },
		second = { name = "Прыжок из засады", icon = "star", way = "leap", long = 0.65, cool = 10, power = 2.6, radius = { 4.5, 2.5 }, far = { 13, 17 }, high = { 4, 4 }, push = 26, heavy = true },
		best = { name = "Охота бури", way = "pool", follow = true, hit = 0.4, long = 0.7, lasts = 5, tick = 0.35, power = 0.75, radius = { 5.5, 6 }, push = 3, slow = 1, walk = 0.4 },
	},
	StormGriffin = {
		name = "Грозовой грифон",
		speed = 1.05,
		health = 0.88,
		dash = { cool = 2, far = { 11, 15 }, power = 0.6 },
		jump = { high = { 5, 7 }, long = 1, cool = 0.15 },
		bite = { claw(1, 0.1, 0.28, 0.36), claw(1, 0.1, 0.28, 0.36), claw(1.9, 0.16, 0.42, 0.5, true) },
		heavy = { way = "swing", hit = 0.4, long = 0.8, cool = 2.6, power = 3.2, reach = { 4.4, 2 }, slide = { 8, 10 }, cone = 0.1, push = 40, heavy = true, breaks = true, walk = 0.3 },
		first = { name = "Вихрь крыльев", icon = "Air", way = "breath", long = 1.1, cool = 8, power = 0.42, reach = { 9, 8 }, push = 10, slow = 2, walk = 0.55 },
		second = { name = "Пикирование", icon = "star", way = "leap", long = 0.95, cool = 10, power = 3, radius = { 5.5, 3 }, far = { 14, 20 }, high = { 9, 8 }, push = 30, heavy = true, stun = 0.8 },
		best = { name = "Гроза", way = "ring", hit = 0.4, long = 1.9, power = 1.9, radius = { 6, 6 }, waves = 4, gap = 0.4, wider = 1.22, push = 10, heavy = true, stun = 0.6, walk = 0.35 },
	},
	Cerberus = {
		name = "Цербер",
		speed = 0.98,
		health = 1.15,
		dash = { cool = 2.2, far = { 9, 13 }, power = 0.9 },
		jump = { high = { 2.8, 4.6 }, long = 0.62, cool = 0.2 },
		bite = { claw(0.9, 0.09, 0.25, 0.32), claw(0.9, 0.09, 0.25, 0.32), claw(2.1, 0.18, 0.46, 0.56, true) },
		heavy = { way = "swing", hit = 0.44, long = 0.86, cool = 2.8, power = 3.6, reach = { 4.8, 2.2 }, slide = { 6, 8 }, cone = 0, push = 38, heavy = true, breaks = true, burn = 3, walk = 0.3 },
		first = { name = "Тёмное пламя", icon = "Shadow", way = "breath", long = 1.3, cool = 9, power = 0.42, reach = { 8, 7 }, push = 3, burn = 3, walk = 0.5 },
		second = { name = "Вой трёх глоток", icon = "star", way = "ring", hit = 0.4, long = 0.85, cool = 12, power = 1.3, radius = { 9, 7 }, push = 6, heavy = true, stun = 1.1, slow = 5, walk = 0.2 },
		best = { name = "Врата подземья", way = "ring", hit = 0.5, long = 2, power = 2.2, radius = { 5.5, 5 }, waves = 3, gap = 0.55, wider = 1.4, push = 12, heavy = true, burn = 4, stun = 0.8, walk = 0.25 },
	},
	FrostBear = {
		name = "Ледяной медведь",
		speed = 0.94,
		health = 1.35,
		dash = { cool = 2.6, far = { 8, 11 }, power = 1.3 },
		jump = { high = { 2, 4 }, long = 0.6, cool = 0.4 },
		bite = { claw(1.6, 0.16, 0.44, 0.52), claw(1.6, 0.16, 0.44, 0.52), claw(2.8, 0.26, 0.6, 0.72, true) },
		heavy = { way = "swing", hit = 0.5, long = 0.95, cool = 3, power = 4, reach = { 4.8, 2.4 }, slide = { 5, 7 }, cone = 0, push = 46, heavy = true, breaks = true, slow = 3, walk = 0.25 },
		first = { name = "Морозный рёв", icon = "Water", way = "breath", long = 1.2, cool = 9, power = 0.4, reach = { 8, 8 }, push = 6, slow = 4, walk = 0.5 },
		second = { name = "Удар ледника", icon = "star", way = "line", hit = 0.5, long = 1, cool = 10, power = 3.4, ahead = { 12, 9 }, wide = { 2, 1.4 }, push = 20, heavy = true, stun = 1, slow = 4, walk = 0.1 },
		best = { name = "Вечная мерзлота", way = "ring", hit = 0.5, long = 2, power = 2.1, radius = { 5.5, 4.5 }, waves = 3, gap = 0.55, wider = 1.45, push = 6, heavy = true, stun = 1.1, slow = 4, walk = 0.25 },
	},
	RuneRhino = {
		name = "Рунный носорог",
		speed = 0.94,
		health = 1.45,
		dash = { cool = 2.4, far = { 11, 14 }, power = 1.6 },
		jump = { high = { 1.4, 3.4 }, long = 0.55, cool = 0.5, land = { power = 0.8, radius = { 3, 2 }, push = 14 } },
		bite = { claw(1.5, 0.16, 0.42, 0.5), claw(1.5, 0.16, 0.42, 0.5), claw(2.7, 0.24, 0.58, 0.7, true) },
		heavy = { way = "swing", hit = 0.5, long = 0.95, cool = 3, power = 4, reach = { 4.6, 2.2 }, slide = { 9, 11 }, cone = 0.1, push = 56, heavy = true, breaks = true, walk = 0.25 },
		first = { name = "Топот", icon = "Earth", way = "ring", hit = 0.35, long = 0.75, cool = 9, power = 1.6, radius = { 7, 6 }, push = 10, heavy = true, stun = 0.9, slow = 4, walk = 0.15 },
		second = { name = "Таран", icon = "star", way = "leap", long = 0.6, cool = 9, power = 3.2, radius = { 4, 3 }, far = { 17, 22 }, high = { 0.3, 0.6 }, push = 48, heavy = true },
		best = { name = "Живая лавина", way = "ring", hit = 0.5, long = 2, power = 2.3, radius = { 5, 4.5 }, waves = 3, gap = 0.55, wider = 1.45, push = 24, heavy = true, stun = 0.7, guard = 6, walk = 0.3 },
	},
} :: { [string]: any }
Hunt.order = { "AshWolf", "StoneGolem", "RiverDrake" } -- с одного из них игра начинается, остальных ловят сеткой

-- body: во сколько раз крупнее или мельче волка того же размера, ways: чем бьёт, по кругу
Hunt.kinds = {
	AshWolf = { body = 1, ways = { "lunge", "pounce" } },
	StoneGolem = { body = 0.95, stands = true, ways = { "slam", "lunge" } }, -- на двух ногах: на склоне не наклоняется
	RiverDrake = { body = 1.05, ways = { "lunge", "slam" } },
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
-- line: полоса вперёд, circle: круг, at: "self" вокруг себя, "target" там, где стоит цель. low: можно перепрыгнуть.
Hunt.ways = {
	lunge = { shape = "line", wind = 0.55, rest = 0.75, long = { 6, 5 }, wide = { 1.5, 0.8 }, power = 1 },
	charge = { shape = "line", wind = 0.85, rest = 1.1, long = { 14, 9 }, wide = { 2, 1 }, power = 1.35, low = true },
	slam = { shape = "circle", at = "self", wind = 0.75, rest = 1, radius = { 5, 2 }, power = 1.25, low = true },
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

local RIVALS = { -- she: женское имя, для слов вроде «повержена», kin: сородич, который придёт на место пойманного
	{ "ShadowPanther", "Ночная Тень", 1, she = true, kin = "Сумрак" },
	{ "Sabertooth", "Клык", 2, kin = "Рваный Бок" },
	{ "StormGriffin", "Гроза", 2, she = true, kin = "Вихрь" },
	{ "Cerberus", "Триголов", 3, kin = "Чёрный Зев" },
	{ "FrostBear", "Ледолом", 4, kin = "Белый Вал" },
	{ "RuneRhino", "Таран", 5, kin = "Гранит" },
}
-- Кем игрок не начал, тех тоже можно поймать: они приходят на место первых пойманных.
local WILD = {
	{ "StoneGolem", "Валун", 3, kin = "Утёс" },
	{ "RiverDrake", "Омут", 3, kin = "Перекат" },
	{ "AshWolf", "Уголёк", 3, kin = "Пепел" },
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
		slow = 0,
		tough = if kind == "prey" then 0.36 elseif kind == "rival" then 3.7 elseif kind == "boss" then 25 else 1,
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

-- Кто живёт на этом месте. Своего игрок здесь больше не встретит: вместо него тот, кого у игрока ещё нет, а потом сородич.
local function tenant(world, info)
	if not table.find(world.pack, info[1]) then
		return info
	end
	for _, other in WILD do
		if not table.find(world.pack, other[1]) and not world.came[other[1]] then
			world.came[other[1]] = true
			return other
		end
	end
	return { info[1], info.kin, info[3] }
end

-- dry(x, z): можно ли тут стоять, home: где появляется игрок, lair: поляна вепря, rocks: преграды из common/Rocks,
-- hero: за кого играет, из Hunt.heroes, pack: кого уже поймал раньше
function Hunt.new(dry: (number, number) -> boolean, rocks, home: { number }, lair: { number }, hero: string, pack: { string }?)
	local world = {
		time = 0,
		count = 0,
		beasts = {},
		herds = {},
		embers = {},
		shots = {}, -- летящие снаряды игрока
		pools = {}, -- места, которые бьют сами: буря, водоворот
		events = {},
		later = {}, -- { время, дело }
		pack = pack or { hero }, -- в кого игрок умеет превращаться
		came = {}, -- кто из WILD уже приходил
		net = nil :: any, -- сетка: летит или держит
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
	world.you = spawn(world, "you", hero, 1, home[1], home[2], {
		fz = -1,
		name = "Вы",
		tough = Hunt.heroes[hero].health,
		cools = { bite = 0, heavy = 0, dash = 0, jump = 0, first = 0, second = 0, best = 0, net = 0 },
		keys = {}, -- что нажато сейчас, next: какой приём ждёт своей очереди
		combo = 0,
		chain = 0,
		fury = 0,
		guard = 0,
		rage = 0, -- шкала ультимейта от 0 до 1
	})
	newHerd(world, spot(world, home[1], home[2] - 38, 0, 8)) -- первая добыча прямо по дороге
	newHerd(world, spot(world, home[1], home[2] - 80, 0, 30))
	for _ = 3, HERDS do
		newHerd(world)
	end
	for _, info in RIVALS do
		newRival(world, tenant(world, info), info[3], 110)
	end
	return world
end

-- Игрок меняет чудовище: размер, угли и доля здоровья остаются.
function Hunt.swap(world, hero: string)
	local you = world.you
	local share = you.hp / you.max
	you.species, you.tough = hero, Hunt.heroes[hero].health
	you.max = Hunt.health(you.level) * you.tough
	you.hp = you.max * share
	you.act, you.hop, you.y, you.guard, you.combo, you.chain = nil, nil, 0, 0, 0, 0
	you.next, you.flee = nil, nil
	for name in you.cools do
		you.cools[name] = if name == "net" then you.cools.net else 0 -- сетка у всех одна
	end
	for _, list in { world.shots, world.pools } do
		for _, item in list do
			item.gone = true
		end
		table.clear(list)
	end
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
			beast.dead, beast.safe, beast.stun, beast.act, beast.burn, beast.hop = false, 2.5, 0, nil, nil, nil
				beast.next, beast.flee = nil, nil
			beast.y, beast.kx, beast.kz, beast.vx, beast.vz = 0, 0, 0, 0, 0
			beast.max = Hunt.health(beast.level) * beast.tough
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

-- Рана. push: насколько отбрасывает, heavy: сбивает замах соперника, breaks: сбивает и вепря.
-- Возвращает false, если цель увернулась.
local function hurt(world, by, to, amount: number, dx: number, dz: number, push: number, heavy: boolean?, breaks: boolean?): boolean
	if to.dead or to.net then -- под сеткой его уже не добить
		return false
	end
	local act, you = to.act, world.you
	if to.safe > 0 or (act and (act.name == "dash" or act.name == "leap")) then
		return false
	end
	if to == you then
		amount *= if you.guard > 0 then GUARD else 1
		you.rage = math.min(1, you.rage + amount / you.max * 0.8)
	end
	to.hp -= amount
	to.calm = 0
	to.anger = by
	local caught = breaks and act and act.name == "wind" -- попал тяжёлым прямо в замах
	if to.kind ~= "boss" then
		to.kx += dx * push
		to.kz += dz * push
	end
	if (caught and (to.kind == "rival" or world.time > (to.firm or 0))) or (heavy and act and to.kind == "rival" and world.time > (to.firm or 0)) then
		to.act, to.stun, to.firm = nil, if caught then 1.1 else 0.6, world.time + 6 -- сбить можно, но не подряд
		say(world, "stagger", { beast = to })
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

-- Удар игрока приёмом skill: рана и всё, что приём оставляет после себя.
local function land(world, other, skill, dx: number, dz: number): boolean
	local you = world.you
	local power = Hunt.bite(you.level) * skill.power * (if you.fury > 0 then 1.5 else 1)
	if not hurt(world, you, other, power, dx, dz, skill.push or 0, skill.heavy, skill.breaks) then
		return false
	end
	if skill ~= Hunt.heroes[you.species].best then -- сам себя ультимейт не заряжает
		you.rage = math.min(1, you.rage + skill.power / 70)
	end
	if skill.burn then
		ignite(world, you, other, skill.burn)
	end
	other.slow = math.max(other.slow, skill.slow or 0)
	if skill.stun and other.kind ~= "boss" then
		other.stun = math.max(other.stun, skill.stun)
	end
	return true
end

-- Всех, кто не дальше radius от точки.
local function burst(world, skill, x: number, z: number, radius: number): number
	local touched = 0
	for _, other in foes(world, world.you) do
		local dx, dz, away = flat(other.x - x, other.z - z)
		if away < radius + girth(other) and land(world, other, skill, dx, dz) then
			touched += 1
		end
	end
	return touched
end

-- Ближайший, на кого смотрит игрок: к нему сам дотягивается удар. cone: косинус угла, дальше которого не ищем.
local function aimed(world, ax: number, az: number, reach: number, cone: number)
	local you, best, score = world.you, nil, math.huge
	for _, other in foes(world, you) do
		local dx, dz, away = flat(other.x - you.x, other.z - you.z)
		local gap = away - girth(other)
		local ahead = dx * ax + dz * az
		if gap < reach and (ahead > cone or gap < 2) then
			local value = gap * (1.6 - ahead)
			if value < score then
				best, score = other, value
			end
		end
	end
	return best
end

local FAR_CONE = 0.82 -- издалека цель ищем уже, чем вблизи
-- Кого заденет обычный удар, если нажать сейчас. Клиент обводит эту цель на земле.
function Hunt.target(world, input)
	local you = world.you
	local skill = Hunt.heroes[you.species].bite[1]
	local size, far = sizeOf(you), skill.way == "shot"
	local reach = if far then of(skill.far, size) else of(skill.slide, size)
	return aimed(world, input.ax, input.az, reach, if far then FAR_CONE else 0.1) or (far and input.auto and aimed(world, input.ax, input.az, reach, -2)) or nil
end

-- Начало приёма: куда и как быстро. auto: на телефоне стреляем в ближайшего, если впереди никого.
local function begin(world, name: string, skill, input, running: boolean)
	local you = world.you
	local size, way = sizeOf(you), skill.way
	local dx, dz, reach = input.ax, input.az, 0
	local act = { name = way, skill = skill, use = name, time = 0, long = skill.long, dx = dx, dz = dz, speed = 0, wave = 0, tick = 0.15 } :: any
	if way == "swing" or way == "line" or way == "ring" then
		reach = if skill.slide then of(skill.slide, size) elseif way == "line" then of(skill.ahead, size) else of(skill.radius, size)
	elseif skill.far then
		reach = of(skill.far, size)
	end
	local long = way == "shot" or way == "pool"
	local target = aimed(world, dx, dz, reach, if long then FAR_CONE else 0.1)
	if not target and long and input.auto then
		target = aimed(world, dx, dz, reach, -2)
	end
	if target then
		local x, z, away = target.x, target.z, 0
		if way == "shot" then -- бьём туда, где цель окажется
			dx, dz, away = flat(x - you.x, z - you.z)
			local late = skill.hit + away / skill.speed
			x, z = x + target.vx * late * 0.8, z + target.vz * late * 0.8
		end
		dx, dz, away = flat(x - you.x, z - you.z)
		if dx == 0 and dz == 0 then
			dx, dz = input.ax, input.az
		end
		act.dx, act.dz, act.far = dx, dz, math.min(away, reach)
		if skill.slide then
			act.slide = math.clamp(away - girth(target) - 2.6 * size, 0, reach)
			act.speed = act.slide / skill.hit
		end
	elseif skill.slide and running and not skill.breaks then -- удар в пустоту на бегу не тормозит, иначе добычу не догнать
		act.slide, act.speed = math.huge, Hunt.speed(you.level) * Hunt.heroes[you.species].speed
	end
	if way == "leap" then
		act.far = act.far or of({ 7, 12 }, size)
		act.speed, act.high = act.far / skill.long, of(skill.high, size)
	end
	if skill.guard then
		you.guard = skill.guard
	end
	you.act, you.cools[name] = act, skill.cool or 0
	if way == "leap" then
		you.hop = nil
	end
	say(world, "skill", { beast = you, use = name, skill = skill, combo = you.combo, act = act })
end

-- Сетка

-- С какой вероятностью сетка его удержит. nil: такого не поймать никогда, 0: пока слишком здоров.
function Hunt.chance(world, beast): number?
	if beast.kind ~= "rival" or table.find(world.pack, beast.species) then
		return nil
	end
	local share = beast.hp / beast.max / NET.weak
	if share > 1 then
		return 0
	end
	return math.min(1, 0.35 + 0.6 * (1 - share) + (if beast.stun > 0 then 0.15 else 0) + 0.2 * (beast.torn or 0))
end

-- В кого полетит сетка, если бросить сейчас: сперва те, кого она удержит.
function Hunt.prize(world, input)
	local you, best, score = world.you, nil, math.huge
	local reach = of(NET.far, sizeOf(you))
	for _, other in world.beasts do
		local chance = Hunt.chance(world, other)
		if chance and not other.net then
			local dx, dz, away = flat(other.x - you.x, other.z - you.z)
			local gap, ahead = away - girth(other), dx * input.ax + dz * input.az
			local value = gap * (1.6 - ahead) + (if chance > 0 then 0 else 1000)
			if gap < reach and (ahead > 0.3 or gap < 5 or input.auto) and value < score then
				best, score = other, value
			end
		end
	end
	return best
end

local function throw(world, input)
	local you, to = world.you, Hunt.prize(world, input)
	local size, dx, dz = sizeOf(you), input.ax, input.az
	if to then
		dx, dz = flat(to.x - you.x, to.z - you.z)
		if dx == 0 and dz == 0 then
			dx, dz = input.ax, input.az
		end
	end
	you.cools.net = NET.cool
	world.net = {
		x = you.x + dx * size,
		z = you.z + dz * size,
		dx = dx,
		dz = dz,
		way = 0,
		far = of(NET.far, size) * (if to then 1.6 else 1), -- за убегающим летит дальше
		radius = of(NET.radius, size),
		to = to,
	}
	say(world, "throw", { beast = you, net = world.net })
end

-- Сетка долетела: держит или соскальзывает.
local function snare(world, net, beast)
	local you, chance = world.you, Hunt.chance(world, beast)
	if not chance or chance == 0 then
		world.net, net.gone = nil, true
		you.cools.net = math.min(you.cools.net, NET.again)
		say(world, "slip", { beast = beast, net = net, why = if beast.kind == "boss" then "boss" elseif chance then "strong" else "own" })
		return
	end
	net.on, net.left, net.caught = beast, NET.hold, math.random() < chance
	beast.net, beast.act, beast.burn, beast.y, beast.calm = net, nil, nil, 0, 0 -- calm: под сеткой раны не заживают
	beast.vx, beast.vz, beast.kx, beast.kz = 0, 0, 0, 0
	say(world, "snare", { beast = beast, net = net, chance = chance })
end

local function stepNet(world, dt: number)
	local net, you = world.net, world.you
	if not net then
		return
	end
	local beast = net.on
	if beast then
		net.left -= dt
		if net.left > 0 then
			return
		end
		world.net, net.gone, beast.net = nil, true, nil
		if net.caught then
			beast.dead = true
			table.remove(world.beasts, table.find(world.beasts, beast) :: number)
			table.insert(world.pack, beast.species)
			say(world, "caught", { beast = beast, net = net })
			drop(world, beast.x, beast.z, Hunt.need(beast.level) * 0.6, 12) -- как за победу: ловить не хуже, чем добить
			after(world, 10, function()
				newRival(world, tenant(world, beast.info), you.level + math.random(-1, 1), 120)
			end)
		else -- вырвался: злится, зато следующая сетка вернее
			beast.torn = (beast.torn or 0) + 1
			beast.stun, beast.cool, beast.calm, beast.anger = 0, 0.4, 0, you
			beast.brave = world.time + 6
			say(world, "free", { beast = beast, net = net })
		end
		return
	end
	local to = net.to
	if to and to.dead then
		net.to, to = nil, nil
	end
	if to then
		local dx, dz = flat(to.x - net.x, to.z - net.z)
		if dx ~= 0 or dz ~= 0 then
			net.dx, net.dz = dx, dz
		end
	end
	local go = math.min(NET.speed * dt, net.far - net.way)
	for _, other in if to then { to } else foes(world, you) do -- мелочь сетка пролетает
		local x, z = other.x - net.x, other.z - net.z
		local along = math.clamp(x * net.dx + z * net.dz, 0, go)
		if other.kind ~= "prey" and (x - net.dx * along) ^ 2 + (z - net.dz * along) ^ 2 < (net.radius + girth(other)) ^ 2 then
			net.x, net.z = net.x + net.dx * along, net.z + net.dz * along
			snare(world, net, other)
			return
		end
	end
	net.x += net.dx * go
	net.z += net.dz * go
	net.way += go
	if net.way >= net.far - 1e-3 then
		world.net, net.gone = nil, true
		you.cools.net = math.min(you.cools.net, NET.again)
		say(world, "fall", { net = net })
	end
end

local ORDER = { "best", "second", "first", "heavy", "bite" } -- что важнее, если нажато сразу несколько
local SOON = 0.5 -- приём, которому осталось перезаряжаться не дольше, тоже дождётся
local function stepYou(world, you, input, dt: number): (number, number, number)
	local hero, size, cools = Hunt.heroes[you.species], sizeOf(you), you.cools
	for name, left in cools do
		cools[name] = math.max(0, left - dt)
	end
	you.fury = math.max(0, you.fury - dt)
	you.guard = math.max(0, you.guard - dt)
	you.chain = math.max(0, you.chain - dt)
	local mx, mz, much = flat(input.mx, input.mz)
	much = math.min(much, 1)
	local act = you.act
	for _, name in ORDER do -- нажатое посреди другого приёма ждёт его конца; помним только последнее
		if name ~= "bite" and input[name] and not you.keys[name] then
			you.next = name
		end
		you.keys[name] = input[name]
	end

	local hop = you.hop
	if hop then
		hop.time += dt
		local share = math.min(1, hop.time / hop.long)
		you.y = 4 * hop.high * share * (1 - share)
		if share == 1 then
			you.hop, you.y, cools.jump = nil, 0, hero.jump.cool
			local fall = hero.jump.land
			say(world, "touch", { beast = you, radius = fall and of(fall.radius, size) })
			if fall then
				burst(world, fall, you.x, you.z, of(fall.radius, size))
			end
		end
	elseif input.jump and cools.jump <= 0 and not (act and act.name == "leap") then
		you.hop = { time = 0, long = hero.jump.long, high = of(hero.jump.high, size) }
		say(world, "jump", { beast = you })
	end

	if input.net and cools.net <= 0 and not world.net then -- бросок ничему не мешает: можно и на бегу, и в прыжке
		throw(world, input)
	end

	local leaping = act and act.name == "leap"
	local dash = input.dash or you.flee
	you.flee = leaping and dash -- рывок прерывает всё, кроме прыжка на цель: там ждёт приземления
	if dash and cools.dash <= 0 and not leaping then
		local dx, dz = if much > 0 then mx else you.fx, if much > 0 then mz else you.fz
		act = { name = "dash", time = 0, long = 0.24, dx = dx, dz = dz, speed = of(hero.dash.far, size) / 0.24, met = {} } :: any
		you.act, cools.dash = act, hero.dash.cool
		for _, other in world.beasts do -- рванул из-под занесённого удара: если не заденет, это уворот
			if other.act and other.act.name == "wind" and inside(other.act.zone, you) then
				other.act.zone.slip = true
			end
		end
		say(world, "dash", { beast = you })
	elseif not act then
		for _, name in ORDER do
			if (input[name] or you.next == name) and cools[name] <= 0 and you.level >= (Hunt.UNLOCK[name] or 1) and (name ~= "best" or you.rage >= 1) then
				local skill = hero[name]
				if name == "bite" then
					you.combo = if you.chain > 0 then you.combo % #skill + 1 else 1
					skill = skill[you.combo]
					you.chain = skill.cool + 0.6
				elseif name == "best" then
					you.rage = 0
				end
				begin(world, name, skill, input, much > 0)
				act = you.act
				if you.next == name then
					you.next = nil
				end
				break
			end
		end
		local next = you.next
		if next and (cools[next] > SOON or you.level < (Hunt.UNLOCK[next] or 1) or (next == "best" and you.rage < 1)) then
			you.next = nil
		end
	end

	local run = Hunt.speed(you.level) * hero.speed
	if not act then
		return mx * much, mz * much, run
	end
	act.time += dt
	if act.name == "dash" then
		you.fx, you.fz = act.dx, act.dz
		for _, other in foes(world, you) do
			local dx, dz, away = flat(other.x - you.x, other.z - you.z)
			if not act.met[other] and away < girth(you) + girth(other) + 0.5 then
				act.met[other] = true
				land(world, other, { power = hero.dash.power, push = 14 }, dx, dz)
			end
		end
		if act.time >= act.long then
			you.act = nil
		end
		return act.dx, act.dz, act.speed
	end

	local skill = act.skill
	if act.name == "leap" then
		you.fx, you.fz = act.dx, act.dz
		local share = math.min(1, act.time / act.long)
		you.y = 4 * act.high * share * (1 - share)
		if share == 1 then
			you.act, you.y = nil, 0
			local radius = of(skill.radius, size)
			local touched = burst(world, skill, you.x, you.z, radius)
			say(world, "ring", { beast = you, use = act.use, x = you.x, z = you.z, radius = radius, wave = 1, touched = touched })
		end
		return act.dx, act.dz, act.speed
	elseif act.name == "breath" then
		act.tick -= dt
		local turn = math.min(1, dt * 9)
		you.fx, you.fz = flat(you.fx + (input.ax - you.fx) * turn, you.fz + (input.az - you.fz) * turn)
		if act.tick <= 0 then
			act.tick += 0.15
			for _, other in foes(world, you) do
				local dx, dz, away = flat(other.x - you.x, other.z - you.z)
				if away < of(skill.reach, size) + girth(other) and dx * you.fx + dz * you.fz > 0.8 then
					land(world, other, skill, dx, dz)
				end
			end
		end
		if act.time >= act.long then
			you.act = nil
		end
		return mx * much, mz * much, run * skill.walk
	end

	-- замах, удар, отдых
	you.fx, you.fz = act.dx, act.dz
	-- бьёт, когда бросок к цели уже закончен: act.time считает и это мгновение, а сдвинет только после удара
	while act.wave < (skill.waves or 1) and act.time - dt >= skill.hit + act.wave * (skill.gap or 0) - 1e-4 do
		act.wave += 1
		local event = { beast = you, use = act.use, skill = skill, wave = act.wave, heavy = skill.heavy, touched = 0 } :: any
		if act.name == "swing" then
			for _, other in foes(world, you) do
				local dx, dz, away = flat(other.x - you.x, other.z - you.z)
				if away < of(skill.reach, size) + girth(other) and (dx * act.dx + dz * act.dz > (skill.cone or 0.35) or away < girth(you) + girth(other)) then
					event.touched += if land(world, other, skill, dx, dz) then 1 else 0
				end
			end
		elseif act.name == "line" then
			local zone = { shape = "line", x = you.x, z = you.z, dx = act.dx, dz = act.dz, long = of(skill.ahead, size), wide = of(skill.wide, size) }
			for _, other in foes(world, you) do
				if inside(zone, other) then
					event.touched += if land(world, other, skill, act.dx, act.dz) then 1 else 0
				end
			end
			event.zone = zone
		elseif act.name == "ring" then
			event.x, event.z = you.x, you.z
			event.radius = of(skill.radius, size) * (skill.wider or 1) ^ (act.wave - 1)
			event.touched = burst(world, skill, you.x, you.z, event.radius)
		elseif act.name == "shot" then
			local far = of(skill.far, size)
			event.shot = {
				use = act.use,
				skill = skill,
				x = you.x + act.dx * 2.4 * size,
				z = you.z + act.dz * 2.4 * size,
				dx = act.dx,
				dz = act.dz,
				way = 0, -- сколько пролетел
				far = if skill.lob then math.max(1, (act.far or far * 0.7) - 2.4 * size) else far,
				radius = of(skill.radius, size),
				size = size,
				met = {},
			}
			table.insert(world.shots, event.shot)
		else
			local far = act.far or (if skill.far then of(skill.far, size) * 0.6 else 0)
			event.pool = {
				use = act.use,
				skill = skill,
				x = you.x + act.dx * far,
				z = you.z + act.dz * far,
				radius = of(skill.radius, size),
				left = skill.lasts,
				tick = 0,
			}
			table.insert(world.pools, event.pool)
		end
		say(world, "hit", event)
	end
	if act.time >= act.long then
		you.act = nil
	end
	if act.speed > 0 and act.wave == 0 then
		local go = math.min(act.slide, act.speed * dt)
		act.slide -= go
		return act.dx, act.dz, go / dt
	end
	return mx * much, mz * much, run * skill.walk
end

local function stepShots(world, dt: number)
	for index = #world.shots, 1, -1 do
		local shot = world.shots[index]
		local skill = shot.skill
		local go = math.min(skill.speed * dt, shot.far - shot.way)
		local struck = false
		if not skill.lob then
			for _, other in foes(world, world.you) do -- весь отрезок пути за это время, чтобы быстрый не проскочил насквозь
				local x, z = other.x - shot.x, other.z - shot.z
				local along = math.clamp(x * shot.dx + z * shot.dz, 0, go)
				local near = shot.radius + girth(other)
				if not shot.met[other] and (x - shot.dx * along) ^ 2 + (z - shot.dz * along) ^ 2 < near * near then
					shot.met[other] = true
					if land(world, other, skill, shot.dx, shot.dz) and not skill.pierce then
						struck, go = true, along
						break
					end
				end
			end
			for _, rock in if skill.pierce or struck then {} else world.rocks do -- о скалу разбивается, деревья пролетает
				if rock.soft >= 8 and (rock.x - shot.x) ^ 2 + (rock.z - shot.z) ^ 2 < rock.r * rock.r then
					struck = true
					break
				end
			end
		end
		shot.x += shot.dx * go
		shot.z += shot.dz * go
		shot.way += go
		if struck or shot.way >= shot.far - 1e-3 then
			table.remove(world.shots, index)
			shot.gone = true
			if skill.lob then
				burst(world, skill, shot.x, shot.z, shot.radius)
			end
			say(world, "boom", { shot = shot, struck = struck })
		end
	end
end

local function stepPools(world, dt: number)
	local you = world.you
	for index = #world.pools, 1, -1 do
		local pool = world.pools[index]
		local skill = pool.skill
		pool.left -= dt
		pool.tick -= dt
		if skill.follow then
			pool.x, pool.z = you.x, you.z
		end
		if skill.pull then
			for _, other in foes(world, you) do
				local dx, dz, away = flat(pool.x - other.x, pool.z - other.z)
				if other.kind ~= "boss" and away < pool.radius + girth(other) and away > 0.5 then
					local x, z = other.x + dx * math.min(away, skill.pull * dt), other.z + dz * math.min(away, skill.pull * dt)
					if world.dry(x, z) then
						other.x, other.z = x, z
					end
				end
			end
		end
		if pool.tick <= 0 then
			pool.tick += skill.tick
			burst(world, skill, pool.x, pool.z, pool.radius)
		end
		if pool.left <= 0 or (skill.follow and you.dead) then
			pool.gone = true
			table.remove(world.pools, index)
		end
	end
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
			if away < 34 and (other.level >= beast.level + 3 or (weak and other.level >= beast.level - 1 and beast.calm < 6 and world.time > (beast.brave or 0))) then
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
	say(world, "wind", { beast = beast, zone = zone, seconds = beast.act.long, target = target, low = way.low })
end

local function strike(world, beast, act)
	local zone, way = act.zone, act.way
	local power = Hunt.health(beast.level) * 0.23 * way.power * (if beast.kind == "boss" then 1.15 else 1)
	local you = world.you
	for _, other in foes(world, beast) do
		if inside(zone, other) then
			if way.low and other.y > Hunt.OVER then -- перепрыгнул: тоже уворот
				zone.slip = zone.slip or other == you
				continue
			end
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
	if beast.stun > 0 or beast.net then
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
	local snap = if beast.act and beast.act.speed ~= 0 and beast.act.name ~= "breath" then 1 else math.min(1, dt * (if beast.kind == "you" then 13 else 7))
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
	local over = beast.kind == "you" and beast.y > Hunt.OVER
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

-- input: mx, mz куда бежать, ax, az куда целиться (единичная длина), auto: стрелять в ближайшего, если впереди никого,
-- bite, heavy, dash, jump, first, second, best, net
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
		beast.slow = math.max(0, beast.slow - dt)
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
			if beast.slow > 0 and not beast.act then
				speed *= if beast.kind == "boss" then 0.75 else 0.5
			end
			move(world, beast, dx, dz, speed, dt)
		end
	end
	stepShots(world, dt)
	stepPools(world, dt)
	stepNet(world, dt)
	part(world)
	stepEmbers(world, dt)
	world.best = math.max(world.best, you.level)
	return world.events
end

return Hunt
