-- Что где стоит. Сервер и клиент считают раскладку одинаково: сервер ставит преграды, клиент рисует.
-- Без Roblox API, поэтому раскладку проверяет тест.
local Data = require("./Data")
local Land = require("./Land")

local Layout = {}

-- Преграды: { ширина, высота, глубина, x, y, z, цилиндр }. Чего здесь нет, сквозь то можно пройти.
Layout.solid = {
	Oak = { { 2.2, 8, 2.2, 0, 4, 0, true } },
	Pine = { { 1.4, 8, 1.4, 0, 4, 0, true } },
	DeadTree = { { 2, 6, 2, 0, 3, 0, true } },
	Rocks = { { 4, 2.6, 3.2, 0, 1.2, 0 } },
	Crag = { { 5, 7, 4, 0, 3.4, 0 } },
	RuneStone = { { 2.4, 7.6, 1.4, 0, 3.7, 0 } },
	Tent = { { 5, 4.6, 5, 0, 2.2, 0.4 } },
	Campfire = { { 3, 1, 3, 0, 0.4, 0, true } },
	Altar = { { 8, 1.6, 8, 0, 0.8, 0, true } },
	Portal = { { 2, 7, 2.8, -5.9, 3.5, 0 }, { 2, 7, 2.8, 5.9, 3.5, 0 }, { 9.6, 1.2, 3.6, 0, 0.3, 0 }, { 11, 2, 2, 0, 12.6, 0 } },
	Lamp = { { 1, 6, 1, 0, 3, 0, true } },
	Column = { { 2.4, 9.6, 2.4, 0, 4.8, 0, true } },
	Ruin = { { 2.4, 5, 2.4, 0, 2.4, 0, true } },
	HouseBlue = { { 9.4, 10, 7.8, 0, 4.6, 0 } },
	HouseRed = { { 9.4, 10, 7.8, 0, 4.6, 0 } },
	Banner = { { 1, 10, 1, 0, 5, 0, true } },
	Fountain = { { 12.4, 1.8, 12.4, 0, 0.6, 0, true }, { 3, 9, 3, 0, 5, 0, true } },
	Cart = { { 3, 2.6, 4.6, 0, 1.3, 0 } },
	Mentor = { { 2, 5, 2, 0, 2.5, 0, true } },
}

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
		kind = kind,
		x = island.x + x,
		y = Land.height(island.x + x, island.z + z),
		z = island.z + z,
		yaw = yaw or 0,
		scale = scale or 1,
		tint = tint,
	})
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
			local reach = gap + (if other.kind == "Tent" or other.kind == "Portal" or string.find(other.kind, "House") then 7 else 0)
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

do -- площадь
	add(props, "Square", "Fountain", 0, 0)
	for index, species in Data.starters do
		local x, z = if index % 2 == 1 then -35 else 35, if index <= 2 then 15 else -15
		local tint = Data.families[Data.species[species].family].color
		add(props, "Square", "Altar", x, z, 0, 1, tint)
		local at = props[#props]
		table.insert(altars, { species = species, x = at.x, y = at.y + 1.6, z = at.z, yaw = if x < 0 then -math.pi / 2 else math.pi / 2 })
	end
	add(props, "Square", "Mentor", 9, 13, math.pi - 0.35)
	Layout.mentor = props[#props]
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
		return x * x + z * z > 84 * 84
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
	wild(id, "MossBoar", 10, arena[1], arena[2] - 6, { guardian = true })
end

return Layout
