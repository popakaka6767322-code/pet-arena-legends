-- Все числа баланса лежат здесь. Файл не использует Roblox API, чтобы тесты шли в обычном Luau.
local Data = {}

Data.maxLevel = 100
Data.teamSize = 3
Data.loadoutSize = 3
-- shortcut: жёсткий предел коллекции без кнопки «Отпустить», добавить её вместе с платными слотами
Data.maxPets = 200
Data.winCatchChance = 0.5
Data.trapMaxChance = 0.8
-- дикие бьют слабее: иначе новичок с одним питомцем проигрывает половину боёв на равных
Data.wildPower = 0.8

Data.families = {
	Fire = { name = "Огонь", beats = "Air", color = "E8603C" },
	Water = { name = "Вода", beats = "Fire", color = "3A8DDE" },
	Air = { name = "Воздух", beats = "Earth", color = "7CC7C9" },
	Earth = { name = "Земля", beats = "Water", color = "9A7446" },
	Light = { name = "Свет", beats = "Shadow", color = "E2B93B" },
	Shadow = { name = "Тень", beats = "Light", color = "7A56B3" },
}

-- weight: относительный шанс встретить, mul: множитель характеристик
Data.rarities = {
	{ name = "Обычный", weight = 60, mul = 0.95, color = "C9D1DC" },
	{ name = "Редкий", weight = 26, mul = 1, color = "5AA9FF" },
	{ name = "Эпический", weight = 11, mul = 1.05, color = "C07BFF" },
	{ name = "Легендарный", weight = 3, mul = 1.1, color = "FFB02E" },
}

-- Сумма health/60 + power/12 + speed/10 у всех равна 3, это проверяет тест.
Data.species = {
	Ember = { name = "Уголёк", family = "Fire", health = 54, power = 13.2, speed = 10, starter = true },
	Droplet = { name = "Капелька", family = "Water", health = 66, power = 12, speed = 9, starter = true },
	Whirl = { name = "Вихрик", family = "Air", health = 54, power = 12, speed = 11, starter = true },
	Boulder = { name = "Булыжник", family = "Earth", health = 72, power = 12, speed = 8, starter = true },
	Ray = { name = "Лучик", family = "Light", health = 60, power = 12, speed = 10 },
	Dusk = { name = "Сумрак", family = "Shadow", health = 48, power = 13.2, speed = 11 },
}
Data.speciesOrder = { "Ember", "Droplet", "Whirl", "Boulder", "Ray", "Dusk" }

-- own: ложится на своего питомца, иначе на соперника
Data.effects = {
	burn = { name = "Горение", turns = 3, damage = 0.3 },
	poison = { name = "Отравление", turns = 4, damage = 0.2 },
	slow = { name = "Замедление", turns = 2, stat = "speed", mul = 0.7 },
	weaken = { name = "Ослабление", turns = 2, stat = "power", mul = 0.75 },
	empower = { name = "Усиление", turns = 2, stat = "power", mul = 1.25, own = true },
	haste = { name = "Ускорение", turns = 2, stat = "speed", mul = 1.3, own = true },
	shield = { name = "Щит", turns = 2, absorb = 1.2, own = true },
	dodge = { name = "Уклонение", own = true },
	stun = { name = "Оглушение" },
}

-- power: коэффициент урона, heal: лечение в долях Силы, drain: доля урона, которая лечит
Data.abilities = {
	Fire = {
		{ name = "Искра", level = 1, power = 1 },
		{ name = "Жар", level = 1, power = 0.7, effect = "burn" },
		{ name = "Пламенный хвост", level = 10, power = 1.2 },
		{ name = "Разгон пламени", level = 25, effect = "empower" },
		{ name = "Лавовый удар", level = 50, power = 1.6, cooldown = 2 },
		{ name = "Извержение", level = 75, power = 2, accuracy = 0.9, effect = "burn", cooldown = 3 },
	},
	Water = {
		{ name = "Брызги", level = 1, power = 1 },
		{ name = "Течение", level = 1, power = 0.7, effect = "slow" },
		{ name = "Волна", level = 10, power = 1.2 },
		{ name = "Живая вода", level = 25, heal = 1.5, cooldown = 2 },
		{ name = "Прилив", level = 50, power = 1.6, cooldown = 2 },
		{ name = "Цунами", level = 75, power = 2, accuracy = 0.9, effect = "slow", cooldown = 3 },
	},
	Air = {
		{ name = "Порыв", level = 1, power = 1 },
		{ name = "Ветряной шаг", level = 1, effect = "haste" },
		{ name = "Шквал", level = 10, power = 1.2 },
		{ name = "Лёгкость пера", level = 25, effect = "dodge", cooldown = 3 },
		{ name = "Буря", level = 50, power = 1.6, cooldown = 2 },
		{ name = "Небесный удар", level = 75, power = 2, accuracy = 0.9, effect = "stun", cooldown = 3 },
	},
	Earth = {
		{ name = "Камешек", level = 1, power = 1 },
		{ name = "Каменная кожа", level = 1, effect = "shield", cooldown = 2 },
		{ name = "Удар валуна", level = 10, power = 1.2 },
		{ name = "Оползень", level = 25, power = 0.7, effect = "weaken" },
		{ name = "Обвал", level = 50, power = 1.6, cooldown = 2 },
		{ name = "Землетрясение", level = 75, power = 2, accuracy = 0.9, effect = "shield", cooldown = 3 },
	},
	Light = {
		{ name = "Луч", level = 1, power = 1 },
		-- без перезарядки лечение гасило бы обычную атаку каждый ход и бой не кончался бы
		{ name = "Тёплый свет", level = 1, heal = 1, cooldown = 2 },
		{ name = "Вспышка", level = 10, power = 1.2 },
		{ name = "Благословение", level = 25, effect = "empower" },
		{ name = "Лучистый удар", level = 50, power = 1.6, cooldown = 2 },
		{ name = "Рассвет", level = 75, power = 2, accuracy = 0.9, heal = 1.5, cooldown = 3 },
	},
	Shadow = {
		{ name = "Укус тени", level = 1, power = 1 },
		{ name = "Дымка", level = 1, power = 0.7, effect = "weaken" },
		{ name = "Теневой коготь", level = 10, power = 1.2, drain = 0.5 },
		{ name = "Яд", level = 25, power = 0.6, effect = "poison" },
		{ name = "Тёмный рывок", level = 50, power = 1.6, cooldown = 2 },
		{ name = "Затмение", level = 75, power = 2, accuracy = 0.9, effect = "weaken", drain = 0.5, cooldown = 3 },
	},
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
