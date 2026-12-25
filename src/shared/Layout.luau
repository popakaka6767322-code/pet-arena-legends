-- Что где стоит. Сервер и клиент считают раскладку одинаково: сервер ставит преграды, клиент рисует.
-- Без Roblox API, поэтому раскладку проверяет тест.
local Data = require("./Data")
local Land = require("./Land")

local Layout = {}

-- Преграды: { ширина, высота, глубина, x, y, z, цилиндр }. Чего здесь нет, сквозь то можно пройти.
Layout.solid = {
	Oak = { { 3.2, 8, 3.2, -0.3, 4, 0, true } },
	Pine = { { 2, 8, 2, 0, 4, 0, true } },
	FestiveTree = { { 6.6, 12, 6.6, 0, 6, 0, true } },
	DeadTree = { { 2.8, 6, 2.6, 0, 3, 0, true } },
	Rocks = { { 4.6, 3, 4.2, 0, 1.2, 0 } },
	Crag = { { 6.6, 2.8, 6.4, 0, 1.1, 0 }, { 4.8, 7, 3.4, 0.4, 3.4, 1.4 } },
	RuneStone = { { 2.6, 7.2, 1.8, 0, 3.5, 0 } },
	Tent = { { 6.2, 4.6, 6.2, 0, 2.2, 0, true } },
	Campfire = { { 3.6, 1, 3.6, 0, 0.3, 0, true } },
	Altar = { { 9.2, 1.4, 9.2, 0, 0.05, 0, true } },
	Portal = {
		{ 14, 1.6, 10, 0, -0.1, 0 },
		{ 11, 1.8, 6.8, 0, 0.6, 0 },
		{ 9, 2, 5, 0, 1.2, 0 },
		{ 2.8, 11, 2.8, -6, 6, 0 },
		{ 2.8, 11, 2.8, 6, 6, 0 },
		{ 9, 2.4, 2.4, 0, 13, 0 },
	},
	Lamp = { { 1.5, 6, 1.5, 0, 3, 0, true } },
	Stall = { { 8.6, 8, 5.6, 0, 4, 0 } },
	Column = { { 2.6, 9.6, 2.6, 0, 4.8, 0, true } },
	Ruin = { { 3.2, 1.6, 4.8, 0, 0.4, 0 }, { 2.6, 5.6, 2.6, 0, 2.8, 0.8, true } },
	HouseBlue = { { 9, 10, 9.4, 0, 4.6, 0 } },
	HouseRed = { { 10.8, 10, 9.4, 0, 4.6, 0.6 } },
	Banner = { { 1.4, 10, 1.4, 0, 5, 0, true } },
	Fountain = { { 12.8, 2.4, 12.8, 0, 0.7, 0, true }, { 3.6, 9, 3.6, 0, 5, 0, true } },
	Cart = { { 3.6, 3, 4.6, 0, 1.3, 0.8 } },
	TrialTower = { { 13.4, 1.4, 12.8, 0, 0, 0, true }, { 10.6, 2, 10, 0, 0.6, 0, true }, { 7.6, 26, 7.6, 0, 13, 0.6, true } },
	Mentor = { { 2.2, 5, 2.2, 0, 2.5, 0, true } },
	Elder = { { 9, 3, 9, 0, 0.8, 0, true }, { 6.4, 16, 6.4, 0, 8, 0, true } },
	GlowCap = { { 1.8, 5, 1.8, -0.4, 2.5, 0, true } },
	RootArch = { { 4, 9, 3.6, -4.7, 4, 0 }, { 4, 9, 3.6, 4.7, 4, 0 } },
	Hut = { { 6.6, 11, 6.2, 0, 5.2, 0.2 } },
	Pavilion = { { 10.8, 1.4, 10.8, 0, 0.05, 0, true } },
	Totem = { { 2.4, 8, 2.4, 0, 4, 0, true } },
	Obelisk = { { 5.2, 1.6, 5.2, 0, 0.5, 0 }, { 3.2, 12, 3.2, 0, 6, 0 } },
	Gate = { { 6.6, 11, 5, -5.5, 5, 0 }, { 6.6, 11, 5, 5.5, 5, 0 } },
	Temple = {
		{ 27, 2, 25, 0, 0, 0 },
		{ 24, 2.6, 20.4, 0, 1.1, 1.4 },
		{ 10, 2.4, 3, 0, 0.6, -9.6 },
		{ 15.6, 9, 13.6, 0, 6.5, 1.1 },
		{ 1.8, 9, 1.8, -10.2, 6.5, -7.8, true },
		{ 1.8, 9, 1.8, -6.6, 6.5, -7.6, true },
		{ 1.8, 9, 1.8, -3.4, 6.5, -7.6, true },
		{ 1.8, 9, 1.8, 3.2, 6.5, -7.6, true },
		{ 1.8, 9, 1.8, 6.5, 6.5, -7.6, true },
		{ 1.8, 9, 1.8, 10.1, 6.5, -7.6, true },
	},
	Statue = { { 5.6, 4, 9.2, 0, 1.8, 0 }, { 3.6, 8, 6.6, 0, 6.6, -0.4 } },
	GiantBones = { { 5, 3.2, 14, 1, 1.4, -1.2 } },
	SandRocks = { { 4.8, 2.4, 4, 0, 1, 0 } },
	SandCrag = { { 5.6, 3, 5.6, 0, 1.2, 0, true }, { 3.6, 7, 3.2, 0.2, 3.4, -0.2, true } },
	Palm = { { 1.6, 9, 1.6, 0, 4.5, 0, true } },
	Brazier = { { 1.8, 4.4, 1.8, 0, 2, 0, true } },
	LavaRocks = { { 5, 2.4, 5, 0, 1, 0, true } },
	LavaCrag = { { 3.8, 8, 3.6, 0, 3.8, 0, true } },
	Basalt = { { 5, 5.6, 4.6, 0, 2.6, 0, true } },
	CharTree = { { 2.6, 6, 2.6, 0, 3, 0, true } },
	SkullPike = { { 1.4, 6, 1.4, 0, 3, 0, true } },
	FireGate = { { 4.6, 11, 4.4, -5.9, 5, 0 }, { 4.6, 11, 4.4, 5.9, 5, 0 } },
	MazeWall = { { 8.6, 10, 3, 0, 4.8, 0 } },
	Forge = { { 7, 4, 6.6, 0, 1.8, 0.2 }, { 3.8, 10, 4, 0, 6, 1.8 } },
	Throne = { { 9.8, 2, 9.6, 0, 0.45, 0 }, { 7.6, 2.4, 6.6, 0, 1.05, -0.2 }, { 6.8, 3, 4.6, 0, 3.4, 0.6 }, { 6.4, 12, 2.4, 0, 7, 2 } },
	Nest = { { 6.6, 2, 6.6, 0, 0.8, 0, true } },
	SkyGate = { { 4.4, 10, 3.4, -4.5, 4.8, 0 }, { 4.4, 10, 3.4, 4.5, 4.8, 0 } },
	SkyColumn = { { 2.4, 10, 2.4, 0, 4.8, 0, true } },
	SkyTemple = { { 18.8, 1.4, 18.8, 0, 0.05, 0, true }, { 16.6, 2, 16.6, 0, 0.2, 0, true }, { 14, 2.6, 14, 0, 0.5, 0, true } },
	SkyBell = {
		{ 8.6, 1.4, 4.4, 0, 0.05, 0 },
		{ 1.5, 8, 1.5, -3.1, 5, 0, true },
		{ 1.5, 8, 1.5, 3.1, 5, 0, true },
		{ 4, 4, 4, 0, 6, 0, true },
	},
	Astrolabe = { { 6.2, 2.4, 6.2, 0, 1, 0, true }, { 3, 9, 3, 0, 5, 0, true } },
	WingStatue = { { 4.2, 8, 3.8, 0, 4, 0.4 } },
	CloudTree = { { 3.2, 8, 3.2, 0, 4, 0, true } },
	IceRocks = { { 4.6, 2.8, 4, 0, 1.2, 0 } },
	IceCrag = { { 4, 7.6, 3.8, 0, 3.6, 0, true } },
}
for index = 1, 8 do -- столбы вокруг беседки
	local angle = (index - 0.5) * math.pi / 4
	table.insert(Layout.solid.Pavilion, { 1.4, 8, 1.4, math.cos(angle) * 4.9, 4, math.sin(angle) * 4.9, true })
end

-- Одинаковые «случайные» числа на сервере и у всех игроков.
local function randomizer(seed: number)
	return function(from: number, to: number): number
		seed = (seed * 16807) % 2147483647
		return from + (to - from) * seed / 2147483647
	end
end

local function add(list, id: string, kind: string, x: number, z: number, yaw: number?, scale: number?, tint: string?)
	local island = Land.islands[id]
	table.insert(list, {
		island = id,
		kind = kind,
		x = island.x + x,
		y = Land.height(island.x + x, island.z + z),
		z = island.z + z,
		yaw = yaw or 0,
		scale = scale or 1,
		tint = tint,
	})
end

-- Праздничные предметы стоят, только пока идёт их событие.
function Layout.stands(prop, event: string?): boolean
	return prop.event == nil or prop.event == event
end

-- Кольцо предметов лицом к центру.
local function ring(list, id: string, kind: string, x: number, z: number, radius: number, count: number, from: number?, scale: number?)
	for index = 1, count do
		local angle = (from or 0) + (index - 1) * 2 * math.pi / count
		add(list, id, kind, x + math.sin(angle) * radius, z + math.cos(angle) * radius, angle, scale)
	end
end

-- Рассыпать предметы там, где нет дороги, берега, крутых склонов и уже стоящих вещей.
local function scatter(list, id: string, random, count: number, gap: number, kinds, allowed: ((number, number) -> boolean)?)
	local island = Land.islands[id]
	local placed, tries = 0, 0
	while placed < count and tries < count * 30 do
		tries += 1
		local angle, r = random(0, 2 * math.pi), math.sqrt(random(0, 1)) * island.radius * 1.1
		local x, z = math.cos(angle) * r, math.sin(angle) * r
		local height, path, inside = Land.at(island.x + x, island.z + z)
		if height < 1.2 or path < 9 or inside < 0.9 or (allowed and not allowed(x, z)) then
			continue
		end
		if math.abs(Land.height(island.x + x + 2, island.z + z) - height) > 1.7 then
			continue
		end
		local free = true
		for _, other in list do
			local reach = gap + (if other.kind == "Tent" or other.kind == "Portal" or string.find(other.kind, "House") then 7 elseif other.kind == "Elder" or other.kind == "Hut" then 5 elseif string.find(other.kind, "Gate") or other.kind == "RootArch" then 12 elseif other.kind == "Temple" then 16 elseif other.kind == "Throne" or other.kind == "Forge" or other.kind == "MazeWall" then 5 elseif other.kind == "GiantBones" then 9 else 0)
			if (other.x - island.x - x) ^ 2 + (other.z - island.z - z) ^ 2 < reach * reach then
				free = false
				break
			end
		end
		if free then
			placed += 1
			add(list, id, kinds[1 + math.floor(random(0, #kinds - 0.001))], x, z, random(0, 6.28), random(0.8, 1.25))
		end
	end
end

local function near(x: number, z: number, spots): boolean
	for _, spot in spots do
		if (x - spot[1]) ^ 2 + (z - spot[2]) ^ 2 < spot[3] * spot[3] then
			return true
		end
	end
	return false
end

local props, altars, portals, spawns = {}, {}, {}, {}
Layout.props, Layout.altars, Layout.portals, Layout.spawns = props, altars, portals, spawns

local function portal(id: string, x: number, z: number, yaw: number, to: string?, tint: string)
	add(props, id, "Portal", x, z, yaw, 1, tint)
	local at = props[#props]
	table.insert(portals, { x = at.x, y = at.y, z = at.z, yaw = yaw, from = id, to = to, tint = tint })
end

-- level: уровень, rare: появляется время от времени, guardian: хранитель локации
local function wild(id: string, species: string, level: number, x: number, z: number, more)
	local island = Land.islands[id]
	local spawn = {
		location = id,
		species = species,
		level = level,
		x = island.x + x,
		y = Land.height(island.x + x, island.z + z),
		z = island.z + z,
	}
	for key, value in more or {} do
		spawn[key] = value
	end
	table.insert(spawns, spawn)
end

-- Ровно, сухо, рядом нет предметов и других существ.
local function clear(id: string, x: number, z: number, slope: number): boolean
	local at = Land.islands[id]
	x, z = at.x + x, at.z + z
	local y = Land.height(x, z)
	if y < 1 or Land.burns(id, x, z) then
		return false
	end
	for angle = 0, 7 do
		if math.abs(Land.height(x + 4 * math.cos(angle * math.pi / 4), z + 4 * math.sin(angle * math.pi / 4)) - y) > slope then
			return false
		end
	end
	for _, prop in props do
		if (prop.x - x) ^ 2 + (prop.z - z) ^ 2 < 49 then
			return false
		end
	end
	for _, spawn in spawns do
		if (spawn.x - x) ^ 2 + (spawn.z - z) ^ 2 < 256 then
			return false
		end
	end
	return true
end

-- Сбоку от дороги: чем дальше от портала (part от 0 до 1), тем выше уровень. side: 1 или -1, с какой стороны искать место.
local function besideRoad(id: string, species: string, part: number, side: number)
	local location = Data.location(id)
	local x, z = Land.pathAt(id, part)
	local ahead, along = Land.pathAt(id, part + 0.02)
	local long = math.sqrt((ahead - x) ^ 2 + (along - z) ^ 2) * side
	local level = math.floor(location.min + (location.max - location.min) * part + 0.5)
	for slope = 2.5, 5, 1.25 do -- в горах ровного места может не быть
		for out = 16, 48, 4 do
			for _, way in { out, -out } do
				local px, pz = x - (along - z) / long * way, z + (ahead - x) / long * way
				if clear(id, px, pz, slope) then
					wild(id, species, level, px, pz)
					return
				end
			end
		end
	end
	error(`{id}: у дороги нет места для {species}`)
end

-- По трое каждого вида вдоль всей дороги, то слева, то справа.
local function roadside(id: string, list: { string })
	for order = 1, 3 * #list do
		besideRoad(id, list[(order - 1) % #list + 1], 0.03 + 0.91 * order / (3 * #list), if order % 2 == 0 then 1 else -1)
	end
end

do -- площадь
	add(props, "Square", "Fountain", 0, 0)
	for index, species in Data.starters do
		local x, z = if index % 2 == 1 then -35 else 35, if index <= 2 then 15 else -15
		local tint = Data.families[Data.species[species].family].color
		add(props, "Square", "Altar", x, z, 0, 1, tint)
		local at = props[#props]
		table.insert(altars, { species = species, x = at.x, y = at.y + 0.75, z = at.z, yaw = if x < 0 then -math.pi / 2 else math.pi / 2 })
	end
	add(props, "Square", "Mentor", 9, 13, math.pi - 0.35)
	Layout.mentor = props[#props]
	-- лавка и ёлка стоят между алтарями, чтобы от места появления были видны все четыре
	add(props, "Square", "Stall", -39, 0, -math.pi / 2)
	Layout.stall = props[#props]
	add(props, "Square", "FestiveTree", 39, 0, 0.8, 1.2)
	props[#props].event = "Winter"
	Layout.guest = { x = 32, y = Land.height(32, 2), z = 2, yaw = math.pi - 0.95 } -- существо идущего праздника
	add(props, "Square", "TrialTower", 25, -78, math.pi - 0.31, 1.6)
	Layout.tower = props[#props]
	add(props, "Square", "SkyGate", 27, 32, 1.33, 1.25)
	Layout.board = props[#props] -- в арке доска лучших призывателей
	add(props, "Square", "FireGate", -25, -78, math.pi + 0.31, 1.1)
	Layout.lair = { x = -21, y = Land.height(-21, -65), z = -65, yaw = math.pi + 0.31 } -- сюда выходит босс
	portal("Square", 0, -64, 0, Data.locations[1].id, "7CFF8A")
	for index = 2, math.max(3, #Data.locations) do
		local angle = (if index % 2 == 0 then -1 else 1) * (0.62 * (index // 2))
		local location = Data.locations[index]
		portal("Square", math.sin(angle) * 64, -math.cos(angle) * 64, -angle, location and location.id, location and location.tint or "8A8F9C")
	end
	for _, side in { -1, 1 } do
		add(props, "Square", "Banner", side * 12, -58)
		add(props, "Square", "Lamp", side * 9, 34, if side < 0 then 0 else math.pi)
		add(props, "Square", "Lamp", side * 16, -24, if side < 0 then 0 else math.pi)
		for index, z in { 40, 0, -40 } do
			add(props, "Square", "Column", side * 47, z)
			local kind = if (index + side) % 2 == 0 then "HouseBlue" else "HouseRed"
			add(props, "Square", kind, side * (72 - 9 * math.abs(z) / 40), z * 1.02 + 6, side * (math.pi / 2 + 0.25 * z / 40), 1.25)
		end
	end
	add(props, "Square", "Cart", -46, 27, 0.7)
	add(props, "Square", "Cart", 50, -22, 2.4)
	add(props, "Square", "Ruin", 30, 60, 0.4)
	add(props, "Square", "Ruin", -26, 66, 2)
	scatter(props, "Square", randomizer(11), 26, 9, { "Oak", "Pine", "Oak", "Rocks" }, function(x, z)
		return x * x + z * z > 84 * 84 and (x - 25) ^ 2 + (z + 78) ^ 2 > 17 * 17
	end)
end

do -- Зелёные холмы
	local id, random = "GreenHills", randomizer(29)
	local spots = Land.islands[id].spots
	local camp, glade, grove, hill, outpost = table.unpack(spots)
	portal(id, 0, 186, math.pi, "Square", "7CFF8A")
	ring(props, id, "Tent", camp[1], camp[2], 15, 4, 0.4)
	add(props, id, "Campfire", camp[1], camp[2])
	add(props, id, "Cart", camp[1] - 9, camp[2] - 4, 1)
	ring(props, id, "Tent", outpost[1], outpost[2], 13, 2, 1.2)
	add(props, id, "Campfire", outpost[1], outpost[2])
	ring(props, id, "RuneStone", glade[1], glade[2], 19, 6, 0.3)
	ring(props, id, "Mushrooms", glade[1], glade[2], 10, 7, 0, 1.6)
	ring(props, id, "DeadTree", grove[1], grove[2], 21, 7, 0.2, 1.15)
	add(props, id, "Crag", grove[1] + 4, grove[2] - 9, 0.5, 1.3)
	ring(props, id, "Ruin", hill[1], hill[2], 13, 4, 0.6)
	local arena = Land.islands[id].arena
	for index = 1, 9 do -- проход со стороны дороги свободен
		local angle = 0.62 + (index - 1) * (2 * math.pi - 1.24) / 8
		add(props, id, "RuneStone", arena[1] + math.sin(angle) * 34, arena[2] + math.cos(angle) * 34, angle, 1.5)
	end
	for part = 0.06, 0.94, 0.11 do
		local x, z = Land.pathAt(id, part)
		add(props, id, "Lamp", x + 7.5, z, math.pi)
	end
	local function free(x, z)
		return not near(x, z, spots) and not near(x, z, { arena }) and (x ^ 2 + (z - 186) ^ 2 > 400)
	end
	scatter(props, id, random, 26, 11, { "Rocks", "Crag", "Rocks", "Ruin" }, free)
	scatter(props, id, random, 150, 8, { "Oak", "Pine", "Oak" }, free)

	wild(id, "GoblinRaider", 1, camp[1] - 6, camp[2] + 7)
	wild(id, "GoblinRaider", 1, 6, 128)
	wild(id, "GoblinRaider", 2, camp[1] + 7, camp[2] + 4)
	wild(id, "GoblinRaider", 3, camp[1] + 1, camp[2] - 8)
	wild(id, "ForestSpirit", 2, -34, 92)
	wild(id, "ForestSpirit", 3, glade[1] + 3, glade[2] + 5)
	wild(id, "ForestSpirit", 4, glade[1] - 6, glade[2] - 3)
	wild(id, "ForestSpirit", 6, -62, 10)
	wild(id, "ShadowPanther", 5, 34, -26)
	wild(id, "ShadowPanther", 6, grove[1] - 9, grove[2] + 6)
	wild(id, "ShadowPanther", 7, grove[1] + 8, grove[2] + 5)
	wild(id, "GoblinRaider", 7, outpost[1] - 5, outpost[2] + 6)
	wild(id, "GoblinRaider", 8, outpost[1] + 6, outpost[2] - 3)
	wild(id, "ForestSpirit", 9, 44, -108)
	wild(id, "CelestialStag", 8, hill[1], hill[2], { rare = true })
	roadside(id, { "Owlbear", "KoboldMiner", "RiverDrake", "RuneRhino" })
	wild(id, "Sabertooth", 9, 110, -15, { rare = true })
	wild(id, "MossBoar", 10, arena[1], arena[2] - 6, { guardian = true })
end

do -- Старый лес
	local id, random = "OldForest", randomizer(53)
	local island = Land.islands[id]
	local spots, arena = island.spots, island.arena
	local bog, court, grove, circle, camp = table.unpack(spots)
	portal(id, 0, 188, math.pi, "Square", "B98CFF")
	for _, part in { 0.09, 0.27, 0.62, 0.9 } do -- арки из корней стоят поперёк дороги
		local x, z = Land.pathAt(id, part)
		local ax, az = Land.pathAt(id, part + 0.02)
		add(props, id, "RootArch", x, z, math.atan2(ax - x, az - z), 1.6)
	end
	add(props, id, "Hut", bog[1] - 4, bog[2] - 14, 2.6, 1.1)
	add(props, id, "Hut", bog[1] - 20, bog[2] + 14, 1.7)
	add(props, id, "Hut", bog[1] + 14, bog[2] + 22, 0.2, 0.9)
	ring(props, id, "GlowCap", bog[1], bog[2], 34, 6, 0.5, 0.9)
	for _ = 1, 60 do
		local angle, r = random(0, 6.28), random(6, 46)
		local x, z = bog[1] + math.cos(angle) * r, bog[2] + math.sin(angle) * r
		local height = Land.height(island.x + x, island.z + z)
		if height > -3.4 and height < 0.8 then
			add(props, id, "Reeds", x, z, angle, random(1, 1.6))
		end
	end
	add(props, id, "Pavilion", court[1], court[2], 0.4, 1.35)
	ring(props, id, "Column", court[1], court[2], 21, 5, 0.3, 0.8)
	ring(props, id, "Elder", grove[1], grove[2], 27, 4, 0.7, 1)
	ring(props, id, "Totem", grove[1], grove[2], 11, 3, 0)
	ring(props, id, "GlowCap", circle[1], circle[2], 14, 8, 0, 1.1)
	ring(props, id, "Mushrooms", circle[1], circle[2], 7, 9, 0.2, 1.4)
	ring(props, id, "Tent", camp[1], camp[2], 12, 2, 0.4)
	add(props, id, "Campfire", camp[1], camp[2])
	add(props, id, "Cart", camp[1] - 7, camp[2] - 7, 1.2)
	for index = 1, 9 do
		local angle = 0.62 + (index - 1) * (2 * math.pi - 1.24) / 8
		local kind = if index % 2 == 0 then "RuneStone" else "Totem"
		add(props, id, kind, arena[1] + math.sin(angle) * 35, arena[2] + math.cos(angle) * 35, angle, 1.45)
	end
	add(props, id, "Elder", arena[1], arena[2] - 46, 0, 1.35)
	for part = 0.05, 0.95, 0.1 do
		local x, z = Land.pathAt(id, part)
		add(props, id, "GlowCap", x + 9, z, part * 40, 0.55)
	end
	local function free(x, z)
		return not near(x, z, spots) and not near(x, z, { arena }) and (x ^ 2 + (z - 188) ^ 2 > 500)
	end
	scatter(props, id, random, 32, 18, { "Elder" }, free)
	scatter(props, id, random, 60, 10, { "GlowCap", "DeadTree", "Rocks", "Crag", "DeadTree" }, free)
	scatter(props, id, random, 150, 8, { "Oak", "Pine", "Pine" }, free)

	wild(id, "SwampShaman", 10, -46, 122)
	wild(id, "SwampShaman", 11, bog[1] + 24, bog[2] + 4)
	wild(id, "SwampShaman", 13, bog[1] + 4, bog[2] + 8)
	wild(id, "SwampShaman", 15, bog[1] - 16, bog[2] - 6)
	wild(id, "ElfRanger", 11, camp[1] - 5, camp[2] + 6)
	wild(id, "ElfRanger", 12, camp[1] + 7, camp[2] - 5)
	wild(id, "ElfRanger", 14, court[1] - 13, court[2] + 6)
	wild(id, "ElfRanger", 16, court[1] + 8, court[2] - 13)
	wild(id, "ElfRanger", 21, 34, -62)
	wild(id, "Treant", 13, 2, 62)
	wild(id, "Treant", 17, grove[1] + 6, grove[2] + 12)
	wild(id, "Treant", 19, grove[1] - 8, grove[2] - 12)
	wild(id, "Treant", 22, -58, -118)
	wild(id, "SwampShaman", 20, -30, -70)
	wild(id, "FairyGuard", 20, circle[1], circle[2], { rare = true })
	roadside(id, { "Werewolf", "RavenPriest", "Basilisk", "Hydra" })
	wild(id, "Kitsune", 22, -165, -65, { rare = true })
	wild(id, "Leshy", 25, arena[1], arena[2] - 6, { guardian = true })
end

do -- Забытые руины
	local id, random = "Ruins", randomizer(71)
	local spots, arena = Land.islands[id].spots, Land.islands[id].arena
	local necropolis, oasis, garden, watch, dig = table.unpack(spots)
	portal(id, 0, 194, math.pi, "Square", "FFC46B")
	for _, part in { 0.1, 0.4, 0.93 } do
		local x, z = Land.pathAt(id, part)
		local ax, az = Land.pathAt(id, part + 0.02)
		add(props, id, "Gate", x, z, math.atan2(ax - x, az - z), 1.6)
	end
	for part = 0.12, 0.9, 0.13 do
		local x, z = Land.pathAt(id, part)
		add(props, id, "Brazier", x + 10, z)
		add(props, id, if part < 0.5 then "Column" else "Ruin", x - 10, z, part * 30, 1.1)
	end
	add(props, id, "Temple", necropolis[1] - 14, necropolis[2] + 2, -math.pi / 2 - 0.3, 1.1) -- вход к дороге
	ring(props, id, "Urns", necropolis[1] + 14, necropolis[2] - 4, 15, 5, 0.4, 1.2)
	add(props, id, "Obelisk", necropolis[1] + 10, necropolis[2] + 24, 0.3, 1.2)
	add(props, id, "Obelisk", necropolis[1] - 4, necropolis[2] - 26, 0.3, 1.2)
	for _ = 1, 16 do
		local angle, r = random(0, 6.28), random(23, 33)
		add(props, id, "Palm", oasis[1] + math.cos(angle) * r, oasis[2] + math.sin(angle) * r, angle, random(0.8, 1.35))
	end
	for index = 1, 26 do
		local r = random(19, 22)
		add(props, id, "Reeds", oasis[1] + math.cos(index) * r, oasis[2] + math.sin(index) * r, index, random(1, 1.5))
	end
	ring(props, id, "Column", garden[1], garden[2], 20, 6, 0.2, 1.1)
	ring(props, id, "Ruin", garden[1], garden[2], 11, 3, 0.9, 1.2)
	add(props, id, "Statue", watch[1] - 13, watch[2] - 4, 0.9, 1.1)
	add(props, id, "Statue", watch[1] + 13, watch[2] - 4, -0.9, 1.1)
	add(props, id, "Obelisk", watch[1], watch[2] - 18, 0, 1.3)
	add(props, id, "GiantBones", dig[1] - 4, dig[2] + 2, 0.8, 1.5)
	add(props, id, "Tent", dig[1] + 16, dig[2] - 12, 0.6)
	add(props, id, "Campfire", dig[1] + 11, dig[2] - 4)
	add(props, id, "Cart", dig[1] + 17, dig[2] + 5, 2)
	for index = 1, 9 do
		local angle = 0.62 + (index - 1) * (2 * math.pi - 1.24) / 8
		local kind = if index % 2 == 0 then "Obelisk" elseif index % 4 == 1 then "Column" else "Ruin"
		add(props, id, kind, arena[1] + math.sin(angle) * 36, arena[2] + math.cos(angle) * 36, angle, 1.35)
	end
	add(props, id, "GiantBones", arena[1] - 4, arena[2] - 50, 1.2, 2)
	local function free(x, z)
		return not near(x, z, spots) and not near(x, z, { arena }) and (x ^ 2 + (z - 194) ^ 2 > 500)
	end
	scatter(props, id, random, 60, 11, { "SandRocks", "SandCrag", "Ruin", "SandRocks", "Column" }, free)
	scatter(props, id, random, 90, 9, { "Cactus", "Palm", "Cactus", "SandRocks", "Palm" }, free)

	wild(id, "SkeletonGuard", 25, -30, 112)
	wild(id, "SkeletonGuard", 27, necropolis[1] + 14, necropolis[2] - 2)
	wild(id, "SkeletonGuard", 30, necropolis[1] + 18, necropolis[2] + 14)
	wild(id, "SkeletonGuard", 33, necropolis[1] + 6, necropolis[2] - 16)
	wild(id, "Djinn", 26, dig[1] + 6, dig[2] - 12)
	wild(id, "Djinn", 31, oasis[1] - 26, oasis[2] + 12)
	wild(id, "Djinn", 34, oasis[1] + 4, oasis[2] - 27)
	wild(id, "Djinn", 41, 58, -146)
	wild(id, "Gargoyle", 29, 26, 64)
	wild(id, "Gargoyle", 35, garden[1] + 6, garden[2] + 4)
	wild(id, "Gargoyle", 38, garden[1] - 8, garden[2] - 7)
	wild(id, "Gargoyle", 42, -68, -132)
	wild(id, "SkeletonGuard", 40, 34, -52)
	wild(id, "Sphinx", 38, watch[1], watch[2], { rare = true })
	roadside(id, { "AnubisGuard", "Lich", "Manticore", "AbyssGuardian" })
	wild(id, "Qilin", 40, 90, -80, { rare = true })
	wild(id, "BoneDragon", 45, arena[1], arena[2] - 8, { guardian = true })
end

do -- Огненные горы
	local id, random = "FireMountains", randomizer(97)
	local spots, arena = Land.islands[id].spots, Land.islands[id].arena
	local maze, lake, graves, nest, forge = table.unpack(spots)
	portal(id, 0, 198, math.pi, "Square", "FF6A3C")
	for _, part in { 0.1, 0.48, 0.92 } do
		local x, z = Land.pathAt(id, part)
		local ax, az = Land.pathAt(id, part + 0.02)
		add(props, id, "FireGate", x, z, math.atan2(ax - x, az - z), 1.25)
	end
	for part = 0.12, 0.88, 0.09 do
		local x, z = Land.pathAt(id, part)
		add(props, id, "SkullPike", x + 9.5, z, part * 20, 1.1)
		add(props, id, if part < 0.5 then "Basalt" else "LavaRocks", x - 11, z, part * 30, 1.1)
	end
	-- лабиринт: два кольца стен с проходами
	for index = 1, 12 do
		if index % 4 ~= 0 then
			local angle = index * math.pi / 6
			add(props, id, "MazeWall", maze[1] + math.sin(angle) * 23, maze[2] + math.cos(angle) * 23, angle, 1.25)
		end
	end
	for index = 1, 6 do
		if index % 3 ~= 1 then
			local angle = index * math.pi / 3 + 0.5
			add(props, id, "MazeWall", maze[1] + math.sin(angle) * 12, maze[2] + math.cos(angle) * 12, angle, 1.1)
		end
	end
	ring(props, id, "FireCrystal", lake[1], lake[2], 27, 7, 0.5, 1.6)
	ring(props, id, "Basalt", lake[1], lake[2], 31, 6, 0.1, 1.3)
	add(props, id, "GiantBones", graves[1] - 6, graves[2] - 6, 0.9, 1.4)
	ring(props, id, "SkullPike", graves[1], graves[2], 21, 9, 0.2, 1.3)
	add(props, id, "CharTree", graves[1] + 13, graves[2] - 10, 1, 1.4)
	add(props, id, "Nest", nest[1], nest[2] - 6, 0, 1.7)
	ring(props, id, "FireCrystal", nest[1], nest[2] - 6, 13, 6, 0.3, 1.3)
	add(props, id, "Forge", forge[1] - 2, forge[2] - 4, math.pi / 2, 1.3)
	add(props, id, "Cart", forge[1] - 4, forge[2] + 10, 1.2)
	add(props, id, "Brazier", forge[1] - 11, forge[2] + 4)
	add(props, id, "Throne", arena[1], arena[2] - 34, math.pi, 1.7)
	for index = 1, 8 do
		local angle = 0.62 + (index - 1) * (2 * math.pi - 1.24) / 7
		if math.abs(angle - math.pi) > 0.5 then
			local kind = if index % 2 == 0 then "SkullPike" else "LavaCrag"
			add(props, id, kind, arena[1] + math.sin(angle) * 37, arena[2] + math.cos(angle) * 37, angle, 1.5)
		end
	end
	add(props, id, "Brazier", arena[1] - 14, arena[2] - 30, 0, 1.5)
	add(props, id, "Brazier", arena[1] + 14, arena[2] - 30, 0, 1.5)
	local island = Land.islands[id]
	local function free(x, z)
		return not near(x, z, spots)
			and not near(x, z, { arena })
			and (x ^ 2 + (z - 198) ^ 2 > 500)
			and Land.height(island.x + x, island.z + z) < 34 -- на вулкане чисто
			and not Land.burns(id, island.x + x, island.z + z)
	end
	scatter(props, id, random, 70, 11, { "LavaRocks", "LavaCrag", "Basalt", "LavaRocks", "Basalt" }, free)
	scatter(props, id, random, 70, 9, { "CharTree", "FireCrystal", "CharTree", "CharTree", "LavaRocks" }, free)

	wild(id, "Minotaur", 45, 24, 126)
	wild(id, "Minotaur", 48, maze[1], maze[2])
	wild(id, "Minotaur", 53, maze[1] - 17, maze[2] - 4)
	wild(id, "Minotaur", 58, forge[1] - 14, forge[2] + 14)
	wild(id, "Salamander", 46, -66, 132)
	wild(id, "Salamander", 50, lake[1] + 31, lake[2] + 14)
	wild(id, "Salamander", 54, lake[1] + 27, lake[2] - 20)
	wild(id, "Salamander", 60, -58, -34)
	wild(id, "Salamander", 66, 44, -136)
	wild(id, "Cerberus", 52, -134, -28)
	wild(id, "Cerberus", 57, graves[1] + 8, graves[2] + 6)
	wild(id, "Cerberus", 61, graves[1] + 14, graves[2] + 16)
	wild(id, "Cerberus", 67, -74, -146)
	wild(id, "Minotaur", 64, -40, -96)
	wild(id, "Phoenix", 62, nest[1], nest[2] + 8, { rare = true })
	roadside(id, { "OrcWarlord", "OniWarlord", "Behemoth", "Nightmare" })
	wild(id, "Wyvern", 66, 150, -90, { rare = true })
	wild(id, "FlameLord", 70, arena[1], arena[2] - 6, { guardian = true })
end

for index = 1, 8 do -- колонны храма
	local angle = (index - 0.5) * math.pi / 4
	table.insert(Layout.solid.SkyTemple, { 1.8, 8, 1.8, math.cos(angle) * 6.2, 5, math.sin(angle) * 6.2, true })
end

do -- Небесный предел
	local id, random = "SkyLimit", randomizer(113)
	local island = Land.islands[id]
	local spots, arena = island.spots, island.arena
	local cliffs, camp, temple, moon, watch = table.unpack(spots)
	portal(id, 0, 200, math.pi, "Square", "7FD4FF")
	for _, part in { 0.1, 0.5, 0.93 } do
		local x, z = Land.pathAt(id, part)
		local ax, az = Land.pathAt(id, part + 0.02)
		add(props, id, "SkyGate", x, z, math.atan2(ax - x, az - z), 1.5)
	end
	for part = 0.11, 0.9, 0.09 do
		local x, z = Land.pathAt(id, part)
		add(props, id, "SkyColumn", x + 9.5, z, 0, 1.05)
	end
	ring(props, id, "Nest", cliffs[1], cliffs[2], 19, 3, 0.5, 1.1)
	ring(props, id, "SkyCrystal", cliffs[1], cliffs[2], 10, 4, 0, 1.4)
	add(props, id, "SkyBell", cliffs[1], cliffs[2] - 28, 0.4, 1.3)
	ring(props, id, "IceCrag", camp[1], camp[2], 27, 8, 0.25, 1.35)
	add(props, id, "Campfire", camp[1], camp[2], 0, 1.4)
	add(props, id, "GiantBones", camp[1] + 9, camp[2] - 12, 0.7, 1.1)
	ring(props, id, "Tent", camp[1], camp[2], 17, 2, 1.9, 1.6)
	add(props, id, "SkyTemple", temple[1], temple[2] - 4, math.pi / 8, 1.45)
	ring(props, id, "CloudTree", temple[1], temple[2] - 4, 25, 4, 0.8, 0.9)
	ring(props, id, "SkyCrystal", moon[1], moon[2], 19, 9, 0.2, 1.7)
	ring(props, id, "CloudTree", moon[1], moon[2], 29, 6, 0.5, 1.1)
	ring(props, id, "WingStatue", watch[1], watch[2], 22, 4, 0.4, 1.3)
	add(props, id, "SkyBell", watch[1], watch[2] - 4, 0, 1.1)
	add(props, id, "Astrolabe", arena[1], arena[2] - 37, 0, 1.9)
	for index = 1, 8 do
		local angle = 0.62 + (index - 1) * (2 * math.pi - 1.24) / 7
		if math.abs(angle - math.pi) > 0.5 then
			local kind = if index % 2 == 0 then "WingStatue" else "SkyColumn"
			add(props, id, kind, arena[1] + math.sin(angle) * 38, arena[2] + math.cos(angle) * 38, angle, 1.5)
		end
	end
	local function free(x, z)
		return not near(x, z, spots) and not near(x, z, { arena }) and (x ^ 2 + (z - 200) ^ 2 > 500)
	end
	scatter(props, id, random, 90, 11, { "CloudTree", "CloudTree", "Rocks", "Pine", "CloudTree" }, free)
	scatter(props, id, random, 45, 10, { "SkyColumn", "IceRocks", "SkyCrystal", "Ruin" }, free)
	-- облака у берега и в небе, парящие островки
	local function above(kind, angle, r, y, scale)
		add(props, id, kind, math.cos(angle) * r, math.sin(angle) * r, random(0, 6.28), scale)
		props[#props].y = y
	end
	for index = 1, 34 do
		above("Cloud", index * 0.1848 + random(-0.08, 0.08), random(300, 345), random(-4, 0), random(4, 7))
	end
	for index = 1, 26 do
		above("Cloud", index * 0.2417, random(370, 540), random(-3, 6), random(6, 11))
	end
	for index = 1, 12 do
		above("Cloud", index * 0.5236, random(120, 420), random(110, 160), random(5, 9))
	end
	for index = 1, 11 do
		above("FloatRock", index * 0.5712, random(290, 420), random(24, 86), random(2, 5))
	end

	wild(id, "Harpy", 70, 46, 140)
	wild(id, "Harpy", 73, cliffs[1] + 4, cliffs[2] - 6)
	wild(id, "Harpy", 77, cliffs[1] - 7, cliffs[2] + 4)
	wild(id, "Harpy", 84, -34, 40)
	wild(id, "Harpy", 92, -66, -106)
	wild(id, "FrostGiant", 72, 104, 52)
	wild(id, "FrostGiant", 76, camp[1] - 10, camp[2] + 8)
	wild(id, "FrostGiant", 82, camp[1] + 12, camp[2] + 6)
	wild(id, "FrostGiant", 88, camp[1] - 6, camp[2] - 14)
	wild(id, "WingedGuard", 75, temple[1] - 22, temple[2] + 10)
	wild(id, "WingedGuard", 80, 22, -8)
	wild(id, "WingedGuard", 86, watch[1] - 10, watch[2] + 9)
	wild(id, "WingedGuard", 90, watch[1] + 10, watch[2] + 7)
	wild(id, "WingedGuard", 96, 34, -108)
	wild(id, "MoonUnicorn", 90, moon[1], moon[2], { rare = true })
	roadside(id, { "Thunderbird", "FrostBear", "DeathKnight", "DragonTurtle" })
	wild(id, "StormTitan", 96, 60, -65, { rare = true })
	wild(id, "SkyDragon", 100, arena[1], arena[2] - 6, { guardian = true })
end

return Layout
