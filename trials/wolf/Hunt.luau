-- Правила пробы «Ты сам чудовище»: кто куда бежит, кого кусает и как растёт.
-- Без Roblox API: на этих же правилах в tests/trial_wolf.luau играет робот, и видно темп охоты.
-- shortcut: вся охота считается у игрока, для пробы в одиночку. Для общей игры её надо перенести на сервер.
-- Бой двух питомцев (Bout.luau) уже считает сервер, удары и движение он берёт отсюда же.
local Hunt = {}

Hunt.LAST = 20 -- последний уровень
Hunt.BOSS_AT = 10 -- на этом уровне просыпается вепрь
Hunt.OVER = 1.6 -- выше этого низкий удар проходит под лапами
Hunt.UNLOCK = { first = 2, second = 4 } -- остальное доступно сразу
local GRACE = 90 -- первые секунды дикие питомцы новичка не трогают
local DODGE = 2.2 -- столько секунд после удачного уворота удары сильнее
local GUARD = 0.35 -- доля урона, которая проходит сквозь каменную кожу
local HELD, STEADY = 0.5, 3.5 -- в бою двух питомцев оглушение вдвое короче, и столько секунд после него новое не берёт
local GLIDE, RUSH = 0.7, 0.72 -- во сколько раз короче бросок к цели и рывок, чем написано у чудовища

-- Редкости диких питомцев, по порядку из Data.rarities. weight: как часто встречаются, tough: во сколько раз крепче игрока,
-- power: сила ударов, more: сколько лишних кругов и полос в особом ударе, need и beat: сколько раз и как быстро надо
-- затягивать сетку, gift: насколько сильнее такой питомец в руках игрока.
Hunt.RARITY = {
	{ weight = 60, tough = 14, power = 1, more = 0, need = 3, beat = 1.25, gift = 1 },
	{ weight = 26, tough = 18, power = 1.12, more = 1, need = 4, beat = 1.1, gift = 1.08 },
	{ weight = 11, tough = 23, power = 1.25, more = 2, need = 6, beat = 0.98, gift = 1.18 },
	{ weight = 3, tough = 29, power = 1.4, more = 3, need = 8, beat = 0.86, gift = 1.3 },
}
-- Сетка. weak: ниже этой доли здоровья питомца можно накрыть. Дальше он рвётся, и сетку надо затягивать в такт: кольцо
-- сжимается beat секунд, нажать надо за early до конца или не позже late, совсем точно: в пределах best (считается за два).
-- slips: столько промахов сетка терпит, again: перезарядка, если сетка соскользнула, torn: если порвана.
local NET = { cool = 5, again = 1.5, torn = 6, speed = 60, far = { 10, 24 }, radius = { 0.8, 1.2 }, weak = 0.3, early = 0.3, late = 0.12, best = 0.085, slips = 2, lead = 0.55, rest = 0.3 }
Hunt.NET = NET
local DOWN = 9 -- столько секунд питомец без сил лежит и ждёт сетку
local FURY = 0.6 -- ниже этой доли здоровья питомец свирепеет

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
		-- Ультимейт на охоте. Пока он начинается, клиент держит мир на месте и показывает сценку (Scene.luau), а удар приходится на первый же шаг после неё.
		-- long: сколько ещё питомец приходит в себя. near: ближе к себе не бьёт. path: по дороге накрывает полосу такой ширины в каждую сторону.
		scene = { name = "Падение метеорита", way = "scene", hit = 0.001, long = 1.5, power = 10, far = { 12, 20 }, near = { 5, 6 }, radius = { 7, 8 }, push = 34, heavy = true, burn = 4, stun = 1.6, walk = 0 },
	},
	StoneGolem = {
		name = "Каменный голем",
		speed = 0.75,
		health = 1.4,
		dash = { cool = 2.6, far = { 7, 10 }, power = 1.4 },
		jump = { high = { 1.4, 3.4 }, long = 0.6, cool = 0.5, land = { power = 0.9, radius = { 3.2, 2 }, push = 16 } }, -- тяжёлое приземление
		bite = { fist(0.2), fist(0.2), { way = "ring", hit = 0.3, long = 0.66, cool = 0.8, power = 2.6, radius = { 4.4, 2.5 }, push = 30, heavy = true, walk = 0.35 } },
		heavy = { way = "line", hit = 0.6, long = 1.1, cool = 3.2, power = 4.2, ahead = { 11, 8 }, wide = { 1.7, 1.2 }, push = 30, heavy = true, breaks = true, stun = 0.8, walk = 0.1 },
		first = { name = "Бросок валуна", icon = "Earth", way = "shot", lob = true, hit = 0.35, long = 0.7, cool = 6, power = 3, speed = 48, far = { 12, 28 }, radius = { 3, 2.5 }, push = 26, heavy = true, walk = 0.3 },
		second = { name = "Дрожь земли", icon = "star", way = "ring", hit = 0.35, long = 0.8, cool = 11, power = 1.6, radius = { 8, 7 }, push = 8, heavy = true, stun = 1.5, slow = 4, walk = 0.1 },
		best = { name = "Землетрясение", way = "ring", hit = 0.5, long = 2, power = 2.4, radius = { 5, 4 }, waves = 3, gap = 0.55, wider = 1.45, push = 24, heavy = true, stun = 0.7, slow = 3, guard = 7, walk = 0.25 },
		scene = { name = "Восстание горы", way = "scene", hit = 0.001, long = 1.5, power = 9.5, far = { 12, 20 }, near = { 6, 8 }, radius = { 7, 8 }, path = { 3, 3 }, push = 40, heavy = true, stun = 2.4, slow = 3, walk = 0 },
	},
	RiverDrake = {
		name = "Речной дрейк",
		speed = 0.93,
		health = 0.9,
		dash = { cool = 2, far = { 10, 14 }, power = 0.5 },
		jump = { high = { 3, 5 }, long = 0.8, cool = 0.15 },
		bite = { bolt(1.05, 0.4), bolt(1.05, 0.4), bolt(1.8, 0.55, true) },
		heavy = { way = "shot", hit = 0.5, long = 0.85, cool = 2.8, power = 3.4, speed = 120, far = { 13, 38 }, radius = { 0.8, 0.8 }, pierce = true, push = 36, heavy = true, breaks = true, slow = 3, walk = 0.25 },
		first = { name = "Ледяная струя", icon = "Water", way = "breath", long = 1.1, cool = 8, power = 0.4, reach = { 9, 9 }, push = 9, slow = 3, walk = 0.55 },
		second = { name = "Водоворот", icon = "star", way = "pool", hit = 0.3, long = 0.55, cool = 12, far = { 9, 18 }, lasts = 3.2, tick = 0.35, power = 0.5, radius = { 4.5, 4 }, pull = 24, slow = 1, walk = 0.5 },
		best = { name = "Большое половодье", way = "shot", hit = 0.5, long = 1, power = 6, speed = 36, far = { 12, 46 }, radius = { 4, 4 }, pierce = true, push = 60, heavy = true, stun = 1.4, slow = 4, walk = 0.2 },
		scene = { name = "Большое половодье", way = "scene", hit = 0.001, long = 1.5, power = 9.5, far = { 12, 20 }, near = { 6, 8 }, radius = { 7, 8 }, path = { 5, 5 }, push = 46, heavy = true, stun = 2, slow = 5, walk = 0 },
	},
	-- Те, кого ловят сеткой. Удары пока простые, у каждого будут свои.
	ShadowPanther = {
		name = "Теневая пантера",
		she = true,
		speed = 1.1,
		health = 0.82,
		dash = { cool = 1.7, far = { 10, 14 }, power = 0.7 },
		jump = { high = { 3.4, 5.5 }, long = 0.62, cool = 0.1 },
		bite = { claw(0.8, 0.07, 0.2, 0.26), claw(0.8, 0.07, 0.2, 0.26), claw(0.8, 0.07, 0.2, 0.26), claw(1.8, 0.15, 0.4, 0.48, true) },
		heavy = { way = "swing", hit = 0.34, long = 0.7, cool = 2.4, power = 3, reach = { 4.4, 2 }, slide = { 8, 12 }, cone = 0.1, push = 30, heavy = true, breaks = true, walk = 0.3 },
		first = { name = "Дымная завеса", icon = "Shadow", way = "ring", hit = 0.3, long = 0.6, cool = 9, power = 1, radius = { 7, 5 }, push = 4, heavy = true, stun = 0.8, slow = 4, walk = 0.5 },
		second = { name = "Прыжок из мрака", icon = "star", way = "leap", long = 0.6, cool = 9, power = 2.6, radius = { 4, 2.5 }, far = { 14, 18 }, high = { 4, 4 }, push = 20, heavy = true },
		best = { name = "Затмение", way = "pool", follow = true, hit = 0.4, long = 0.7, lasts = 5, tick = 0.4, power = 0.8, radius = { 6, 6 }, slow = 1, walk = 0.4 },
		scene = { name = "Затмение", way = "scene", hit = 0.001, long = 1.5, power = 9.5, far = { 12, 20 }, near = { 7, 8 }, radius = { 7, 8 }, path = { 3, 3 }, push = 34, heavy = true, stun = 2.2, slow = 3, walk = 0 },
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
		speed = 0.88,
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
		speed = 0.88,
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

-- body: во сколько раз крупнее или мельче волка того же уровня, ways: чем бьёт, по кругу, special: особый удар,
-- run: сколько шагает за секунду при росте 1, если лапы бегут как в жизни (число из src/shared/Creatures)
Hunt.kinds = {
	AshWolf = { body = 1, ways = { "lunge", "pounce" }, special = "rain" },
	StoneGolem = { body = 1.12, stands = true, ways = { "slam", "lunge" }, special = "quake" }, -- на двух ногах: на склоне не наклоняется
	RiverDrake = { body = 1.1, ways = { "lunge", "slam" }, special = "fan" },
	GoblinRaider = { body = 0.78, run = 8.78 },
	KoboldMiner = { body = 0.76, run = 8.12, peace = true }, -- рудокоп: первым не нападает, а тронешь, ответит весь лагерь. Опыта в нём вдвое больше
	ShadowPanther = { body = 1.05, ways = { "lunge", "lunge", "pounce" }, special = "fan" },
	Sabertooth = { body = 0.88, ways = { "lunge", "pounce" }, special = "rush" },
	FrostBear = { body = 0.82, ways = { "slam", "lunge" }, special = "quake" },
	Cerberus = { body = 1, ways = { "lunge", "slam" }, special = "fan" },
	StormGriffin = { body = 0.92, ways = { "pounce", "pounce", "slam" }, special = "rain" },
	RuneRhino = { body = 0.82, ways = { "charge", "slam" }, special = "rush" },
	MossBoar = { body = 0.8, ways = { "charge", "slam", "pounce", "charge", "charge" }, special = "quake" },
}

-- Удары соперников. Сперва на земле видно, куда придётся удар (wind секунд), потом сам удар и передышка (rest).
-- line: полоса вперёд, circle: круг, at: "self" вокруг себя, "target" там, где стоит цель. low: можно перепрыгнуть.
Hunt.ways = {
	lunge = { shape = "line", wind = 0.55, rest = 0.7, long = { 6, 5 }, wide = { 1.5, 0.8 }, power = 1 },
	charge = { shape = "line", wind = 0.85, rest = 1, long = { 14, 9 }, wide = { 2, 1 }, power = 1.35, low = true },
	slam = { shape = "circle", at = "self", wind = 0.75, rest = 0.9, radius = { 5, 2 }, power = 1.25, low = true },
	pounce = { shape = "circle", at = "target", wind = 0.7, rest = 0.85, radius = { 3, 1.6 }, far = { 9, 9 }, power = 1.1 },
}
-- Особые удары: сразу несколько мест на земле. count: сколько их у обычного питомца, редкие добавляют more из RARITY.
-- fan: полосы веером, rain: круги падают вокруг цели один за другим, quake: круги бегут к цели, rush: несколько бросков подряд.
Hunt.specials = {
	fan = { wind = 0.9, rest = 1, count = 3, gap = 0, spread = 0.42, far = { 9, 8 }, long = { 11, 9 }, wide = { 1, 0.8 }, power = 1 },
	rain = { wind = 0.85, rest = 0.6, count = 4, gap = 0.24, far = { 14, 16 }, radius = { 2.2, 2 }, power = 0.9 },
	quake = { wind = 0.7, rest = 0.9, count = 4, gap = 0.16, far = { 12, 12 }, radius = { 2.6, 2 }, power = 1, low = true },
	rush = { wind = 0.5, rest = 1.1, count = 2, far = { 12, 9 } },
}

function Hunt.size(level: number): number
	return 0.85 + 0.075 * (level - 1)
end
function Hunt.health(level: number): number
	return 60 * 1.3 ^ (level - 1)
end
function Hunt.bite(level: number): number
	return 12 * 1.24 ^ (level - 1)
end
-- Лапы волка размера 1 бегут со скоростью 15.5. Если бежать намного быстрее, чем умеют лапы, они мельтешат.
function Hunt.speed(level: number): number
	return 16.5 + 0.4 * (level - 1)
end
-- Опыт за гоблина такого уровня.
function Hunt.worth(level: number): number
	return 2 * 1.26 ^ (level - 1)
end
-- Сколько опыта надо, чтобы вырасти. На первом уровне это восемь гоблинов своего уровня, дальше каждый раз на семь больше,
-- а после вепря ещё и на пятую часть дольше за каждый уровень: уровень остаётся у питомца навсегда, высокий надо заслужить.
function Hunt.need(level: number): number
	return (8 + 7 * (level - 1)) * 1.2 ^ math.max(0, level - Hunt.BOSS_AT) * Hunt.worth(level)
end
local function of(pair, size: number): number
	return pair[1] * size + pair[2]
end
Hunt.of = of
local function sizeOf(beast): number
	return Hunt.size(beast.level) * (if beast.kind == "boss" then 1.2 else 1)
end
Hunt.sizeOf = sizeOf
-- Половина толщины тела: на столько ближе достаёт удар.
local function girth(beast): number
	return 2.1 * sizeOf(beast) * (if beast.kind == "prey" then 0.6 else 1)
end
Hunt.girth = girth

local CROWD = { 4, 6 } -- сколько мелочи в каждом лагере
local RETURN = 25 -- через столько секунд лагерь снова полон
local WILDS, FIRST, EVERY = 2, 90, { 130, 200 } -- диких питомцев сразу, когда приходит первый и через сколько следующие
local REST = 120 -- столько секунд питомец отдыхает после поражения, если его есть кем заменить
local EARLY = 8 -- раньше вепрь не просыпается, даже если игрок пришёл уже взрослым
local STAY = { 220, 60 } -- сколько питомец гостит на острове: всегда и ещё за каждую редкость
local SIGHT = { 3, 17 } -- с какого расстояния гоблины бросаются на игрока: на его размер и запас
local LEASH = 50 -- дальше от своего лагеря гоблины не гонятся
local STUNG = 5 -- но столько секунд после раны дерутся где угодно: спину под удары никто не подставляет
local ASLEEP = 120 -- мелочь дальше этого от игрока замирает: её всё равно не видно
local JAB = { hit = 0.45, long = 0.85, cool = { 1.3, 1.1 }, reach = 1.6, power = 0.055, crowd = 3 } -- удар гоблина, crowd: бьют сразу не больше
Hunt.prey = { "GoblinRaider", "KoboldMiner" }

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
		tough = if kind == "prey" then 0.36 elseif kind == "boss" then 30 else 1,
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

local function newHerd(world, camp)
	local you = world.you
	local level = math.max(camp.level, you.level - 4, 1) -- к окрепшему игроку и у входа приходят звери посильнее
	local herd = { camp = camp, x = camp.x, z = camp.z, species = Hunt.prey[if camp.calm or math.random() < 0.75 then 1 else 2], level = level, left = 0, angry = 0 }
	for _ = 1, math.random(CROWD[1], CROWD[2]) do
		local px, pz = spot(world, herd.x, herd.z, 0, 10)
		spawn(world, "prey", herd.species, level, px, pz, { herd = herd, wait = math.random() * 3, cool = math.random() })
		herd.left += 1
	end
	table.insert(world.herds, herd)
end

-- Можно ли его поймать вообще: такой же редкости или лучше у игрока ещё нет.
function Hunt.wanted(world, beast): boolean
	return beast.kind == "rival" and beast.rarity > (world.ranks[beast.species] or 0)
end

local function roll(): number
	local total = 0
	for _, rarity in Hunt.RARITY do
		total += rarity.weight
	end
	local left = math.random() * total
	for index, rarity in Hunt.RARITY do
		left -= rarity.weight
		if left <= 0 then
			return index
		end
	end
	return 1
end

-- Приходит дикий питомец: чаще тот, кого у игрока нет.
local function visit(world)
	local you, rarity = world.you, roll()
	local list, here = {}, {}
	for _, beast in world.beasts do
		here[beast.species] = beast.kind == "rival" or nil
	end
	for species in Hunt.heroes do
		if not here[species] then
			for _ = 1, if rarity > (world.ranks[species] or 0) then 6 else 1 do
				table.insert(list, species)
			end
		end
	end
	table.sort(list) -- порядок в таблице Roblox не обещает, а робот должен повторять свои партии
	local x, z = spot(world, you.x, you.z, 60, 170)
	local level = math.clamp(world.level(x, z), you.level - 1, you.level + 1) + (if rarity > 2 then 1 else 0)
	local species = list[math.random(#list)]
	local beast = spawn(world, "rival", species, math.clamp(level, 2, Hunt.LAST), x, z, {
		name = Hunt.heroes[species].name,
		rarity = rarity,
		tough = Hunt.RARITY[rarity].tough,
		turn = 1, -- какой удар следующий
		cool = 1,
		think = math.random() * 0.4,
		stay = STAY[1] + STAY[2] * rarity,
	})
	say(world, "appear", { beast = beast })
	return beast
end
Hunt.visit = visit -- роботу и показу

-- Преграды по клеткам в 16 стадов: на большом острове их сотни, и каждый зверь смотрит только на ближние.
local BLOCK = 16
local function blockOf(x: number, z: number): number
	return x // BLOCK * 4096 + z // BLOCK
end
local function sort(rocks): { [number]: { any } }
	local blocks = {}
	for _, rock in rocks do
		local reach = rock.r + 10 -- с запасом на самого большого зверя
		for i = (rock.x - reach) // BLOCK, (rock.x + reach) // BLOCK do
			for j = (rock.z - reach) // BLOCK, (rock.z + reach) // BLOCK do
				local key = i * 4096 + j
				blocks[key] = blocks[key] or {}
				table.insert(blocks[key], rock)
			end
		end
	end
	return blocks
end

-- Всё, что есть у зверя, за которого играет человек.
local function arm(beast)
	beast.cools = { bite = 0, heavy = 0, dash = 0, jump = 0, first = 0, second = 0, best = 0, net = 0 }
	beast.keys = {} -- что нажато сейчас, next: какой приём ждёт своей очереди
	beast.combo, beast.chain, beast.fury, beast.guard = 0, 0, 0, 0
	beast.rage = 0 -- шкала ультимейта от 0 до 1
	beast.acts = 0 -- сколько приёмов уже начал
end

-- place: остров, см. Isle.place. dry(x, z): можно ли тут стоять, home: где появляется игрок, lair: поляна вепря, shut: насколько близко к ней можно подойти, пока он спит, rocks: преграды
-- из common/Rocks, level(x, z): какого уровня тут звери, camps: { x, z, level, calm = без рудокопов } лагеря мелочи.
-- hero: за кого играет, из Hunt.heroes, pack, ranks и grown: кого уже поймал раньше, какой они редкости и как выросли
function Hunt.new(place, hero: string, pack: { string }?, ranks: { [string]: number }?, grown: { [string]: { number } }?)
	local world = {
		time = 0,
		count = 0,
		beasts = {},
		camps = place.camps,
		herds = {},
		embers = {},
		shots = {}, -- летящие снаряды игрока
		pools = {}, -- места, которые бьют сами: буря, водоворот
		dangers = {}, -- куда вот-вот придутся особые удары соперников
		events = {},
		later = {}, -- { время, дело }
		pack = pack or { hero }, -- в кого игрок умеет превращаться
		ranks = ranks or { [hero] = 1 }, -- какой они редкости
		grown = grown or {}, -- { уровень, опыт } каждого: они у питомца навсегда. Про того, кем играет сейчас, верит you, см. Hunt.keep
		tired = {} :: { [string]: number }, -- кто отдыхает после поражения и до какого времени
		net = nil :: any, -- сетка: летит или держит
		wait = FIRST, -- через столько секунд придёт следующий питомец
		dry = place.dry,
		level = place.level,
		rocks = place.rocks,
		blocks = sort(place.rocks),
		home = place.home,
		lair = place.lair,
		kills = 0,
		deaths = 0,
		best = 1,
		boss = nil :: any,
		won = nil :: number?,
	} :: any
	if place.shut then -- вход в логово закрыт, пока вепрь не проснулся
		local x0, z0, near = place.lair[1], place.lair[2], place.shut ^ 2
		world.dry = function(x: number, z: number): boolean
			return place.dry(x, z) and (world.boss ~= nil or (x - x0) ^ 2 + (z - z0) ^ 2 > near)
		end
	end
	local own = world.grown[hero] or { 1, 0 }
	world.you = spawn(world, "you", hero, own[1], place.home[1], place.home[2], {
		fz = -1,
		food = own[2],
		name = "Вы",
		gift = Hunt.RARITY[world.ranks[hero] or 1].gift, -- насколько сильнее из-за редкости
		tough = Hunt.heroes[hero].health * Hunt.RARITY[world.ranks[hero] or 1].gift,
	})
	arm(world.you)
	for _, camp in place.camps do
		newHerd(world, camp)
	end
	return world
end

-- Сколько секунд питомцу ещё отдыхать после поражения. Ноль: готов.
function Hunt.tired(world, species: string): number
	return math.max(0, (world.tired[species] or 0) - world.time)
end

-- Кто заменит упавшего: самый взрослый из отдохнувших.
local function spare(world): string?
	local best, top = nil, 0
	for _, species in world.pack do
		local level = if world.grown[species] then world.grown[species][1] else 1
		if species ~= world.you.species and Hunt.tired(world, species) == 0 and level > top then
			best, top = species, level
		end
	end
	return best
end

-- Запоминает, как вырос тот, кем игрок играет сейчас.
function Hunt.keep(world)
	world.grown[world.you.species] = { world.you.level, world.you.food }
end

-- Игрок меняет чудовище: доля здоровья остаётся, а уровень и опыт у каждого свои.
function Hunt.swap(world, hero: string)
	local you = world.you
	local share = you.hp / you.max
	Hunt.keep(world)
	local own = world.grown[hero] or { 1, 0 }
	you.species, you.level, you.food = hero, own[1], own[2]
	you.gift = Hunt.RARITY[world.ranks[hero] or 1].gift
	you.tough = Hunt.heroes[hero].health * you.gift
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

-- Особые удары этого зверя отменяются: его сбили, поймали или он упал.
local function calm(world, beast)
	for index = #world.dangers, 1, -1 do
		if world.dangers[index].by == beast then
			say(world, "fade", { danger = table.remove(world.dangers, index) })
		end
	end
end

-- Дикий питомец уходит с острова. won: после победы над игроком.
local function leave(world, beast, won: boolean?)
	beast.dead = true
	calm(world, beast)
	table.remove(world.beasts, table.find(world.beasts, beast) :: number)
	say(world, "gone", { beast = beast, won = won })
end

local function die(world, beast, by)
	beast.dead = true
	if world.ring then -- в бою двух питомцев дальше решает Bout.luau
		beast.hp, beast.act, beast.hop, beast.burn, beast.next = 0, nil, nil, nil, nil
		say(world, "die", { beast = beast, by = by, quits = {} })
		return
	end
	table.remove(world.beasts, table.find(world.beasts, beast) :: number)
	local you, quits = world.you, {}
	for _, other in if beast == you then world.beasts else {} do -- дикие, с которыми бился упавший игрок, уходят
		if other.kind == "rival" and (other == by or other.target == you or (other.anger == you and other.calm < 12)) then
			table.insert(quits, other)
		end
	end
	say(world, "die", { beast = beast, by = by, quits = quits })
	if beast.kind == "you" then
		world.deaths += 1
		local lost = beast.food * 0.3 -- уровень остаётся, часть опыта лежит там, где упал
		beast.food -= lost
		if lost > 0 then
			drop(world, beast.x, beast.z, lost, 8)
		end
		after(world, 1.6, function()
			for _, other in quits do
				if not other.dead then
					leave(world, other, true)
				end
			end
		end)
		after(world, 3, function()
			local hero, fell = spare(world), beast.species
			if hero then -- его подменяет другой, ближе ко входу, чем упал прежний
				world.tired[fell] = world.time + REST
				Hunt.swap(world, hero)
				beast.x, beast.z = spot(world, beast.x + (world.home[1] - beast.x) * 0.35, beast.z + (world.home[2] - beast.z) * 0.35, 0, 30)
			else -- подменить некому: встаёт сам, у входа и ослабленный
				beast.x, beast.z = spot(world, world.home[1], world.home[2], 0, 12)
				beast.rage = 0
			end
			beast.dead, beast.safe, beast.stun, beast.act, beast.burn, beast.hop = false, 2.5, 0, nil, nil, nil
			beast.next, beast.flee = nil, nil
			beast.y, beast.kx, beast.kz, beast.vx, beast.vz = 0, 0, 0, 0, 0
			beast.max = Hunt.health(beast.level) * beast.tough
			beast.hp = beast.max * (if hero then 1 else 0.5)
			table.insert(world.beasts, beast)
			say(world, "back", { beast = beast, fell = if hero then fell else nil })
		end)
		return
	end
	local many = if beast.kind == "prey" then (if Hunt.kinds[beast.species].peace then 2 else 1) elseif beast.kind == "rival" then 6 + 3 * beast.rarity else 60
	if by == you then
		world.kills += 1
		drop(world, beast.x, beast.z, Hunt.worth(beast.level) * many, if beast.kind == "prey" then 3 elseif beast.kind == "rival" then 12 else 24)
	end
	if beast.kind == "prey" then
		local herd = beast.herd
		herd.left -= 1
		if herd.left == 0 then
			table.remove(world.herds, table.find(world.herds, herd) :: number)
			local function back()
				if (you.x - herd.camp.x) ^ 2 + (you.z - herd.camp.z) ^ 2 < 45 ^ 2 then -- не на глазах у игрока
					after(world, 4, back)
				else
					newHerd(world, herd.camp)
				end
			end
			after(world, RETURN, back)
		end
	elseif beast.kind == "boss" and by == you then
		world.won = world.time
		say(world, "win", {})
	end
end

-- Рана. push: насколько отбрасывает, heavy: сбивает замах соперника, breaks: сбивает и вепря.
-- Возвращает false, если цель увернулась.
local function hurt(world, by, to, amount: number, dx: number, dz: number, push: number, heavy: boolean?, breaks: boolean?): boolean
	if to.dead or to.net or to.down then -- под сеткой и без сил его уже не добить
		return false
	end
	local act, you = to.act, world.you
	if to.safe > 0 or (act and (act.name == "dash" or act.name == "leap" or act.name == "scene")) then
		return false
	end
	if world.mute then -- только показываем: раны считает сервер
		return true
	end
	if to.kind == "you" then
		amount *= if to.guard > 0 then GUARD else 1
		to.rage = math.min(1, to.rage + amount / to.max * 0.8)
	end
	to.hp -= amount
	to.calm = 0
	to.anger = by
	local caught = breaks and act and (act.name == "wind" or act.name == "cast") -- попал тяжёлым прямо в замах
	if to.kind ~= "boss" then
		to.kx += dx * push
		to.kz += dz * push
	end
	if (caught and (to.kind == "rival" or world.time > (to.firm or 0))) or (heavy and act and to.kind == "rival" and world.time > (to.firm or 0)) then
		to.act, to.stun, to.firm = nil, if caught then 1.1 else 0.6, world.time + 6 -- сбить можно, но не подряд
		to.again = 0
		calm(world, to)
		say(world, "stagger", { beast = to })
	elseif breaks and to.kind == "you" and act and act.wave == 0 and act.skill and world.time > (to.firm or 0) then -- тяжёлый удар сбивает чужой замах
		to.act, to.next, to.stun, to.firm = nil, nil, 0.45, world.time + STEADY
		say(world, "stagger", { beast = to })
	elseif heavy and to.kind == "prey" then -- гоблин от сильного удара теряет замах
		to.act, to.stun = nil, math.max(to.stun, 0.35)
	end
	if to.kind == "prey" and by == you then
		to.herd.angry = world.time + 8 -- вступается весь лагерь
	end
	say(world, "hurt", { beast = to, by = by, amount = amount, heavy = heavy, kx = dx * push, kz = dz * push })
	if to.hp <= 0 and by == you and Hunt.wanted(world, to) then -- нужного питомца не убить: он падает без сил
		to.hp, to.down, to.act, to.burn, to.again = 1, DOWN, nil, nil, 0
		to.y, to.stun, to.slow = 0, 0, 0
		calm(world, to)
		say(world, "down", { beast = to })
	elseif to.hp <= 0 then
		die(world, to, by)
	elseif (to.kind == "rival" or to.kind == "boss") and not to.fury and to.hp < to.max * FURY then
		to.fury = true
		say(world, "fury", { beast = to })
	end
	return true
end

local function foes(world, beast): { any }
	local result = {}
	for _, other in world.beasts do
		if other ~= beast and not other.dead and (beast.kind == "you" or other.kind == "you") then -- друг друга звери не трогают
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

-- Удар игрока you приёмом skill: рана и всё, что приём оставляет после себя.
local function land(world, you, other, skill, dx: number, dz: number): boolean
	local power = Hunt.bite(you.level) * skill.power * you.gift * (if you.fury > 0 then 1.5 else 1)
	if not hurt(world, you, other, power, dx, dz, skill.push or 0, skill.heavy, skill.breaks) then
		return false
	end
	if world.mute then
		return true
	end
	if skill ~= Hunt.heroes[you.species].best and skill.way ~= "scene" then -- сам себя ультимейт не заряжает
		you.rage = math.min(1, you.rage + skill.power / 70)
	end
	if skill.burn then
		ignite(world, you, other, skill.burn)
	end
	other.slow = math.max(other.slow, skill.slow or 0)
	if skill.stun and other.kind == "you" then
		if world.time > (other.firm or 0) and not other.dead then
			other.act, other.next, other.stun, other.firm = nil, nil, skill.stun * HELD, world.time + skill.stun * HELD + STEADY
		end
	elseif skill.stun and other.kind ~= "boss" then
		other.stun = math.max(other.stun, skill.stun)
	end
	return true
end

-- Всех, кто не дальше radius от точки.
local function burst(world, you, skill, x: number, z: number, radius: number): number
	local touched = 0
	for _, other in foes(world, you) do
		local dx, dz, away = flat(other.x - x, other.z - z)
		if away < radius + girth(other) and land(world, you, other, skill, dx, dz) then
			touched += 1
		end
	end
	return touched
end

-- Ближайший, на кого смотрит игрок: к нему сам дотягивается удар. cone: косинус угла, дальше которого не ищем.
local function aimed(world, you, ax: number, az: number, reach: number, cone: number)
	local best, score = nil, math.huge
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
	local reach = if far then of(skill.far, size) else of(skill.slide, size) * GLIDE
	return aimed(world, you, input.ax, input.az, reach, if far then FAR_CONE else 0.1) or (far and input.auto and aimed(world, you, input.ax, input.az, reach, -2)) or nil
end

-- Ультимейт: на охоте у кого-то свой, с длинной сценкой. В бою двоих её нет, там важна скорость.
function Hunt.best(world, species: string)
	local hero = Hunt.heroes[species]
	return if hero.scene and not world.ring then hero.scene else hero.best
end

-- Куда бросить камень, чтобы задеть побольше: крупные важнее мелочи, те, кто впереди, важнее тех, кто за спиной.
local WEIGHT = { prey = 1, rival = 5, boss = 8 }
local function thick(world, you, skill, ax: number, az: number): (number, number)
	local size = sizeOf(you)
	local far, near, radius = of(skill.far, size), of(skill.near, size), of(skill.radius, size)
	local bx, bz, score = you.x + ax * far * 0.6, you.z + az * far * 0.6, 0
	for _, one in foes(world, you) do
		local dx, dz, away = flat(one.x - you.x, one.z - you.z)
		if away > far + girth(one) then
			continue
		end
		if away < near then -- совсем рядом: упадёт чуть дальше, волной всё равно накроет
			if away < 0.5 then
				dx, dz = ax, az
			end
			away = near
		end
		local x, z, value = you.x + dx * away, you.z + dz * away, 3 * (dx * ax + dz * az)
		for _, other in foes(world, you) do
			if (other.x - x) ^ 2 + (other.z - z) ^ 2 < radius ^ 2 then
				value += (WEIGHT[other.kind] or 1) * 2
			end
		end
		if value > score then
			bx, bz, score = x, z, value
		end
	end
	for share = 10, 3, -1 do -- в воду не бросает: ближе к себе
		local x, z = you.x + (bx - you.x) * share / 10, you.z + (bz - you.z) * share / 10
		if world.dry(x, z) then
			return x, z
		end
	end
	return you.x + ax * 2, you.z + az * 2
end

-- Начало приёма: куда и как быстро. auto: на телефоне стреляем в ближайшего, если впереди никого.
local function begin(world, you, name: string, skill, input, running: boolean)
	local size, way = sizeOf(you), skill.way
	local dx, dz, reach = input.ax, input.az, 0
	local act = { name = way, skill = skill, use = name, time = 0, long = skill.long, dx = dx, dz = dz, speed = 0, wave = 0, tick = 0.15 } :: any
	if way == "swing" or way == "line" or way == "ring" then
		reach = if skill.slide then of(skill.slide, size) * GLIDE elseif way == "line" then of(skill.ahead, size) else of(skill.radius, size)
	elseif skill.far then
		reach = of(skill.far, size)
	end
	local long = way == "shot" or way == "pool"
	local target = aimed(world, you, dx, dz, reach, if long then FAR_CONE else 0.1)
	if not target and long and input.auto then
		target = aimed(world, you, dx, dz, reach, -2)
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
	if way == "scene" then
		local x, z = thick(world, you, skill, dx, dz)
		act.x, act.z = x, z
		act.dx, act.dz = flat(x - you.x, z - you.z)
		you.hop, you.y = nil, 0
	end
	if skill.guard then
		you.guard = skill.guard
	end
	you.acts += 1
	act.id = you.acts
	you.act, you.cools[name] = act, skill.cool or 0
	if way == "leap" then
		you.hop = nil
	end
	say(world, "skill", { beast = you, use = name, skill = skill, combo = you.combo, act = act })
end

-- Сетка

-- Удержит ли его сетка. nil: такого не поймать никогда, false: пока слишком здоров.
function Hunt.ripe(world, beast): boolean?
	if not Hunt.wanted(world, beast) then
		return nil
	end
	return beast.down ~= nil or beast.hp <= beast.max * NET.weak
end

-- В кого полетит сетка, если бросить сейчас: сперва те, кого она удержит.
function Hunt.prize(world, input)
	local you, best, score = world.you, nil, math.huge
	local reach = of(NET.far, sizeOf(you))
	for _, other in world.beasts do
		local ripe = Hunt.ripe(world, other)
		if ripe ~= nil and not other.net then
			local dx, dz, away = flat(other.x - you.x, other.z - you.z)
			local gap, ahead = away - girth(other), dx * input.ax + dz * input.az
			local value = gap * (1.6 - ahead) + (if ripe then 0 else 1000)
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

-- Сетка долетела: накрывает или соскальзывает. Накрытого надо ещё удержать, см. tug.
local function snare(world, net, beast)
	local you = world.you
	if not Hunt.ripe(world, beast) then
		world.net, net.gone = nil, true
		you.cools.net = math.min(you.cools.net, NET.again)
		say(world, "slip", { beast = beast, net = net, why = if beast.kind == "boss" then "boss" elseif Hunt.wanted(world, beast) then "strong" else "own" })
		return
	end
	local rarity = Hunt.RARITY[beast.rarity]
	net.on, net.need, net.got, net.slips = beast, rarity.need, 0, 0
	net.beat = rarity.beat * (if beast.down then 1.15 else 1) -- обессиленный рвётся медленнее
	net.time, net.lead = 0, NET.lead
	beast.net, beast.act, beast.burn, beast.y, beast.calm, beast.again = net, nil, nil, 0, 0, 0
	beast.vx, beast.vz, beast.kx, beast.kz = 0, 0, 0, 0
	you.act, you.hop, you.y, you.next = nil, nil, 0, nil -- держит верёвку и никуда не бежит
	calm(world, beast)
	say(world, "snare", { beast = beast, net = net })
end

-- Зверь рвётся из сетки: pressed значит, что игрок только что затянул её.
local function tug(world, net, dt: number, pressed: boolean)
	local you, beast = world.you, net.on
	you.safe = 0.3 -- пока держит, его не трогают
	local dx, dz, away = flat(beast.x - you.x, beast.z - you.z)
	if away > 0 then
		you.fx, you.fz = dx, dz
	end
	if net.lead > 0 then
		net.lead -= dt
		return
	end
	net.time += dt
	local left = net.beat - net.time -- сколько осталось до конца такта
	if pressed then
		local close = math.abs(left)
		local good = left <= NET.early and left >= -NET.late
		net.got += if close <= NET.best then 2 elseif good then 1 else 0
		net.slips += if good then 0 else 1
		say(world, if close <= NET.best then "great" elseif good then "good" else "miss", { beast = beast, net = net })
	elseif left < -NET.late then
		net.slips += 1
		say(world, "miss", { beast = beast, net = net })
	else
		return
	end
	net.time, net.lead = 0, NET.rest
	if net.got >= net.need then
		world.net, net.gone, beast.net, beast.down = nil, true, nil, nil
		beast.dead = true
		table.remove(world.beasts, table.find(world.beasts, beast) :: number)
		local fresh = not world.ranks[beast.species]
		if fresh then
			table.insert(world.pack, beast.species)
		end
		world.ranks[beast.species] = beast.rarity
		world.tired[beast.species] = nil -- этот полон сил
		Hunt.keep(world)
		local own = world.grown[beast.species]
		if not own or own[1] < beast.level then -- приходит с тем уровнем, на каком пойман. Тот, что уже вырос у игрока, не убавится
			world.grown[beast.species] = { beast.level, 0 }
		end
		if you.species == beast.species then -- играл таким же, но попроще
			own = world.grown[beast.species]
			you.level, you.food = own[1], own[2]
			Hunt.swap(world, beast.species)
		end
		you.cools.net = 1
		drop(world, beast.x, beast.z, Hunt.worth(beast.level) * (10 + 5 * beast.rarity), 14) -- ловить выгоднее, чем добить
		say(world, "caught", { beast = beast, net = net, fresh = fresh })
	elseif net.slips > NET.slips then -- вырвался: отдышался и злится
		world.net, net.gone, beast.net, beast.down = nil, true, nil, nil
		beast.hp = math.max(beast.hp, beast.max * 0.42)
		beast.stun, beast.cool, beast.calm, beast.anger = 0, 0.5, 0, you
		beast.brave = world.time + 10
		you.cools.net = NET.torn
		say(world, "free", { beast = beast, net = net })
	end
end

local function stepNet(world, dt: number, input)
	local net, you = world.net, world.you
	local pressed = input.net and not world.gripped
	world.gripped = input.net
	if not net then
		return
	end
	if net.on then
		tug(world, net, dt, pressed)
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
Hunt.ORDER = ORDER
local SOON = 0.5 -- приём, которому осталось перезаряжаться не дольше, тоже дождётся
local function stepYou(world, you, input, dt: number): (number, number, number)
	local hero, size, cools = Hunt.heroes[you.species], sizeOf(you), you.cools
	for name, left in cools do
		cools[name] = math.max(0, left - dt)
	end
	you.fury = math.max(0, you.fury - dt)
	you.guard = math.max(0, you.guard - dt)
	you.chain = math.max(0, you.chain - dt)
	if you.stun > 0 then -- оглушён: так бывает только в бою двух питомцев
		input = { mx = 0, mz = 0, ax = you.fx, az = you.fz }
	end
	local held = world.net and world.net.on
	if held then -- обеими лапами держит сетку и отходит на длину верёвки, чтобы пойманного было видно
		local dx, dz, away = flat(you.x - held.x, you.z - held.z)
		if away == 0 then
			dx, dz = -you.fx, -you.fz
		end
		return dx, dz, if away < girth(you) + girth(held) + 4 * size then 9 else 0
	end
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
				burst(world, you, fall, you.x, you.z, of(fall.radius, size))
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
		you.acts += 1
		act = { id = you.acts, name = "dash", time = 0, long = 0.26, dx = dx, dz = dz, speed = of(hero.dash.far, size) * RUSH / 0.26, met = {} } :: any
		you.act, cools.dash = act, hero.dash.cool
		for _, other in world.beasts do -- рванул из-под занесённого удара: если не заденет, это уворот
			if other.act and other.act.name == "wind" and inside(other.act.zone, you) then
				other.act.zone.slip = true
			end
		end
		for _, danger in world.dangers do
			if danger.left < 0.5 and inside(danger.zone, you) then
				danger.zone.slip = true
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
					skill = Hunt.best(world, you.species)
					you.rage = 0
				end
				begin(world, you, name, skill, input, much > 0)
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
				land(world, you, other, { power = hero.dash.power, push = 14 }, dx, dz)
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
			local touched = burst(world, you, skill, you.x, you.z, radius)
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
					land(world, you, other, skill, dx, dz)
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
					event.touched += if land(world, you, other, skill, dx, dz) then 1 else 0
				end
			end
		elseif act.name == "line" then
			local zone = { shape = "line", x = you.x, z = you.z, dx = act.dx, dz = act.dz, long = of(skill.ahead, size), wide = of(skill.wide, size) }
			for _, other in foes(world, you) do
				if inside(zone, other) then
					event.touched += if land(world, you, other, skill, act.dx, act.dz) then 1 else 0
				end
			end
			event.zone = zone
		elseif act.name == "ring" then
			event.x, event.z = you.x, you.z
			event.radius = of(skill.radius, size) * (skill.wider or 1) ^ (act.wave - 1)
			event.touched = burst(world, you, skill, you.x, you.z, event.radius)
		elseif act.name == "scene" then
			event.x, event.z, event.radius = act.x, act.z, of(skill.radius, size)
			local along = (act.x - you.x) * act.dx + (act.z - you.z) * act.dz
			local road = skill.path and { shape = "line", x = you.x, z = you.z, dx = act.dx, dz = act.dz, long = along, wide = of(skill.path, size) }
			for _, other in foes(world, you) do
				other.safe = 0 -- от такого не увернуться
				local _, _, away = flat(other.x - act.x, other.z - act.z)
				if road and away >= event.radius + girth(other) and inside(road, other) then -- остальных накроет сам удар
					event.touched += if land(world, you, other, skill, act.dx, act.dz) then 1 else 0
				end
			end
			event.touched += burst(world, you, skill, act.x, act.z, event.radius)
		elseif act.name == "shot" then
			local far = of(skill.far, size)
			world.count += 1
			event.shot = {
				id = world.count,
				by = you,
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
			if not world.quiet then
				table.insert(world.shots, event.shot)
			end
		else
			local far = act.far or (if skill.far then of(skill.far, size) * 0.6 else 0)
			event.pool = {
				by = you,
				use = act.use,
				skill = skill,
				x = you.x + act.dx * far,
				z = you.z + act.dz * far,
				radius = of(skill.radius, size),
				left = skill.lasts,
				tick = 0,
			}
			if not world.quiet then
				table.insert(world.pools, event.pool)
			end
		end
		say(world, "hit", event)
	end
	if act.time >= act.long or (input.skip and act.wave > 0) then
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
		if not skill.lob and not shot.ghost then -- ghost: чужой снаряд на экране, во что он попал, скажет сервер
			for _, other in foes(world, shot.by) do -- весь отрезок пути за это время, чтобы быстрый не проскочил насквозь
				local x, z = other.x - shot.x, other.z - shot.z
				local along = math.clamp(x * shot.dx + z * shot.dz, 0, go)
				local near = shot.radius + girth(other)
				if not shot.met[other] and (x - shot.dx * along) ^ 2 + (z - shot.dz * along) ^ 2 < near * near then
					shot.met[other] = true
					if land(world, shot.by, other, skill, shot.dx, shot.dz) and not skill.pierce then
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
				burst(world, shot.by, skill, shot.x, shot.z, shot.radius)
			end
			say(world, "boom", { shot = shot, struck = struck })
		end
	end
end

local function stepPools(world, dt: number)
	for index = #world.pools, 1, -1 do
		local pool = world.pools[index]
		local skill, you = pool.skill, pool.by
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
			burst(world, you, skill, pool.x, pool.z, pool.radius)
		end
		if pool.left <= 0 or (skill.follow and you.dead) then
			pool.gone = true
			table.remove(world.pools, index)
		end
	end
end

-- Сколько гоблинов бьют прямо сейчас: толпа не нападает вся разом.
local function busy(world): number
	local count = 0
	for _, other in world.beasts do
		if other.kind == "prey" and other.act then
			count += 1
		end
	end
	return count
end

-- Мелочь: гоблины бросаются на игрока всем лагерем, рудокопы только в ответ. Бегут так быстро, как умеют их лапы.
local function stepPrey(world, beast, dt: number): (number, number, number)
	local you, herd, kind = world.you, beast.herd, Hunt.kinds[beast.species]
	local size = sizeOf(beast)
	local pace = kind.run * size * kind.body * 1.35
	beast.cool = math.max(0, beast.cool - dt)
	local dx, dz, away = flat(you.x - beast.x, you.z - beast.z)
	local act = beast.act
	if act then
		act.time += dt
		if not act.done and act.time >= JAB.hit then
			act.done = true
			if not you.dead and away < girth(beast) + girth(you) + JAB.reach * size then
				hurt(world, beast, you, Hunt.health(beast.level) * JAB.power, dx, dz, 5)
			end
		end
		if act.time >= JAB.long then
			beast.act = nil
		end
		return 0, 0, 0
	end
	local far = math.sqrt((beast.x - herd.camp.x) ^ 2 + (beast.z - herd.camp.z) ^ 2)
	local sees = SIGHT[1] * sizeOf(you) + SIGHT[2]
	local upset = herd.angry > world.time and away < 60
	local wild = if beast.calm < STUNG then away < 40 else far < LEASH and (upset or (away < sees and not kind.peace))
	wild = wild and not you.dead and not (world.net and world.net.on)
	if wild and not beast.scared then
		say(world, "scare", { beast = beast })
		herd.angry = math.max(herd.angry, world.time + 2) -- увидел один, зовёт остальных
	end
	beast.scared = wild
	if wild then
		local gap = away - girth(beast) - girth(you)
		if gap < JAB.reach * size * 0.7 then
			if beast.cool <= 0 and busy(world) < JAB.crowd then
				beast.cool = JAB.cool[1] + math.random() * JAB.cool[2]
				beast.act = { name = "jab", time = 0, long = JAB.long, speed = 0 }
				beast.fx, beast.fz = dx, dz
				say(world, "jab", { beast = beast, seconds = JAB.hit, long = JAB.long })
				return 0, 0, 0
			end
			local side = if beast.id % 2 == 0 then 1 else -1 -- ждёт своей очереди и обходит
			return dx * 0.1 - dz * side, dz * 0.1 + dx * side, pace * 0.35
		end
		return dx, dz, pace
	end
	beast.wait -= dt
	if beast.goal then
		local gx, gz, left = flat(beast.goal[1] - beast.x, beast.goal[2] - beast.z)
		if left < 1 or beast.wait < -12 then
			beast.goal, beast.wait = nil, 1.5 + math.random() * 4
			return 0, 0, 0
		end
		return gx, gz, if far > 20 then pace * 0.8 else pace * 0.33
	elseif beast.wait <= 0 or far > 20 then
		beast.goal, beast.wait = { spot(world, herd.camp.x, herd.camp.z, 0, 11) }, 0
	end
	return 0, 0, 0
end

-- Чего хочет дикий питомец: драться, отбежать или бродить.
local function choose(world, beast)
	local you, size = world.you, sizeOf(beast)
	if beast.target and (you.dead or you.safe > 0.5) then
		beast.target = nil
	end
	local away = math.sqrt((you.x - beast.x) ^ 2 + (you.z - beast.z) ^ 2)
	-- ослабленный старается уйти, но скоро выдыхается и снова дерётся
	beast.flee = nil
	if beast.hp < beast.max * NET.weak and away < 34 and world.time > (beast.brave or 0) then
		beast.tired = beast.tired or world.time + 5
		if world.time < beast.tired then
			beast.flee, beast.target = you, nil
			return
		end
		beast.tired, beast.brave = nil, world.time + 7
	end
	if beast.anger and not you.dead and beast.calm < 5 then
		beast.target, beast.chase = you, 0
	end
	if beast.target then
		if away > 75 or (beast.chase or 0) > 14 then
			beast.target, beast.bored = nil, 6
		end
		return
	end
	if not you.dead and world.time > GRACE and away < 22 + 7 * size and beast.level <= you.level + 2 and (beast.bored or 0) <= 0 then
		beast.target, beast.chase = you, 0
	elseif not beast.goal then
		beast.goal = { spot(world, beast.x, beast.z, 30, 90) }
	end
end

-- Замах: запоминает, куда придётся удар. Клиент рисует это на земле.
local function windUp(world, beast, target, name: string, wind: number?)
	local way, size = Hunt.ways[name], sizeOf(beast)
	local dx, dz, away = flat(target.x - beast.x, target.z - beast.z)
	beast.fx, beast.fz = dx, dz
	local quick = if beast.fury then 0.8 else 1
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
	beast.act = { name = "wind", way = way, zone = zone, time = 0, long = (wind or way.wind) * quick, target = target }
	say(world, "wind", { beast = beast, zone = zone, seconds = beast.act.long, target = target, low = way.low })
end

-- Удар пришёлся в это место: задел игрока или тот увернулся.
local AGAIN = 0.35 -- столько секунд после крупного удара другой не ранит: вблизи полосы веера лежат друг на друге
-- volley: общий счёт попаданий у мест одного особого удара. Третье и дальше ранят слабее, иначе град убивал бы здорового.
local WEAKER = 0.35
local function punish(world, beast, zone, way, volley)
	local you = world.you
	local power = Hunt.health(beast.level) * 0.23 * way.power * (if beast.kind == "boss" then 1.15 else Hunt.RARITY[beast.rarity].power)
	if volley and volley.hits >= 2 then
		power *= WEAKER
	end
	if not you.dead and inside(zone, you) then
		if way.low and you.y > Hunt.OVER then -- перепрыгнул: тоже уворот
			zone.slip = true
		else
			local dx, dz = flat(you.x - beast.x, you.z - beast.z)
			if hurt(world, beast, you, power, dx, dz, 22 * way.power, true) then
				zone.slip = false
				you.safe = math.max(you.safe, AGAIN)
				if volley then
					volley.hits += 1
				end
			end
		end
	end
	if zone.slip and not you.dead then
		you.fury, you.cools.dash = DODGE, 0
		say(world, "dodge", { beast = you, by = beast })
	end
end

local function strike(world, beast, act)
	punish(world, beast, act.zone, act.way)
	say(world, "strike", { beast = beast, zone = act.zone })
end

-- Особый удар: зверь замахивается один раз, а на земле вспыхивает сразу много мест.
local function unleash(world, beast, target)
	local name = Hunt.kinds[beast.species].special
	local way, size = Hunt.specials[name], sizeOf(beast)
	local count = way.count + (if beast.kind == "boss" then 2 else Hunt.RARITY[beast.rarity].more)
	local dx, dz, away = flat(target.x - beast.x, target.z - beast.z)
	beast.fx, beast.fz = dx, dz
	if name == "rush" then -- броски один за другим, без передышки
		beast.again = count
		say(world, "special", { beast = beast, name = name, seconds = 0.3 })
		return
	end
	local wind, volley = way.wind * (if beast.fury then 0.85 else 1), { hits = 0 }
	for index = 1, count do
		local zone = { x = beast.x, z = beast.z, dx = dx, dz = dz } :: any
		if name == "fan" then
			local turn = (index - (count + 1) / 2) * way.spread
			local cos, sin = math.cos(turn), math.sin(turn)
			zone.shape, zone.dx, zone.dz = "line", dx * cos - dz * sin, dx * sin + dz * cos
			zone.long, zone.wide = of(way.long, size), of(way.wide, size)
		else
			zone.shape, zone.radius = "circle", of(way.radius, size)
			if name == "rain" then -- первый прямо в цель, остальные рядом: стоять на месте нельзя, бежать куда попало тоже
				local angle, off = math.random() * 2 * math.pi, if index == 1 then 0 else zone.radius * (0.8 + math.random() * 1.4)
				zone.x, zone.z = target.x + math.cos(angle) * off, target.z + math.sin(angle) * off
			else
				local step = zone.radius * 1.5 * index + 1.5 * size
				zone.x, zone.z = beast.x + dx * step, beast.z + dz * step
			end
		end
		local left = wind + way.gap * (index - 1)
		local danger = { by = beast, zone = zone, left = left, way = way, special = name, volley = volley } :: any
		table.insert(world.dangers, danger)
		say(world, "danger", { beast = beast, danger = danger, zone = zone, seconds = left, low = way.low })
	end
	beast.act = { name = "cast", time = 0, long = wind + way.rest + way.gap * (count - 1) * 0.5, speed = 0 }
	say(world, "special", { beast = beast, name = name, seconds = wind })
end

local function stepDangers(world, dt: number)
	for index = #world.dangers, 1, -1 do
		local danger = world.dangers[index]
		if not danger then -- удар сбил зверя, и его места пропали
			continue
		end
		danger.left -= dt
		if danger.left <= 0 then
			table.remove(world.dangers, index)
			punish(world, danger.by, danger.zone, danger.way, danger.volley)
			say(world, "blast", { beast = danger.by, danger = danger, zone = danger.zone, special = danger.special })
		end
	end
end

-- Дикий питомец и вепрь в бою: подходят, замахиваются, бьют, отдыхают.
local function stepFighter(world, beast, dt: number): (number, number, number)
	local hero = Hunt.heroes[beast.species]
	local size, top = sizeOf(beast), Hunt.speed(beast.level) * (if hero then hero.speed * 0.9 else 0.93)
	beast.cool = math.max(0, beast.cool - dt)
	beast.bored = math.max(0, (beast.bored or 0) - dt)
	if beast.down and not beast.net then
		beast.down -= dt
		if beast.down <= 0 then -- сетки не дождался
			beast.down = nil
			die(world, beast, world.you)
		end
		return 0, 0, 0
	end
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
				beast.act = { name = "rest", time = 0, long = act.way.rest * (if beast.fury then 0.75 else 1) }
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
		return dx, dz, top * 0.8 -- раненого игрок догоняет
	end
	local target = beast.target
	if target and not target.dead then
		beast.goal = nil
		beast.chase = (beast.chase or 0) + dt
		local dx, dz, away = flat(target.x - beast.x, target.z - beast.z)
		local gap = away - girth(target) - 2.4 * size
		if (beast.again or 0) > 0 then -- следующий бросок
			beast.again -= 1
			beast.chase = 0
			windUp(world, beast, target, "charge", Hunt.specials.rush.wind)
			return 0, 0, 0
		end
		local kind = Hunt.kinds[beast.species]
		local ways = kind.ways
		local every = if beast.kind == "rival" and beast.rarity == 1 and not beast.fury then 4 else 3
		local special = beast.turn % every == 0
		local name = ways[(beast.turn - 1) % #ways + 1]
		local way = if special then Hunt.specials[kind.special] else Hunt.ways[name]
		local reach = if way.far then of(way.far, size) elseif way.shape == "line" then of(way.long, size) * 0.75 else of(way.radius, size) * 0.7
		if beast.cool <= 0 and gap < reach then
			beast.turn += 1
			beast.cool = (if beast.kind == "boss" then 1.2 else 1.3 + math.random() * 0.7) * (if beast.fury then 0.65 else 1)
			beast.chase = 0
			if special then
				unleash(world, beast, target)
			else
				windUp(world, beast, target, name)
			end
			return 0, 0, 0
		end
		local side = if beast.id % 2 == 0 then 1 else -1
		if beast.cool > 0 and gap < 6 + 4 * size then -- кружит, пока копит силы
			local back = if gap < 2 + 2 * size then -0.6 else 0.15
			dx, dz = flat(dx * back - dz * side, dz * back + dx * side)
			return dx, dz, top * 0.55
		end
		return dx, dz, top
	end
	if beast.kind == "boss" then
		beast.hp = math.min(beast.max, beast.hp + beast.max * 0.002 * dt) -- медленно: за отдых упавшего питомца вернёт лишь четверть, неудачная попытка тоже приближает победу
		local dx, dz, away = flat(world.lair[1] - beast.x, world.lair[2] - beast.z)
		return dx, dz, if away > 3 then 14 else 0
	end
	if beast.goal then
		local dx, dz, away = flat(beast.goal[1] - beast.x, beast.goal[2] - beast.z)
		beast.lost = (beast.lost or 0) + dt
		if away < 3 or beast.lost > 12 then
			beast.goal, beast.lost = nil, 0
		end
		return dx, dz, top * 0.6
	end
	return 0, 0, 0
end

-- Сдвигает зверя: преграды обтекает, в воду не идёт, крупный ломает то, что ему по силам.
local function move(world, beast, dx: number, dz: number, speed: number, dt: number)
	local snap = if beast.act and beast.act.speed ~= 0 and beast.act.name ~= "breath" then 1 else math.min(1, dt * (if beast.kind == "you" then 9 else 6))
	beast.vx += (dx * speed - beast.vx) * snap
	beast.vz += (dz * speed - beast.vz) * snap
	local fade = math.exp(-dt * 7)
	beast.kx *= fade
	beast.kz *= fade
	if not beast.act and speed > 0 and dx * dx + dz * dz > 0.01 then
		local turn = math.min(1, dt * (if beast.kind == "you" then 10 else 7))
		local fx, fz, long = flat(beast.fx + (dx - beast.fx) * turn, beast.fz + (dz - beast.fz) * turn)
		if long > 0 then
			beast.fx, beast.fz = fx, fz
		end
	end
	local x, z = beast.x + (beast.vx + beast.kx) * dt, beast.z + (beast.vz + beast.kz) * dt
	local own, level = girth(beast) * 0.7, beast.level
	local over = beast.kind == "you" and beast.y > Hunt.OVER
	for _, rock in if over then {} else world.blocks[blockOf(x, z)] or {} do
		if rock.gone then
			continue
		end
		local gx, gz = x - rock.x, z - rock.z
		local reach = rock.r + own
		if gx * gx + gz * gz < reach * reach then
			if level >= rock.soft and (beast.kind == "you" or beast.kind == "boss") then
				for other = #world.rocks, 1, -1 do -- у предмета бывает несколько кругов
					if world.rocks[other].prop == rock.prop then
						world.rocks[other].gone = true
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

-- Звери не стоят друг в друге. Игрок проходит сквозь всех и никого не толкает: иначе толпа зажала бы его.
-- Но когда он сам стоит, они отступают, чтобы не торчать у него внутри.
local function part(world, dt: number)
	local beasts, you = {}, world.you
	if not you.dead and you.y == 0 and you.vx ^ 2 + you.vz ^ 2 < 5 ^ 2 then
		for _, beast in world.beasts do
			if beast ~= you and beast.y == 0 and not beast.net and not beast.down and not (beast.act and beast.act.name == "strike") then
				local dx, dz, away = flat(beast.x - you.x, beast.z - you.z)
				local gap = (girth(beast) + girth(you)) * 0.85
				if away < gap then
					if away == 0 then
						dx, dz = you.fx, you.fz
					end
					local go = math.min(gap - away, 9 * dt)
					if world.dry(beast.x + dx * go, beast.z + dz * go) then
						beast.x += dx * go
						beast.z += dz * go
					end
				end
			end
		end
	end
	for _, beast in world.beasts do
		if beast ~= you and (beast.x - you.x) ^ 2 + (beast.z - you.z) ^ 2 < ASLEEP ^ 2 then
			table.insert(beasts, beast)
		end
	end
	for index = 1, #beasts do
		local a = beasts[index]
		for other = index + 1, #beasts do
			local b = beasts[other]
			local gap = (girth(a) + girth(b)) * 0.75
			local dx, dz = b.x - a.x, b.z - a.z
			if dx * dx + dz * dz < gap * gap and a.y == 0 and b.y == 0 then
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
				you.hp = math.min(you.max, you.hp + you.max * 0.012)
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

-- Все часы зверя: горит, оглушён, вязнет. Возвращает false, если он сгорел.
local function wear(world, beast, dt: number): boolean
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
				return false
			end
		end
		if burn.left <= 0 then
			beast.burn = nil
		end
	end
	return true
end

-- Бой двух питомцев, см. Bout.luau. Земля без лагерей и зверей: бойцов ставит Hunt.enlist.
function Hunt.ring(place)
	return {
		ring = true,
		mute = false, -- true: раны не считаем, только движение и картинка
		quiet = false, -- true: шаг повторяется, снаряды и бури от него уже есть
		time = 0,
		count = 0,
		beasts = {},
		shots = {},
		pools = {},
		dangers = {},
		embers = {},
		events = {},
		dry = place.dry,
		rocks = place.rocks,
		blocks = sort(place.rocks),
	} :: any
end
-- more: во сколько раз питомец сильнее (gift) и крепче (tough), чем на охоте.
function Hunt.enlist(world, species: string, level: number, rank: number, more: { gift: number, tough: number })
	local gift = Hunt.RARITY[rank].gift * more.gift
	local beast = spawn(world, "you", species, level, 0, 0, { rarity = rank, gift = gift, tough = Hunt.heroes[species].health * gift * more.tough })
	arm(beast)
	return beast
end
Hunt.arm = arm
-- Один шаг одного бойца: часы, приёмы, движение.
function Hunt.fighter(world, beast, input, dt: number)
	if beast.dead or not wear(world, beast, dt) then
		return
	end
	local fx, fz = beast.fx, beast.fz
	local dx, dz, speed = stepYou(world, beast, input, dt)
	if beast.fx == 0 and beast.fz == 0 then
		beast.fx, beast.fz = fx, fz
	end
	move(world, beast, dx, dz, if beast.slow > 0 and not beast.act then speed * 0.65 else speed, dt)
end
Hunt.shots, Hunt.pools = stepShots, stepPools

-- Опыт за занятие не на охоте. share: доля того, что нужно до следующего уровня.
function Hunt.gain(world, share: number)
	feed(world, world.you, Hunt.need(world.you.level) * share)
	Hunt.keep(world)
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
	for species, at in world.tired do
		if world.time >= at then
			world.tired[species] = nil
			say(world, "rested", { species = species })
		end
	end
	if you.level >= Hunt.BOSS_AT and not world.boss and world.time > EARLY then
		world.boss = spawn(world, "boss", "MossBoar", you.level, world.lair[1], world.lair[2], { name = "Древний вепрь", turn = 1, cool = 2, think = 0 })
		say(world, "boss", { beast = world.boss })
	end

	world.wait -= dt
	if world.wait <= 0 then
		local count = 0
		for _, beast in world.beasts do
			count += if beast.kind == "rival" then 1 else 0
		end
		if count < WILDS then
			visit(world)
		end
		world.wait = EVERY[1] + math.random() * (EVERY[2] - EVERY[1])
	end

	for _, beast in table.clone(world.beasts) do
		if beast.dead or (beast.kind == "prey" and not beast.burn and (beast.x - you.x) ^ 2 + (beast.z - you.z) ^ 2 > ASLEEP ^ 2) then
			continue
		end
		if not wear(world, beast, dt) then
			continue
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
				if beast.calm > 6 and not beast.down then
					beast.hp = math.min(beast.max, beast.hp + beast.max * 0.04 * dt)
				end
				beast.stay -= dt
				if beast.stay <= 0 and beast.calm > 12 and not beast.net and not beast.down and not beast.target then -- погостил и ушёл
					leave(world, beast)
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
	stepDangers(world, dt)
	stepShots(world, dt)
	stepPools(world, dt)
	stepNet(world, dt, input)
	part(world, dt)
	stepEmbers(world, dt)
	world.best = math.max(world.best, you.level)
	return world.events
end

return Hunt
