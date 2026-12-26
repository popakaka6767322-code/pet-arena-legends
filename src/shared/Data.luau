-- Все числа баланса лежат здесь. Файл не использует Roblox API, чтобы тесты шли в обычном Luau.
local Data = {}

Data.maxLevel = 100
Data.teamSize = 3
Data.loadoutSize = 3
Data.maxPets = 200
Data.trapMaxChance = 0.8
-- дикие бьют слабее: иначе новичок с одним питомцем проигрывает половину боёв на равных
Data.wildPower = 0.8
-- в обучении соперник слабый и нейтральный ко всем стартовым, а ловушка срабатывает всегда, когда он ранен
Data.tutorial = { species = "ShadowPanther", level = 1, health = 0.7 }

-- Товары магазина. Хорошая ловушка умножает шанс, но на эпических и легендарных действует как обычная.
Data.maxTraps = 99
Data.trapBestChance = 0.95
Data.traps = {
	{ id = "Silver", name = "Серебряная ловушка", price = 40, mul = 1.5, color = "C9D6E6" },
	{ id = "Gold", name = "Золотая ловушка", price = 120, mul = 2.2, color = "FFC94A" },
}
-- Свечение вокруг бойцов и спутника. look: вид частиц, rise: как быстро поднимаются.
Data.auras = {
	{ id = "Embers", name = "Искры костра", price = 500, look = "fire", from = "FFE08A", to = "FF5A1E", rate = 14, rise = 5, size = 0.7 },
	{ id = "Fireflies", name = "Светлячки", price = 900, look = "spark", from = "F4FF9A", to = "6CFF7A", rate = 9, rise = 0.6, size = 0.45 },
	{ id = "Snow", name = "Снежная пыль", price = 1500, look = "spark", from = "FFFFFF", to = "8FD8FF", rate = 22, rise = -2.5, size = 0.4 },
	{ id = "Mist", name = "Туман теней", price = 2500, look = "smoke", from = "B98CFF", to = "3A1F66", rate = 12, rise = 1, size = 2.4 },
	{ id = "Stardust", name = "Звёздная пыль", price = 4000, look = "spark", from = "FFF6C0", to = "B66CFF", rate = 26, rise = 2, size = 0.6 },
	{ id = "Crown", name = "Золотое сияние", price = 7000, look = "spark", from = "FFFFFF", to = "FFC02E", rate = 40, rise = 4, size = 0.8 },
	-- эти три даёт пропуск за Robux
	{ id = "DragonFire", name = "Драконий огонь", pass = "Court", look = "fire", from = "B6FFF2", to = "2A6BFF", rate = 22, rise = 6, size = 0.9 },
	{ id = "Royal", name = "Тёмный пурпур", pass = "Court", look = "smoke", from = "FFD86B", to = "7A1FC9", rate = 14, rise = 1.4, size = 2.2 },
	{ id = "Starfall", name = "Звездопад", pass = "Court", look = "spark", from = "FFFFFF", to = "FF7AD9", rate = 36, rise = -4, size = 0.7 },
}
-- Сияющие существа: другой цвет и звёздная пыль вокруг, сила обычная. away и stay: сколько секунд в локации никто
-- не сияет и сколько сияет одно случайное существо.
Data.shine = { away = { 420, 900 }, stay = 300, look = "spark", from = "FFFFFF", to = "FFE27A", rate = 16, rise = 0.8, size = 0.55 }
-- Окрас: тёмные, средние и светлые места существа, свечение глаз и узоров. keep: доля родного цвета.
Data.paints = {
	{ id = "Emerald", name = "Изумрудный", price = 600, dark = "06302A", mid = "1F9A62", light = "C8FFD0", glow = "FFE36A", keep = 0.12 },
	{ id = "Frost", name = "Морозный", price = 900, dark = "173A6B", mid = "6FB4E8", light = "FFFFFF", glow = "7CF0FF", keep = 0.12 },
	{ id = "Crimson", name = "Багровый", price = 1300, dark = "2A0410", mid = "B5182E", light = "FFC3A0", glow = "FFD23C", keep = 0.12 },
	{ id = "Shadow", name = "Теневой", price = 1900, dark = "08060F", mid = "3B2B63", light = "A99BD8", glow = "FF3C6E", keep = 0.08 },
	{ id = "Gold", name = "Золотой", price = 3000, dark = "5C2E08", mid = "E0A02A", light = "FFF7C4", glow = "FFFFFF", keep = 0.05 },
	{ id = "Astral", name = "Звёздный", price = 5000, dark = "140A4A", mid = "8A3FD6", light = "8FF6FF", glow = "FF9CF2", keep = 0.05 },
}

-- Товары за Robux. product: номер из Creator Dashboard, 0 значит «ещё не создан», такой товар показан, но не продаётся.
-- pass: пропуск, покупается один раз. Цену задаёт Roblox. Монеты, силу и ловушки за Robux не продаём:
-- покупной шанс поимки по правилам Roblox считается платной случайностью.
Data.storageBonus = 200
Data.robux = {
	{ id = "Storage", product = 0, pass = true, name = "Большая коллекция", about = "Место ещё для 200 существ. Навсегда" },
	{ id = "Court", product = 0, pass = true, name = "Королевская свита", about = "Три особые ауры для спутника и бойцов. Навсегда" },
	{ id = "Flask", product = 0, name = "Флакон краски", about = "Любой окрас для любого существа. Смоете краску, и флакон вернётся" },
}

-- shine: на сколько градусов у сияющих повёрнут цвет
Data.families = {
	Fire = { name = "Огонь", beats = "Air", color = "E8603C", shine = 185 },
	Water = { name = "Вода", beats = "Fire", color = "3A8DDE", shine = 125 },
	Air = { name = "Воздух", beats = "Earth", color = "7CC7C9", shine = 180 },
	Earth = { name = "Земля", beats = "Water", color = "9A7446", shine = 150 },
	Light = { name = "Свет", beats = "Shadow", color = "E2B93B", shine = 130 },
	Shadow = { name = "Тень", beats = "Light", color = "7A56B3", shine = -150 },
}

-- weight: относительный шанс встретить, mul: множитель характеристик
Data.rarities = {
	{ name = "обычная", weight = 60, mul = 0.95, color = "C9D1DC" },
	{ name = "редкая", weight = 26, mul = 1, color = "5AA9FF" },
	{ name = "эпическая", weight = 11, mul = 1.05, color = "C07BFF" },
	{ name = "легендарная", weight = 3, mul = 1.1, color = "FFB02E" },
}

-- power: коэффициент урона, heal: лечение в долях Силы, drain: доля урона, которая лечит.
-- fx: как способность выглядит. slash: удар вблизи, slam: прыжок с ударом, bolt: снаряд, beam: луч, burst: взрыв,
-- rain: падает сверху, thunder: молнии сверху, storm: вихрь, aura, heal и shield: на себя.
local function kit(first, second, third, fourth, fifth, sixth)
	local levels = { 1, 1, 10, 25, 50, 75 }
	local list = { first, second, third, fourth, fifth, sixth }
	for slot, ability in list do
		ability.level = levels[slot]
	end
	return list
end

-- Здоровье подобрано расчётом: при равном уровне каждое существо побеждает случайного соперника примерно в половине боёв.
-- Меняя числа, держите сумму health/60 + power/12 + speed/22 у границ, которые проверяет тест.
Data.species = {
	AshWolf = {
		name = "Пепельный волк",
		family = "Fire",
		health = 59,
		power = 13.2,
		speed = 10,
		starter = true,
		about = "Быстрый и злой. Поджигает врагов и усиливает себя воем.",
		abilities = kit(
			{ name = "Огненный укус", power = 1, fx = "slash" },
			{ name = "Дыхание углей", power = 0.7, effect = "burn", fx = "bolt" },
			{ name = "Раскалённые когти", power = 1.2, fx = "slash" },
			{ name = "Вой вожака", effect = "empower", fx = "aura" },
			{ name = "Прыжок вулкана", power = 1.6, cooldown = 2, fx = "slam" },
			-- seconds: столько идёт сцена из Scenes.luau вместе с возвратом к бою
			{ name = "Пепельная буря", power = 2, accuracy = 0.9, effect = "burn", cooldown = 3, fx = "storm", seconds = 5 }
		),
	},
	SeaSerpent = {
		name = "Морской змей",
		family = "Water",
		health = 72,
		power = 12,
		speed = 9,
		starter = true,
		about = "Живучий. Замедляет врагов и лечит себя.",
		abilities = kit(
			{ name = "Укус глубин", power = 1, fx = "slash" },
			{ name = "Холодное течение", power = 0.7, effect = "slow", fx = "bolt" },
			{ name = "Удар хвостом", power = 1.2, fx = "slam" },
			{ name = "Живая вода", heal = 1.5, cooldown = 2, fx = "heal" },
			{ name = "Водяной столб", power = 1.6, cooldown = 2, fx = "rain" },
			{ name = "Цунами", power = 2, accuracy = 0.9, effect = "slow", cooldown = 3, fx = "storm" }
		),
	},
	StormGriffin = {
		name = "Грозовой грифон",
		family = "Air",
		health = 63,
		power = 12,
		speed = 11,
		starter = true,
		about = "Самый быстрый. Уклоняется и бьёт первым.",
		abilities = kit(
			{ name = "Удар клювом", power = 1, fx = "slash" },
			{ name = "Попутный ветер", effect = "haste", fx = "aura" },
			{ name = "Пикирование", power = 1.2, fx = "slam" },
			{ name = "Лёгкость пера", effect = "dodge", cooldown = 3, fx = "aura" },
			{ name = "Вихрь крыльев", power = 1.6, cooldown = 2, fx = "storm" },
			{ name = "Гроза", power = 2, accuracy = 0.9, effect = "stun", cooldown = 3, fx = "thunder" }
		),
	},
	StoneGolem = {
		name = "Каменный голем",
		family = "Earth",
		health = 73,
		power = 12,
		speed = 8,
		starter = true,
		about = "Медленный, но очень крепкий. Закрывается каменным щитом.",
		abilities = kit(
			{ name = "Каменный кулак", power = 1, fx = "slash" },
			{ name = "Каменная кожа", effect = "shield", cooldown = 2, fx = "shield" },
			{ name = "Бросок валуна", power = 1.2, fx = "bolt" },
			{ name = "Дрожь земли", power = 0.7, effect = "weaken", fx = "burst" },
			{ name = "Обвал", power = 1.6, cooldown = 2, fx = "rain" },
			{ name = "Землетрясение", power = 2, accuracy = 0.9, effect = "shield", cooldown = 3, fx = "slam" }
		),
	},
	CelestialStag = {
		name = "Небесный олень",
		family = "Light",
		health = 67,
		power = 12,
		speed = 10,
		about = "Редкий гость холмов. Лечит себя светом звёзд.",
		abilities = kit(
			{ name = "Луч", power = 1, fx = "beam" },
			-- без перезарядки лечение гасило бы обычную атаку каждый ход и бой не кончался бы
			{ name = "Тёплый свет", heal = 1.5, cooldown = 2, fx = "heal" },
			{ name = "Звёздные рога", power = 1.2, fx = "slash" },
			{ name = "Благословение", effect = "empower", fx = "aura" },
			{ name = "Падающая звезда", power = 1.6, cooldown = 2, fx = "rain" },
			{ name = "Рассвет", power = 2, accuracy = 0.9, heal = 1.5, cooldown = 3, fx = "burst" }
		),
	},
	ShadowPanther = {
		name = "Теневая пантера",
		family = "Shadow",
		health = 49,
		power = 13.2,
		speed = 11,
		about = "Бьёт больно и крадёт здоровье, но сама хрупкая.",
		abilities = kit(
			{ name = "Укус тени", power = 1, fx = "slash" },
			{ name = "Дымная завеса", power = 0.7, effect = "weaken", fx = "storm" },
			{ name = "Теневой коготь", power = 1, drain = 0.3, fx = "slash" },
			{ name = "Ядовитый дым", power = 0.6, effect = "poison", fx = "bolt" },
			{ name = "Прыжок из мрака", power = 1.6, cooldown = 2, fx = "slam" },
			{ name = "Затмение", power = 2, accuracy = 0.9, effect = "weaken", drain = 0.5, cooldown = 3, fx = "burst" }
		),
	},
	GoblinRaider = {
		name = "Гоблин-налётчик",
		family = "Fire",
		health = 64,
		power = 12,
		speed = 11,
		about = "Хитрый и ловкий. Кидается фонарём с углями.",
		abilities = kit(
			{ name = "Рубящий удар", power = 1, fx = "slash" },
			{ name = "Фонарь с углями", power = 0.7, effect = "burn", fx = "bolt" },
			{ name = "Подлый удар", power = 1.2, fx = "slash" },
			{ name = "Боевой клич", effect = "empower", fx = "aura" },
			{ name = "Прыжок с тесаком", power = 1.6, cooldown = 2, fx = "slam" },
			{ name = "Огненный налёт", power = 2, accuracy = 0.9, effect = "burn", cooldown = 3, fx = "rain" }
		),
	},
	ForestSpirit = {
		name = "Лесной дух",
		family = "Air",
		health = 70,
		power = 10.8,
		speed = 11,
		about = "Управляет ветром и листьями, лечит себя сердцем леса.",
		abilities = kit(
			{ name = "Порыв ветра", power = 1, fx = "bolt" },
			{ name = "Сердце леса", heal = 1.5, cooldown = 2, fx = "heal" },
			{ name = "Вихрь листьев", power = 1.2, fx = "storm" },
			{ name = "Цепкие корни", power = 0.7, effect = "slow", fx = "burst" },
			{ name = "Дыхание бури", power = 1.6, cooldown = 2, fx = "beam" },
			{ name = "Гнев чащи", power = 2, accuracy = 0.9, effect = "stun", cooldown = 3, fx = "storm" }
		),
	},
	MossBoar = {
		name = "Древний вепрь",
		family = "Earth",
		health = 70,
		power = 13.2,
		speed = 6,
		about = "Хранитель Зелёных холмов. Старше самих холмов.",
		abilities = kit(
			{ name = "Удар клыками", power = 1, fx = "slash" },
			{ name = "Моховая броня", effect = "shield", cooldown = 2, fx = "shield" },
			{ name = "Таран", power = 1.2, fx = "slam" },
			{ name = "Рёв холмов", power = 0.7, effect = "weaken", fx = "burst" },
			{ name = "Каменный град", power = 1.6, cooldown = 2, fx = "rain" },
			{ name = "Гнев холмов", power = 2, accuracy = 0.9, effect = "stun", cooldown = 3, fx = "slam" }
		),
	},
	SwampShaman = {
		name = "Болотный шаман",
		family = "Water",
		health = 66,
		power = 12.6,
		speed = 9,
		about = "Старая жаба с посохом-фонарём. Травит врагов и лечится болотной водой.",
		abilities = kit(
			{ name = "Удар посохом", power = 1, fx = "slash" },
			{ name = "Болотный яд", power = 0.6, effect = "poison", fx = "bolt" },
			{ name = "Прыжок жабы", power = 1.2, fx = "slam" },
			{ name = "Отвар из кувшинок", heal = 1.5, cooldown = 2, fx = "heal" },
			{ name = "Трясина", power = 1.6, cooldown = 2, fx = "burst" },
			{ name = "Зов болот", power = 2, accuracy = 0.9, effect = "poison", cooldown = 3, fx = "rain" }
		),
	},
	ElfRanger = {
		name = "Эльфийка-следопыт",
		family = "Air",
		health = 56,
		power = 12.6,
		speed = 11,
		about = "Стреляет без промаха и уходит от ударов.",
		abilities = kit(
			{ name = "Меткий выстрел", power = 1, fx = "bolt" },
			{ name = "Стрела-лоза", power = 0.7, effect = "slow", fx = "bolt" },
			{ name = "Пронзающая стрела", power = 1.2, fx = "beam" },
			{ name = "Плащ листвы", effect = "dodge", cooldown = 3, fx = "aura" },
			{ name = "Град стрел", power = 1.6, cooldown = 2, fx = "rain" },
			{ name = "Стрела бури", power = 2, accuracy = 0.9, effect = "stun", cooldown = 3, fx = "beam" }
		),
	},
	Treant = {
		name = "Древень",
		family = "Earth",
		health = 79,
		power = 12,
		speed = 7,
		about = "Ходячий дуб. Медленный, но его почти не свалить.",
		abilities = kit(
			{ name = "Удар ветвью", power = 1, fx = "slash" },
			{ name = "Дубовая кора", effect = "shield", cooldown = 2, fx = "shield" },
			{ name = "Корни из-под земли", power = 1.2, fx = "burst" },
			{ name = "Сок жизни", heal = 1.5, cooldown = 2, fx = "heal" },
			{ name = "Падение дуба", power = 1.6, cooldown = 2, fx = "slam" },
			{ name = "Гнев старого леса", power = 2, accuracy = 0.9, effect = "slow", cooldown = 3, fx = "slam" }
		),
	},
	FairyGuard = {
		name = "Фея-стражница",
		family = "Light",
		health = 61,
		power = 12,
		speed = 11,
		about = "Редкая гостья грибного круга. Копьё света и быстрые крылья.",
		abilities = kit(
			{ name = "Укол копьём", power = 1, fx = "slash" },
			{ name = "Пыльца", power = 0.7, effect = "weaken", fx = "storm" },
			{ name = "Луч рассвета", power = 1.2, fx = "beam" },
			{ name = "Взмах крыльев", effect = "haste", fx = "aura" },
			{ name = "Дождь искр", power = 1.6, cooldown = 2, fx = "rain" },
			{ name = "Копьё солнца", power = 2, accuracy = 0.9, heal = 1.5, cooldown = 3, fx = "burst" }
		),
	},
	Leshy = {
		name = "Леший",
		family = "Shadow",
		health = 64,
		power = 13.2,
		speed = 7,
		about = "Хранитель Старого леса. В его груди бьётся сердце чащи.",
		abilities = kit(
			{ name = "Когти чащи", power = 1, fx = "slash" },
			{ name = "Дурман", power = 0.7, effect = "weaken", fx = "storm" },
			{ name = "Голодные корни", power = 1, drain = 0.3, fx = "burst" },
			{ name = "Моховой покров", effect = "shield", cooldown = 2, fx = "shield" },
			{ name = "Тень старого леса", power = 1.6, cooldown = 2, fx = "beam" },
			{ name = "Сердце чащи", power = 2, accuracy = 0.9, effect = "poison", drain = 0.5, cooldown = 3, fx = "slam" }
		),
	},
	SkeletonGuard = {
		name = "Скелет-страж",
		family = "Fire",
		health = 62,
		power = 13.2,
		speed = 9,
		about = "Давно забыл, что именно охраняет, но с поста не уходит.",
		abilities = kit(
			{ name = "Ржавый клинок", power = 1, fx = "slash" },
			{ name = "Удар щитом", power = 0.7, effect = "weaken", fx = "slam" },
			{ name = "Горящий клинок", power = 1.2, fx = "slash" },
			{ name = "Последний рубеж", effect = "shield", cooldown = 2, fx = "shield" },
			{ name = "Огонь гробниц", power = 1.6, cooldown = 2, fx = "burst" },
			{ name = "Клятва стража", power = 2, accuracy = 0.9, effect = "burn", cooldown = 3, fx = "slam" }
		),
	},
	Gargoyle = {
		name = "Горгулья",
		family = "Earth",
		health = 75,
		power = 10.8,
		speed = 9,
		about = "Днём это просто статуя. Так думают те, кто прошёл мимо.",
		abilities = kit(
			{ name = "Каменные когти", power = 1, fx = "slash" },
			{ name = "Окаменение", effect = "shield", cooldown = 2, fx = "shield" },
			{ name = "Падение с крыши", power = 1.2, fx = "slam" },
			{ name = "Хриплый вой", power = 0.7, effect = "weaken", fx = "storm" },
			{ name = "Руна тяжести", power = 1.6, cooldown = 2, fx = "burst" },
			{ name = "Взгляд камня", power = 2, accuracy = 0.9, effect = "stun", cooldown = 3, fx = "beam" }
		),
	},
	Djinn = {
		name = "Джинн руин",
		family = "Air",
		health = 59,
		power = 13.2,
		speed = 10,
		about = "Три желания уже потратил на себя. Бьёт песком и ветром.",
		abilities = kit(
			{ name = "Песчаный хлыст", power = 1, fx = "slash" },
			{ name = "Мираж", effect = "dodge", cooldown = 3, fx = "aura" },
			{ name = "Шар ветров", power = 1.2, fx = "bolt" },
			{ name = "Пыль в глаза", power = 0.7, effect = "slow", fx = "storm" },
			{ name = "Самум", power = 1.6, cooldown = 2, fx = "storm" },
			{ name = "Последнее желание", power = 2, accuracy = 0.9, effect = "empower", cooldown = 3, fx = "rain" }
		),
	},
	Sphinx = {
		name = "Сфинкс",
		family = "Light",
		health = 58,
		power = 12,
		speed = 9.5,
		about = "Редкий мудрец пустыни. Загадку загадает, а ответа ждать не станет.",
		abilities = kit(
			{ name = "Удар лапой", power = 1, fx = "slash" },
			{ name = "Загадка", power = 0.6, effect = "stun", cooldown = 3, fx = "beam" },
			{ name = "Солнечный диск", power = 1.2, fx = "bolt" },
			{ name = "Мудрость веков", heal = 1.5, cooldown = 2, fx = "heal" },
			{ name = "Полдень", power = 1.6, cooldown = 2, fx = "rain" },
			{ name = "Суд солнца", power = 2, accuracy = 0.9, effect = "burn", cooldown = 3, fx = "beam" }
		),
	},
	BoneDragon = {
		name = "Костяной дракон",
		family = "Shadow",
		health = 62,
		power = 13.2,
		speed = 7,
		about = "Хранитель Забытых руин. Умер тысячу лет назад и до сих пор сердится.",
		abilities = kit(
			{ name = "Укус", power = 1, fx = "slash" },
			{ name = "Страх", power = 0.7, effect = "weaken", fx = "storm" },
			{ name = "Призрачное пламя", power = 1, drain = 0.3, fx = "beam" },
			{ name = "Костяной панцирь", effect = "shield", cooldown = 2, fx = "shield" },
			{ name = "Дождь костей", power = 1.6, cooldown = 2, fx = "rain" },
			{ name = "Пробуждение", power = 2, accuracy = 0.9, effect = "poison", drain = 0.5, cooldown = 3, fx = "storm" }
		),
	},
	Minotaur = {
		name = "Минотавр",
		family = "Earth",
		health = 64,
		power = 13.2,
		speed = 8,
		about = "Знает свой лабиринт наизусть. Гостей не ждёт, но встретит.",
		abilities = kit(
			{ name = "Взмах секиры", power = 1, fx = "slash" },
			{ name = "Рёв быка", effect = "empower", cooldown = 2, fx = "aura" },
			{ name = "На рога", power = 1.2, fx = "slam" },
			{ name = "Топот", power = 0.7, effect = "slow", fx = "burst" },
			{ name = "Раскол скалы", power = 1.6, cooldown = 2, fx = "slam" },
			{ name = "Гнев лабиринта", power = 2, accuracy = 0.9, effect = "stun", cooldown = 3, fx = "burst" }
		),
	},
	Salamander = {
		name = "Саламандра",
		family = "Fire",
		health = 70,
		power = 12,
		speed = 10,
		about = "Спит прямо в лаве и просыпается, только если та остынет.",
		abilities = kit(
			{ name = "Огненный укус", power = 1, fx = "slash" },
			{ name = "Пылающий след", power = 0.6, effect = "burn", fx = "burst" },
			{ name = "Плевок лавой", power = 1.2, fx = "bolt" },
			{ name = "Лавовая ванна", heal = 1.5, cooldown = 2, fx = "heal" },
			{ name = "Хвост-факел", power = 1.6, cooldown = 2, fx = "slash" },
			{ name = "Извержение", power = 2, accuracy = 0.9, effect = "burn", cooldown = 3, fx = "rain" }
		),
	},
	Cerberus = {
		name = "Цербер",
		family = "Shadow",
		health = 57,
		power = 13.2,
		speed = 9.5,
		about = "Три головы, и все три голодные. Договориться можно только с хвостом.",
		abilities = kit(
			{ name = "Тройной укус", power = 1, fx = "slash" },
			{ name = "Вой трёх глоток", power = 0.7, effect = "weaken", fx = "storm" },
			{ name = "Змеиный хвост", power = 0.8, effect = "poison", fx = "bolt" },
			{ name = "Кровавый пир", power = 1, drain = 0.3, fx = "slash" },
			{ name = "Тёмное пламя", power = 1.6, cooldown = 2, fx = "beam" },
			{ name = "Врата подземья", power = 2, accuracy = 0.9, effect = "stun", cooldown = 3, fx = "burst" }
		),
	},
	Phoenix = {
		name = "Феникс",
		family = "Light",
		health = 62,
		power = 12,
		speed = 11,
		about = "Редкая птица. Сгорает каждую ночь, а утром летит как ни в чём не бывало.",
		abilities = kit(
			{ name = "Удар с пике", power = 1, fx = "slash" },
			{ name = "Перо солнца", power = 1.2, fx = "bolt" },
			{ name = "Возрождение", heal = 1.5, cooldown = 2, fx = "heal" },
			{ name = "Попутный ветер", effect = "haste", fx = "aura" },
			{ name = "Огненный дождь", power = 1.6, cooldown = 2, fx = "rain" },
			{ name = "Рассвет", power = 2, accuracy = 0.9, effect = "burn", heal = 1.5, cooldown = 3, fx = "storm" }
		),
	},
	FlameLord = {
		name = "Владыка пламени",
		family = "Fire",
		health = 62,
		power = 13.2,
		speed = 7,
		about = "Хранитель Огненных гор. Меч он выковал сам, из последнего извержения.",
		abilities = kit(
			{ name = "Пламенный меч", power = 1, fx = "slash" },
			{ name = "Взгляд бездны", power = 0.7, effect = "weaken", fx = "beam" },
			{ name = "Клеймо огня", power = 0.8, effect = "burn", fx = "bolt" },
			{ name = "Крылья-щит", effect = "shield", cooldown = 2, fx = "shield" },
			{ name = "Стена огня", power = 1.6, cooldown = 2, fx = "burst" },
			{ name = "Конец времён", power = 2, accuracy = 0.9, effect = "burn", drain = 0.5, cooldown = 3, fx = "slam" }
		),
	},
	Harpy = {
		name = "Гарпия",
		family = "Air",
		health = 60,
		power = 12,
		speed = 11,
		about = "Кричит так, что облака сворачиваются. Блестящее лучше не показывать.",
		abilities = kit(
			{ name = "Когти с налёта", power = 1, fx = "slash" },
			{ name = "Пронзительный крик", power = 0.7, effect = "weaken", fx = "storm" },
			{ name = "Перья-лезвия", power = 1.2, fx = "bolt" },
			{ name = "Воздушный кувырок", effect = "dodge", cooldown = 2, fx = "aura" },
			{ name = "Вихрь перьев", power = 1.6, cooldown = 2, fx = "rain" },
			{ name = "Глаз урагана", power = 2, accuracy = 0.9, effect = "slow", cooldown = 3, fx = "storm" }
		),
	},
	FrostGiant = {
		name = "Ледяной великан",
		family = "Water",
		health = 71,
		power = 13.2,
		speed = 7,
		about = "Дубину отколол от ледника. Ледник до сих пор обижается.",
		abilities = kit(
			{ name = "Удар глыбой", power = 1, fx = "slam" },
			{ name = "Ледяное дыхание", power = 0.7, effect = "slow", fx = "beam" },
			{ name = "Снежный панцирь", effect = "shield", cooldown = 2, fx = "shield" },
			{ name = "Осколки", power = 1.2, fx = "bolt" },
			{ name = "Лавина", power = 1.6, cooldown = 2, fx = "rain" },
			{ name = "Вечная зима", power = 2, accuracy = 0.9, effect = "stun", cooldown = 3, fx = "burst" }
		),
	},
	WingedGuard = {
		name = "Крылатый страж",
		family = "Light",
		health = 67,
		power = 12.6,
		speed = 9,
		about = "Стоит на посту триста лет и ни разу не присел.",
		abilities = kit(
			{ name = "Меч света", power = 1, fx = "slash" },
			{ name = "Клятва", effect = "empower", cooldown = 2, fx = "aura" },
			{ name = "Небесный луч", power = 1.2, fx = "beam" },
			{ name = "Благословение", heal = 1.5, cooldown = 2, fx = "heal" },
			{ name = "Карающий удар", power = 1.6, cooldown = 2, fx = "slam" },
			{ name = "Приговор небес", power = 2, accuracy = 0.9, effect = "weaken", cooldown = 3, fx = "thunder" }
		),
	},
	MoonUnicorn = {
		name = "Лунный единорог",
		family = "Water",
		health = 65,
		power = 12,
		speed = 10.5,
		about = "Редкий гость. Приходит на лунный лёд, когда думает, что никто не смотрит.",
		abilities = kit(
			{ name = "Удар рогом", power = 1, fx = "slash" },
			{ name = "Лунный луч", power = 1.2, fx = "beam" },
			{ name = "Прилив сил", heal = 1.5, cooldown = 2, fx = "heal" },
			{ name = "Лунная дорожка", effect = "haste", fx = "aura" },
			{ name = "Звёздный град", power = 1.6, cooldown = 2, fx = "rain" },
			{ name = "Полнолуние", power = 2, accuracy = 0.9, effect = "stun", heal = 1.5, cooldown = 3, fx = "storm" }
		),
	},
	SkyDragon = {
		name = "Небесный дракон",
		family = "Air",
		health = 55,
		power = 13.2,
		speed = 7.5,
		about = "Хранитель Небесного предела. Держит небо, чтобы оно не упало. Пока получается.",
		abilities = kit(
			{ name = "Удар когтей", power = 1, fx = "slash" },
			{ name = "Грозовое дыхание", power = 0.7, effect = "burn", fx = "beam" },
			{ name = "Звёздная чешуя", effect = "shield", cooldown = 2, fx = "shield" },
			{ name = "Буря крыльев", power = 1.2, effect = "slow", cooldown = 2, fx = "storm" },
			{ name = "Падающие звёзды", power = 1.6, cooldown = 2, fx = "rain" },
			{ name = "Падение неба", power = 2, accuracy = 0.9, effect = "stun", drain = 0.5, cooldown = 3, fx = "slam" }
		),
	},
	Moroz = {
		name = "Мороз-воевода",
		family = "Water",
		health = 76,
		power = 12,
		speed = 9,
		about = "Приходит с первым снегом и уходит с последним. Подарки приносит тем, кто умеет драться.",
		abilities = kit(
			{ name = "Удар посохом", power = 1, fx = "slam" },
			{ name = "Студёный ветер", power = 0.7, effect = "weaken", fx = "storm" },
			{ name = "Ледяной каток", effect = "haste", fx = "aura" },
			{ name = "Горячий сбитень", heal = 1.5, cooldown = 2, fx = "heal" },
			{ name = "Ледяные копья", power = 1.6, cooldown = 2, fx = "rain" },
			{ name = "Трескучий мороз", power = 2, accuracy = 0.9, effect = "stun", cooldown = 3, fx = "burst" }
		),
	},
	Owlbear = {
		name = "Совомедведь",
		family = "Earth",
		health = 63,
		power = 12,
		speed = 8,
		about = "Тело медведя, голова совы. Нападает молча и ломает строй.",
		abilities = kit(
			{ name = "Удар клювом", power = 1, fx = "slash" },
			{ name = "Медвежья лапа", power = 0.8, effect = "slow", fx = "slam" },
			{ name = "Рваные когти", power = 1.2, fx = "slash" },
			{ name = "Ночной ух", power = 0.7, effect = "weaken", fx = "burst" },
			{ name = "Бурелом", power = 1.6, cooldown = 2, fx = "slam" },
			{ name = "Гнев чащи", power = 2, accuracy = 0.9, effect = "stun", cooldown = 3, fx = "storm" }
		),
	},
	KoboldMiner = {
		name = "Кобольд-рудокоп",
		family = "Earth",
		health = 59,
		power = 12,
		speed = 11,
		about = "Живёт в штольнях и не расстаётся с киркой. Ловкий и упрямый.",
		abilities = kit(
			{ name = "Удар киркой", power = 1, fx = "slash" },
			{ name = "Горсть щебня", power = 0.75, effect = "weaken", fx = "rain" },
			{ name = "Укол жилы", power = 1.2, fx = "slash" },
			{ name = "Шаг в штольню", effect = "dodge", fx = "aura" },
			{ name = "Подрыв", power = 1.6, cooldown = 2, fx = "burst" },
			{ name = "Обвал забоя", power = 2, accuracy = 0.9, effect = "slow", cooldown = 3, fx = "rain" }
		),
	},
	RiverDrake = {
		name = "Речной дрейк",
		family = "Water",
		health = 62,
		power = 12.6,
		speed = 10,
		about = "Молодой водяной дракон. Прячется в омуте и бьёт хвостом.",
		abilities = kit(
			{ name = "Бросок из воды", power = 1, fx = "slash" },
			{ name = "Струя", power = 0.8, effect = "slow", fx = "bolt" },
			{ name = "Плавник-лезвие", power = 1.2, fx = "slash" },
			{ name = "Быстрая вода", effect = "haste", fx = "aura" },
			{ name = "Водоворот", power = 1.6, cooldown = 2, fx = "storm" },
			{ name = "Большое половодье", power = 2, accuracy = 0.9, effect = "slow", cooldown = 3, fx = "rain" }
		),
	},
	RuneRhino = {
		name = "Рунный носорог",
		family = "Earth",
		health = 76,
		power = 12,
		speed = 6,
		about = "Древние руны горят на шкуре. Если разбежался, его не остановить.",
		abilities = kit(
			{ name = "Удар рогом", power = 1, fx = "slam" },
			{ name = "Топот", power = 0.75, effect = "slow", fx = "slam" },
			{ name = "Таран", power = 1.2, fx = "slam" },
			{ name = "Руна камня", effect = "shield", fx = "shield" },
			{ name = "Рунный разлом", power = 1.6, cooldown = 2, fx = "burst" },
			{ name = "Живая лавина", power = 2, accuracy = 0.9, effect = "stun", cooldown = 3, fx = "slam" }
		),
	},
	Sabertooth = {
		name = "Саблезуб",
		family = "Air",
		health = 46,
		power = 13.2,
		speed = 11,
		about = "Зверь первых бурь. Между клыками пробегает молния.",
		abilities = kit(
			{ name = "Клыки-сабли", power = 1, fx = "slash" },
			{ name = "Искра в загривке", power = 0.7, effect = "stun", cooldown = 3, fx = "bolt" },
			{ name = "Прыжок из засады", power = 1.2, fx = "slash" },
			{ name = "Погоня", effect = "haste", fx = "aura" },
			{ name = "Громовой рык", power = 1.6, cooldown = 2, fx = "burst" },
			{ name = "Охота бури", power = 2, accuracy = 0.9, effect = "slow", cooldown = 3, fx = "storm" }
		),
	},
	Werewolf = {
		name = "Оборотень",
		family = "Shadow",
		health = 56,
		power = 13.8,
		speed = 9,
		about = "Разорвал цепи в первое же полнолуние. Чем дольше бой, тем он злее.",
		abilities = kit(
			{ name = "Рывок когтями", power = 1, fx = "slash" },
			{ name = "Кровавый укус", power = 1, drain = 0.3, fx = "slash" },
			{ name = "Обрывок цепи", power = 1.2, fx = "slash" },
			{ name = "Вой на луну", effect = "empower", fx = "aura" },
			{ name = "Прыжок полнолуния", power = 1.6, cooldown = 2, fx = "slam" },
			{ name = "Лунное безумие", power = 2, accuracy = 0.9, drain = 0.4, cooldown = 3, fx = "storm" }
		),
	},
	RavenPriest = {
		name = "Жрец воронов",
		family = "Shadow",
		health = 54,
		power = 13.8,
		speed = 10,
		about = "Слышит, о чём кричат птицы на поле боя. Платит им чужой силой.",
		abilities = kit(
			{ name = "Удар посохом", power = 1, fx = "slam" },
			{ name = "Дурная примета", power = 0.7, effect = "weaken", fx = "bolt" },
			{ name = "Аметистовый луч", power = 1.2, fx = "beam" },
			{ name = "Перья тени", effect = "dodge", fx = "aura" },
			{ name = "Стая", power = 1.6, cooldown = 2, fx = "rain" },
			{ name = "Чёрное пророчество", power = 2, accuracy = 0.9, effect = "poison", cooldown = 3, fx = "storm" }
		),
	},
	Basilisk = {
		name = "Василиск",
		family = "Earth",
		health = 63,
		power = 13.2,
		speed = 7,
		about = "От его взгляда тело каменеет. Лучше не смотреть в глаза.",
		abilities = kit(
			{ name = "Укус василиска", power = 1, fx = "slash" },
			{ name = "Ядовитый плевок", power = 0.7, effect = "poison", fx = "bolt" },
			{ name = "Удар хвостом", power = 1.2, fx = "slam" },
			{ name = "Тяжёлый взгляд", power = 0.7, effect = "slow", fx = "beam" },
			{ name = "Окаменение", power = 1.4, effect = "stun", cooldown = 3, fx = "beam" },
			{ name = "Сад камней", power = 2, accuracy = 0.9, effect = "slow", cooldown = 3, fx = "rain" }
		),
	},
	Hydra = {
		name = "Гидра",
		family = "Water",
		health = 67,
		power = 13.2,
		speed = 6,
		about = "Три головы и ни одной доброй. Раны затягиваются прямо в бою.",
		abilities = kit(
			{ name = "Укус трёх голов", power = 1, fx = "slash" },
			{ name = "Болотный яд", power = 0.7, effect = "poison", fx = "bolt" },
			{ name = "Хлёст шеями", power = 1.2, fx = "slash" },
			{ name = "Новая голова", heal = 1.5, cooldown = 2, fx = "heal" },
			{ name = "Тройной поток", power = 1.6, cooldown = 2, fx = "beam" },
			{ name = "Ярость трёх голов", power = 2, accuracy = 0.9, effect = "poison", cooldown = 3, fx = "storm" }
		),
	},
	Kitsune = {
		name = "Кицунэ",
		family = "Fire",
		health = 57,
		power = 12,
		speed = 12,
		about = "Огненная лиса с веером хвостов. Каждый хвост хранит своё пламя.",
		abilities = kit(
			{ name = "Лисий огонь", power = 1, fx = "bolt" },
			{ name = "Блуждающие огоньки", power = 0.7, effect = "burn", fx = "rain" },
			{ name = "Росчерк хвостов", power = 1.2, fx = "slash" },
			{ name = "Морок", effect = "dodge", fx = "aura" },
			{ name = "Танец хвостов", power = 1.6, cooldown = 2, fx = "storm" },
			{ name = "Пламя тысячи лет", power = 2, accuracy = 0.9, effect = "burn", cooldown = 3, fx = "burst" }
		),
	},
	AnubisGuard = {
		name = "Страж Анубиса",
		family = "Light",
		health = 64,
		power = 12.6,
		speed = 9,
		about = "Стоит у врат усыпальницы и взвешивает каждого, кто вошёл.",
		abilities = kit(
			{ name = "Удар секирой", power = 1, fx = "slash" },
			{ name = "Весы суда", power = 0.75, effect = "weaken", fx = "beam" },
			{ name = "Лунная дуга", power = 1.2, fx = "slash" },
			{ name = "Печать усыпальницы", effect = "shield", fx = "shield" },
			{ name = "Приговор", power = 1.6, cooldown = 2, fx = "slam" },
			{ name = "Врата вечности", power = 2, accuracy = 0.9, effect = "slow", cooldown = 3, fx = "burst" }
		),
	},
	Lich = {
		name = "Лич",
		family = "Shadow",
		health = 52,
		power = 15,
		speed = 8.5,
		about = "Король, который отказался умирать. Тянет жизнь из живых.",
		abilities = kit(
			{ name = "Костяной посох", power = 1, fx = "slam" },
			{ name = "Могильный холод", power = 0.7, effect = "slow", fx = "bolt" },
			{ name = "Луч души", power = 1.2, fx = "beam" },
			{ name = "Жатва", power = 0.9, drain = 0.6, cooldown = 2, fx = "beam" },
			{ name = "Крик черепа", power = 1.6, cooldown = 2, fx = "burst" },
			{ name = "Последний указ", power = 2, accuracy = 0.9, effect = "weaken", cooldown = 3, fx = "storm" }
		),
	},
	Manticore = {
		name = "Мантикора",
		family = "Fire",
		health = 61,
		power = 12.6,
		speed = 10,
		about = "Лев, дракон и скорпион в одной шкуре. Жало хуже клыков.",
		abilities = kit(
			{ name = "Львиный укус", power = 1, fx = "slash" },
			{ name = "Жало", power = 0.7, effect = "poison", fx = "slash" },
			{ name = "Удар с крыла", power = 1.2, fx = "slam" },
			{ name = "Рык пустыни", effect = "empower", fx = "aura" },
			{ name = "Раскалённый песок", power = 1.5, effect = "burn", cooldown = 2, fx = "rain" },
			{ name = "Три зверя", power = 2, accuracy = 0.9, effect = "poison", cooldown = 3, fx = "storm" }
		),
	},
	AbyssGuardian = {
		name = "Страж бездны",
		family = "Water",
		health = 62,
		power = 12.6,
		speed = 8,
		about = "Поднялся из глубины вслед за ушедшим морем. Трезубец помнит шторма.",
		abilities = kit(
			{ name = "Удар трезубцем", power = 1, fx = "slash" },
			{ name = "Давление глубин", power = 0.8, effect = "slow", fx = "bolt" },
			{ name = "Бросок гарпуна", power = 1.2, fx = "bolt" },
			{ name = "Чешуя бездны", effect = "shield", fx = "shield" },
			{ name = "Приливный вал", power = 1.6, cooldown = 2, fx = "slam" },
			{ name = "Зов глубины", power = 2, accuracy = 0.9, effect = "stun", cooldown = 3, fx = "storm" }
		),
	},
	Qilin = {
		name = "Цилинь",
		family = "Light",
		health = 62,
		power = 10.8,
		speed = 11,
		about = "Приходит к тем, кому скоро повезёт. Копыта не мнут траву.",
		abilities = kit(
			{ name = "Золотое копыто", power = 1, fx = "slam" },
			{ name = "Нефритовое сияние", power = 0.8, effect = "weaken", fx = "beam" },
			{ name = "Удар рогами", power = 1.2, fx = "slash" },
			{ name = "Добрый знак", heal = 1.5, cooldown = 2, fx = "heal" },
			{ name = "Небесный бег", power = 1.6, cooldown = 2, fx = "burst" },
			{ name = "Благословение дракона", power = 2, accuracy = 0.9, effect = "haste", cooldown = 3, fx = "storm" }
		),
	},
	OrcWarlord = {
		name = "Вождь орков",
		family = "Fire",
		health = 64,
		power = 13.2,
		speed = 7,
		about = "Доспех раскалён изнутри. Ведёт орду с секирой в руке.",
		abilities = kit(
			{ name = "Рубящий удар", power = 1, fx = "slash" },
			{ name = "Горячая сталь", power = 0.7, effect = "burn", fx = "slash" },
			{ name = "Раскол щита", power = 1.2, fx = "slam" },
			{ name = "Боевой клич", effect = "empower", fx = "aura" },
			{ name = "Удар с плеча", power = 1.6, cooldown = 2, fx = "slam" },
			{ name = "Поступь орды", power = 2, accuracy = 0.9, effect = "weaken", cooldown = 3, fx = "slam" }
		),
	},
	OniWarlord = {
		name = "Они-воевода",
		family = "Fire",
		health = 59,
		power = 14.4,
		speed = 7,
		about = "Рогатый великан с шипастой палицей. Любит, когда земля дрожит.",
		abilities = kit(
			{ name = "Удар палицей", power = 1, fx = "slam" },
			{ name = "Огненный пинок", power = 0.7, effect = "burn", fx = "slam" },
			{ name = "Размах канабо", power = 1.2, fx = "slash" },
			{ name = "Хохот они", power = 0.7, effect = "weaken", fx = "burst" },
			{ name = "Прыжок на врага", power = 1.6, cooldown = 2, fx = "slam" },
			{ name = "Праздник огня", power = 2, accuracy = 0.9, effect = "stun", cooldown = 3, fx = "burst" }
		),
	},
	Behemoth = {
		name = "Бехемот",
		family = "Earth",
		health = 80,
		power = 12,
		speed = 5,
		about = "Гора, которая однажды встала и пошла. Под коркой течёт лава.",
		abilities = kit(
			{ name = "Удар кулаком", power = 1, fx = "slam" },
			{ name = "Тряска", power = 0.75, effect = "slow", fx = "slam" },
			{ name = "Бросок скалы", power = 1.2, fx = "rain" },
			{ name = "Каменная корка", effect = "shield", fx = "shield" },
			{ name = "Два кулака", power = 1.6, cooldown = 2, fx = "slam" },
			{ name = "Рождение горы", power = 2, accuracy = 0.9, effect = "stun", cooldown = 3, fx = "burst" }
		),
	},
	Nightmare = {
		name = "Конь-кошмар",
		family = "Shadow",
		health = 56,
		power = 12.6,
		speed = 11,
		about = "Скачет там, где спят плохо. Грива горит лиловым огнём.",
		abilities = kit(
			{ name = "Удар копытом", power = 1, fx = "slam" },
			{ name = "Дурной сон", power = 0.7, effect = "weaken", fx = "bolt" },
			{ name = "Лиловый галоп", power = 1.2, fx = "slash" },
			{ name = "Растаять во тьме", effect = "dodge", fx = "aura" },
			{ name = "Топот кошмара", power = 1.6, cooldown = 2, fx = "slam" },
			{ name = "Ночь без рассвета", power = 2, accuracy = 0.9, drain = 0.4, cooldown = 3, fx = "storm" }
		),
	},
	Wyvern = {
		name = "Виверна",
		family = "Fire",
		health = 61,
		power = 12.6,
		speed = 10,
		about = "Гнездится на краю кратера. Падает на добычу, сложив крылья.",
		abilities = kit(
			{ name = "Когти виверны", power = 1, fx = "slash" },
			{ name = "Плевок огнём", power = 0.7, effect = "burn", fx = "bolt" },
			{ name = "Хвост-плеть", power = 1.2, fx = "slash" },
			{ name = "Восходящий поток", effect = "haste", fx = "aura" },
			{ name = "Пике", power = 1.6, cooldown = 2, fx = "slam" },
			{ name = "Огненный смерч", power = 2, accuracy = 0.9, effect = "burn", cooldown = 3, fx = "storm" }
		),
	},
	Thunderbird = {
		name = "Громовая птица",
		family = "Air",
		health = 46,
		power = 13.2,
		speed = 11,
		about = "Взмах её крыльев слышно за три острова. Гроза летит следом.",
		abilities = kit(
			{ name = "Клюв молнии", power = 1, fx = "slash" },
			{ name = "Разряд", power = 0.7, effect = "stun", cooldown = 3, fx = "bolt" },
			{ name = "Железные перья", power = 1.2, fx = "rain" },
			{ name = "Попутный ветер", effect = "haste", fx = "aura" },
			{ name = "Раскат грома", power = 1.6, cooldown = 2, fx = "burst" },
			{ name = "Сердце грозы", power = 2, accuracy = 0.9, effect = "slow", cooldown = 3, fx = "storm" }
		),
	},
	FrostBear = {
		name = "Ледяной медведь",
		family = "Water",
		health = 76,
		power = 12,
		speed = 7,
		about = "Вырос вместе с ледником. Шерсть давно стала льдом.",
		abilities = kit(
			{ name = "Ледяная лапа", power = 1, fx = "slam" },
			{ name = "Морозный рёв", power = 0.75, effect = "slow", fx = "bolt" },
			{ name = "Захват", power = 1.2, fx = "slash" },
			{ name = "Панцирь льда", effect = "shield", fx = "shield" },
			{ name = "Удар ледника", power = 1.6, cooldown = 2, fx = "slam" },
			{ name = "Вечная мерзлота", power = 2, accuracy = 0.9, effect = "stun", cooldown = 3, fx = "rain" }
		),
	},
	DeathKnight = {
		name = "Рыцарь смерти",
		family = "Shadow",
		health = 58,
		power = 13.2,
		speed = 8,
		about = "Служит короне, которой больше нет. Руны на мече ещё светятся.",
		abilities = kit(
			{ name = "Рунный меч", power = 1, fx = "slash" },
			{ name = "Клеймо", power = 0.7, effect = "weaken", fx = "bolt" },
			{ name = "Похищение сил", power = 1, drain = 0.6, cooldown = 2, fx = "slash" },
			{ name = "Мёртвая хватка", power = 0.7, effect = "slow", fx = "burst" },
			{ name = "Казнь", power = 1.6, cooldown = 2, fx = "slash" },
			{ name = "Марш мертвецов", power = 2, accuracy = 0.9, drain = 0.4, cooldown = 3, fx = "storm" }
		),
	},
	DragonTurtle = {
		name = "Драконья черепаха",
		family = "Water",
		health = 82,
		power = 10.8,
		speed = 5,
		about = "Старше самих островов. Говорят, один из них был её панцирем.",
		abilities = kit(
			{ name = "Удар клювом", power = 1, fx = "slash" },
			{ name = "Кипящий пар", power = 0.75, effect = "burn", fx = "beam" },
			{ name = "Удар панцирем", power = 1.2, fx = "slam" },
			{ name = "Спрятаться в панцирь", effect = "shield", fx = "shield" },
			{ name = "Тяжёлая волна", power = 1.6, cooldown = 2, fx = "slam" },
			{ name = "Дрейф острова", power = 2, accuracy = 0.9, effect = "slow", cooldown = 3, fx = "burst" }
		),
	},
	StormTitan = {
		name = "Титан бурь",
		family = "Light",
		health = 61,
		power = 13.8,
		speed = 7,
		about = "Куёт молнии на вершине мира. Одна всегда у него в руке.",
		abilities = kit(
			{ name = "Копьё-молния", power = 1, fx = "bolt" },
			{ name = "Слепящий разряд", power = 0.7, effect = "weaken", fx = "beam" },
			{ name = "Удар рукавицей", power = 1.2, fx = "slam" },
			{ name = "Небесный доспех", effect = "shield", fx = "shield" },
			{ name = "Бросок молнии", power = 1.6, cooldown = 2, fx = "bolt" },
			{ name = "Гнев вершины", power = 2, accuracy = 0.9, effect = "stun", cooldown = 3, fx = "storm" }
		),
	},
}
Data.starters = { "AshWolf", "SeaSerpent", "StormGriffin", "StoneGolem" }

-- Дикие существа водятся только в своей локации. Хранителя поймать нельзя, победа над ним открывает следующую локацию.
Data.locations = {
	{
		id = "GreenHills",
		name = "Зелёные холмы",
		min = 1,
		max = 10,
		wild = {
			"GoblinRaider", "ForestSpirit", "ShadowPanther",
			"Owlbear", "KoboldMiner", "RiverDrake", "RuneRhino",
		},
		rares = { "CelestialStag", "Sabertooth" },
		guardian = { species = "MossBoar", level = 10, health = 2.55, abilities = { 1, 2, 3, 4 } },
	},
	{
		id = "OldForest",
		name = "Старый лес",
		min = 10,
		max = 25,
		tint = "B98CFF",
		wild = {
			"SwampShaman", "ElfRanger", "Treant",
			"Werewolf", "RavenPriest", "Basilisk", "Hydra",
		},
		rares = { "FairyGuard", "Kitsune" },
		guardian = { species = "Leshy", level = 25, health = 3.3, abilities = { 1, 2, 3, 4, 5 } },
	},
	{
		id = "Ruins",
		name = "Забытые руины",
		min = 25,
		max = 45,
		tint = "FFC46B",
		wild = {
			"SkeletonGuard", "Gargoyle", "Djinn",
			"AnubisGuard", "Lich", "Manticore", "AbyssGuardian",
		},
		rares = { "Sphinx", "Qilin" },
		guardian = { species = "BoneDragon", level = 45, health = 3.6, abilities = { 1, 2, 3, 4, 5 } },
	},
	{
		id = "FireMountains",
		name = "Огненные горы",
		min = 45,
		max = 70,
		tint = "FF6A3C",
		wild = {
			"Minotaur", "Salamander", "Cerberus",
			"OrcWarlord", "OniWarlord", "Behemoth", "Nightmare",
		},
		rares = { "Phoenix", "Wyvern" },
		guardian = { species = "FlameLord", level = 70, health = 3, abilities = { 1, 2, 3, 4, 5 } },
	},
	{
		id = "SkyLimit",
		name = "Небесный предел",
		min = 70,
		max = 100,
		tint = "7FD4FF",
		wild = {
			"Harpy", "FrostGiant", "WingedGuard",
			"Thunderbird", "FrostBear", "DeathKnight", "DragonTurtle",
		},
		rares = { "MoonUnicorn", "StormTitan" },
		guardian = { species = "SkyDragon", level = 100, health = 3.05, abilities = { 1, 2, 3, 4, 5 } },
	},
}

-- Сезонные события. from и to: месяц и день одним числом, 1215 это 15 декабря. need: сколько боёв выиграть.
-- Существо события в локациях не живёт: после праздника его можно только выменять.
Data.events = {
	{ id = "Winter", name = "Праздник Мороза", from = 1215, to = 228, dates = "15.12 – 28.02", last = "28 февраля", species = "Moroz", need = 30 },
}

-- Пробуждение: с какого уровня, сколько монет, во сколько раз больше здоровье и сила, сильнее особая способность
-- и крупнее само существо. Первое сразу открывает особую способность.
Data.awakenings = {
	{ level = 30, price = 1000, stats = 1.05, best = 1, size = 1.1 },
	{ level = 75, price = 4000, stats = 1.1, best = 1.3, size = 1.2 },
}

-- Общий босс у чёрных врат на площади: раз в every секунд, на lasts секунд. health: во сколько раз он живучее обычного
-- существа на каждого игрока сервера, abilities: какими способностями бьёт, stage и size: вид, least: какую долю
-- здоровья надо снять для награды, wins: за сколько побед дарят самого босса, won и lost: награда в обычных победах.
Data.boss = {
	species = { "Behemoth", "StormTitan", "OniWarlord", "DragonTurtle", "DeathKnight", "Wyvern" },
	every = 1200,
	lasts = 300,
	health = 3.3,
	power = 1.2,
	abilities = { 1, 3, 5 },
	stage = 3,
	size = 1.7,
	least = 0.01,
	wins = 3,
	won = { xp = 6, coins = 10 },
	lost = { xp = 2, coins = 3 },
}

function Data.location(id: string)
	for index, location in Data.locations do
		if location.id == id then
			return location, index
		end
	end
	return nil, 0
end

-- own: ложится на своего питомца, иначе на соперника. speed и power: во сколько раз меняет характеристику
Data.effects = {
	burn = { name = "Горение", turns = 3, damage = 0.3 },
	poison = { name = "Отравление", turns = 4, damage = 0.2 },
	slow = { name = "Замедление", turns = 2, speed = 0.7, power = 0.85 },
	weaken = { name = "Ослабление", turns = 2, power = 0.75 },
	empower = { name = "Усиление", turns = 2, power = 1.5, own = true },
	haste = { name = "Ускорение", turns = 2, speed = 1.3, power = 1.3, own = true },
	shield = { name = "Щит", turns = 2, absorb = 1.2, own = true },
	dodge = { name = "Уклонение", own = true },
	stun = { name = "Оглушение" },
}

function Data.familyMultiplier(attacker: string, defender: string): number
	if Data.families[attacker].beats == defender then
		return 1.5
	elseif Data.families[defender].beats == attacker then
		return 0.67
	end
	return 1
end

return Data
