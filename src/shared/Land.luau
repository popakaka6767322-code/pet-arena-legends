-- Рельеф островов: высота и материал в любой точке. Без Roblox API, чтобы карту можно было проверить тестом и картинкой.
local Land = {}

Land.water = -2
-- Большой остров из проб (trials/common/Isle.luau) ставит сюда свои функции: земля под мостом и вода выше моря.
Land.ground = nil :: ((number, number) -> number)?
Land.level = nil :: ((number, number) -> number)?

-- Острова стоят далеко друг от друга, игрок попадает на них через порталы.
-- path: дорога от портала к поляне хранителя, spots: где что стоит (от центра острова).
Land.islands = {
	Square = { x = 0, z = 0, radius = 120, arrival = { 0, 30 } },
	GreenHills = {
		x = 0,
		z = -700,
		radius = 250,
		path = { { 0, 180 }, { 26, 146 }, { -8, 105 }, { -52, 62 }, { -40, 8 }, { 18, -28 }, { 58, -72 }, { 30, -122 }, { 0, -160 } },
		arrival = { 0, 172 },
		arena = { 0, -176, 40, 24 }, -- x, z, радиус, высота
		-- лагерь гоблинов, поляна духов, тёмная роща, холм оленя, верхний лагерь
		spots = { { 72, 118, 26 }, { -98, 84, 26 }, { 112, -52, 28 }, { -122, -44, 20 }, { -46, -88, 22 } },
	},
	OldForest = {
		x = -780,
		z = -420,
		radius = 255,
		path = { { 0, 182 }, { -30, 150 }, { -62, 112 }, { -42, 66 }, { 18, 46 }, { 66, 8 }, { 52, -42 }, { -4, -66 }, { -46, -102 }, { -22, -142 }, { 0, -162 } },
		arrival = { 0, 172 },
		arena = { 0, -178, 42, 17 },
		-- болото шаманов, беседка эльфов, роща древней, круг фей, старый лагерь
		spots = { { -124, 76, 40 }, { 112, 56, 28 }, { -98, -36, 32 }, { 112, -76, 24 }, { 62, 126, 20 } },
	},
	Ruins = {
		x = 780,
		z = -420,
		radius = 265,
		path = { { 0, 190 }, { 8, 150 }, { 52, 118 }, { 70, 74 }, { 30, 36 }, { -34, 22 }, { -72, -16 }, { -52, -62 }, { 0, -90 }, { 0, -166 } },
		arrival = { 0, 180 },
		arena = { 0, -176, 46, 15 },
		-- некрополь, оазис, сад горгулий, дозор сфинкса, раскоп
		spots = { { -112, 88, 34 }, { 126, 6, 34 }, { -132, -74, 28 }, { 104, -112, 26 }, { -52, 134, 22 } },
	},
	FireMountains = {
		x = 0,
		z = 1300, -- дальше остальных: вместо воды вокруг лава
		radius = 270,
		top = 96, -- вулкан выше обычных холмов
		sea = "CrackedLava",
		path = { { 0, 194 }, { 8, 152 }, { -36, 122 }, { -88, 98 }, { -112, 44 }, { -84, -14 }, { -104, -66 }, { -62, -112 }, { -16, -130 }, { 0, -168 } },
		arrival = { 0, 184 },
		arena = { 0, -178, 46, 20 },
		-- лабиринт минотавров, лавовое озеро, кладбище цербера, гнездо феникса, кузница
		spots = { { 102, 122, 32 }, { -178, 52, 34 }, { -160, -92, 28 }, { 116, -132, 24 }, { -42, 72, 20 } },
	},
	SkyLimit = {
		x = -1500,
		z = 1300,
		radius = 275,
		top = 72,
		sea = "Snow", -- остров парит над морем облаков
		path = { { 0, 196 }, { -14, 156 }, { 34, 122 }, { 88, 92 }, { 78, 38 }, { 16, 20 }, { -56, 6 }, { -84, -46 }, { -44, -92 }, { 8, -118 }, { 0, -166 } },
		arrival = { 0, 186 },
		arena = { 0, -178, 48, 44 },
		-- скалы гарпий, стоянка великанов, круглый храм, лунный лёд, дозор стражей
		spots = { { -98, 98, 34 }, { 134, -28, 38 }, { 8, 72, 24 }, { -158, -58, 28 }, { 104, -122, 28 } },
	},
}

local function smooth(from: number, to: number, value: number): number
	local t = math.clamp((value - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Расстояние до дороги и пройденная доля пути.
local function alongPath(path, x: number, z: number): (number, number)
	local best, part = math.huge, 0
	for index = 1, #path - 1 do
		local ax, az = path[index][1], path[index][2]
		local dx, dz = path[index + 1][1] - ax, path[index + 1][2] - az
		local t = math.clamp(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
		local distance = math.sqrt((x - ax - dx * t) ^ 2 + (z - az - dz * t) ^ 2)
		if distance < best then
			best, part = distance, (index - 1 + t) / (#path - 1)
		end
	end
	return best, part
end

-- Плавная дорога через заданные точки.
local function curve(points)
	local result = {}
	for index = 1, #points - 1 do
		local a, b = points[math.max(1, index - 1)], points[index]
		local c, d = points[index + 1], points[math.min(#points, index + 2)]
		for step = 0, 4 do
			local t = step / 5
			local point = {}
			for axis = 1, 2 do
				local p0, p1, p2, p3 = a[axis], b[axis], c[axis], d[axis]
				point[axis] = 0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t ^ 2 + (3 * p1 - p0 - 3 * p2 + p3) * t ^ 3)
			end
			table.insert(result, point)
		end
	end
	table.insert(result, points[#points])
	return result
end
for _, island in Land.islands :: any do
	if island.path then
		island.path = curve(island.path)
	end
end

function Land.pathAt(id: string, part: number): (number, number)
	local path = Land.islands[id].path
	local at = math.clamp(part, 0, 1) * (#path - 1)
	local index = math.min(math.floor(at) + 1, #path - 1)
	local t = at - index + 1
	return path[index][1] + (path[index + 1][1] - path[index][1]) * t, path[index][2] + (path[index + 1][2] - path[index][2]) * t
end

local shapes = {}

function shapes.Square(x: number, z: number): (number, number)
	local r = math.sqrt(x * x + z * z)
	return 2 + 5 * smooth(84, 106, r) * (0.55 + math.noise(x / 26, z / 26, 5)), 99
end

function shapes.GreenHills(x: number, z: number): (number, number)
	local island = Land.islands.GreenHills
	local distance = alongPath(island.path, x, z)
	-- остров поднимается к поляне хранителя
	local rise = 5 + 19 * smooth(150, -165, z)
	local hills = 13 * math.noise(x / 74, z / 74, 1) + 5 * math.noise(x / 31, z / 31, 2)
	hills += 15 * math.exp(-((x + 122) ^ 2 + (z + 44) ^ 2) / 1500) -- высокий холм оленя
	hills -= 15 * math.exp(-((x - 128) ^ 2 + (z - 40) ^ 2) / 1100) -- озеро
	local keep = smooth(6, 34, distance)
	for _, spot in island.spots do -- поляны ровнее, но остаются на своей высоте
		keep *= 0.35 + 0.65 * smooth(spot[3] * 0.6, spot[3] * 1.5, math.sqrt((x - spot[1]) ^ 2 + (z - spot[2]) ^ 2))
	end
	local ax, az, ar, ah = table.unpack(island.arena)
	local arena = smooth(ar + 16, ar, math.sqrt((x - ax) ^ 2 + (z - az) ^ 2))
	local height = rise + hills * keep
	return height + (ah - height) * arena, distance
end

function shapes.OldForest(x: number, z: number): (number, number)
	local island = Land.islands.OldForest
	local distance = alongPath(island.path, x, z)
	local ground = 5 + 7 * smooth(150, -165, z)
	local hills = 9 * math.noise(x / 58, z / 58, 11) + 4 * math.noise(x / 22, z / 22, 12)
	local keep = smooth(5, 30, distance)
	for _, spot in island.spots do
		keep *= 0.25 + 0.75 * smooth(spot[3] * 0.6, spot[3] * 1.5, math.sqrt((x - spot[1]) ^ 2 + (z - spot[2]) ^ 2))
	end
	local height = ground + hills * keep
	-- болото: кочки и лужи
	local bog = island.spots[1]
	local wet = smooth(bog[3] * 1.5, bog[3] * 0.8, math.sqrt((x - bog[1]) ^ 2 + (z - bog[2]) ^ 2)) * smooth(4, 14, distance)
	height += (5.5 * math.noise(x / 15, z / 15, 13) - 0.6 - height) * wet
	local ax, az, ar, ah = table.unpack(island.arena)
	local arena = smooth(ar + 16, ar, math.sqrt((x - ax) ^ 2 + (z - az) ^ 2))
	return height + (ah - height) * arena, distance
end

function shapes.Ruins(x: number, z: number): (number, number)
	local island = Land.islands.Ruins
	local distance = alongPath(island.path, x, z)
	local ground = 5 + 6 * smooth(150, -165, z)
	local dunes = 5 * math.noise(x / 64, z / 40, 21) + 2.5 * math.abs(math.noise(x / 26, z / 26, 22))
	local rocks = 14 * smooth(0.12, 0.22, math.noise(x / 66, z / 66, 23)) -- плоские скалы с крутыми боками
	local keep = 1
	for _, spot in island.spots do
		keep *= smooth(spot[3] * 0.8, spot[3] * 1.5, math.sqrt((x - spot[1]) ^ 2 + (z - spot[2]) ^ 2))
	end
	local height = ground + (dunes * (0.3 + 0.7 * keep) + rocks * keep) * smooth(6, 30, distance)
	local oasis = island.spots[2]
	local pool = math.sqrt((x - oasis[1]) ^ 2 + (z - oasis[2]) ^ 2) + 4 * math.noise(x / 9, z / 9, 24)
	height += (-5 - height) * smooth(22, 9, pool)
	local ax, az, ar, ah = table.unpack(island.arena)
	local arena = smooth(ar + 16, ar, math.sqrt((x - ax) ^ 2 + (z - az) ^ 2))
	return height + (ah - height) * arena, distance
end

local VOLCANO = { 62, 0, 104, 76 } -- x, z, радиус, высота

-- Вулкан: насколько близко к вершине (0: подножие, 1: край кратера) и бежит ли здесь поток лавы.
local function volcano(x: number, z: number): (number, boolean)
	local dx, dz = x - VOLCANO[1], z - VOLCANO[2]
	local r = math.sqrt(dx * dx + dz * dz)
	local angle = math.atan2(dz, dx) + 0.35 * math.noise(r / 24, 5, 31)
	local stream = math.abs((angle / (2 * math.pi) * 5 + 0.2) % 1 - 0.5) * 2 * math.pi / 5 * r
	return math.clamp(1 - (r - 15) / (VOLCANO[3] - 15), 0, 2), r < 13 or (stream < 3.4 and r < VOLCANO[3] * 0.8)
end

function shapes.FireMountains(x: number, z: number): (number, number)
	local island = Land.islands.FireMountains
	local distance = alongPath(island.path, x, z)
	local ground = 6 + 8 * smooth(150, -165, z)
	local ridges = 16 * smooth(0.05, 0.3, math.noise(x / 60, z / 60, 32)) + 5 * math.noise(x / 24, z / 24, 33)
	local keep = 1
	for _, spot in island.spots do
		keep *= smooth(spot[3] * 0.8, spot[3] * 1.5, math.sqrt((x - spot[1]) ^ 2 + (z - spot[2]) ^ 2))
	end
	local up, flows = volcano(x, z)
	local rough = keep * smooth(6, 30, distance)
	local height = ground + ridges * rough * (1 - math.min(up * 3, 1))
	local cone = VOLCANO[4] * math.min(up, 1) ^ 1.7 * (1 + 0.16 * math.noise(x / 13, z / 13, 34))
	if up > 1 then
		cone -= 60 * (up - 1) -- кратер
	end
	height += cone * smooth(5, 26, distance) * keep - (if flows and up > 0 then 1.5 else 0)
	local lake = island.spots[2]
	local pool = math.sqrt((x - lake[1]) ^ 2 + (z - lake[2]) ^ 2) + 5 * math.noise(x / 9, z / 9, 35)
	height += (-6 - height) * smooth(25, 13, pool)
	local ax, az, ar, ah = table.unpack(island.arena)
	local arena = smooth(ar + 16, ar, math.sqrt((x - ax) ^ 2 + (z - az) ^ 2))
	return height + (ah - height) * arena, distance
end

function shapes.SkyLimit(x: number, z: number): (number, number)
	local island = Land.islands.SkyLimit
	local distance = alongPath(island.path, x, z)
	local ground = 15 + 25 * smooth(150, -165, z)
	local keep = 1
	for _, spot in island.spots do
		keep *= smooth(spot[3] * 0.8, spot[3] * 1.5, math.sqrt((x - spot[1]) ^ 2 + (z - spot[2]) ^ 2))
	end
	-- белые уступы: плоские сверху, с отвесными боками
	local steps = 13 * smooth(0.06, 0.14, math.noise(x / 62, z / 62, 41)) + 11 * smooth(0.26, 0.33, math.noise(x / 62, z / 62, 41))
	local height = ground + (steps * keep + 4 * math.noise(x / 48, z / 48, 42) * (0.3 + 0.7 * keep)) * smooth(7, 26, distance)
	local ax, az, ar, ah = table.unpack(island.arena)
	local arena = smooth(ar + 16, ar, math.sqrt((x - ax) ^ 2 + (z - az) ^ 2))
	return height + (ah - height) * arena, distance
end

-- Высота, расстояние до дороги, насколько далеко от берега (1: середина, 0: край) и остров.
function Land.at(x: number, z: number): (number, number, number, string?)
	for id, island in Land.islands do
		local dx, dz = x - island.x, z - island.z
		local r = math.max(math.sqrt(dx * dx + dz * dz), 0.001)
		if r < island.radius * 1.3 then
			local wobble = 1 + 0.22 * math.noise(dx / r * 1.6 + 3, dz / r * 1.6, island.radius)
			local inside = smooth(1.02, 0.8, r / (island.radius * wobble))
			local land, path = shapes[id](dx, dz)
			return -20 + (20 + land) * inside, path, inside, id
		end
	end
	return -20, 99, 0, nil
end

function Land.height(x: number, z: number): number
	return (Land.at(x, z))
end

function Land.material(x: number, z: number): string
	local height, path, inside, id = Land.at(x, z)
	if id == "Square" and math.sqrt(x * x + z * z) < 54 + 2 * math.noise(x / 6, z / 6, 4) then
		return "Cobblestone"
	elseif height < 0.4 or inside < 0.86 then
		return if id == "OldForest" then "Mud" elseif id == "FireMountains" then "Basalt" elseif id == "SkyLimit" then "Limestone" else "Sand"
	end
	if id == "Ruins" then
		local oasis = Land.islands.Ruins.spots[2]
		local reach = math.sqrt((x - 780 - oasis[1]) ^ 2 + (z + 420 - oasis[2]) ^ 2) + 5 * math.noise(x / 9, z / 9, 8)
		if reach < 36 then
			return if reach < 29 then "LeafyGrass" else "Grass"
		elseif path < 5 + 2 * math.noise(x / 9, z / 9, 7) then
			return "Limestone"
		end
	end
	local slope = math.max(math.abs(Land.height(x + 3, z) - height), math.abs(Land.height(x, z + 3) - height)) / 3
	if id == "FireMountains" then
		local island = Land.islands.FireMountains
		local up, flows = volcano(x - island.x, z - island.z)
		if flows and up > 0 and path > 14 then
			return "CrackedLava"
		elseif path < 5 + 2 * math.noise(x / 9, z / 9, 7) then
			return "Asphalt"
		end
		return if slope > 0.8 or math.noise(x / 34, z / 34, 9) > 0.12 then "Basalt" else "Slate"
	end
	if id == "SkyLimit" then
		local island = Land.islands.SkyLimit
		local function reach(spot)
			return math.sqrt((x - island.x - spot[1]) ^ 2 + (z - island.z - spot[2]) ^ 2) + 7 * math.noise(x / 11, z / 11, 43)
		end
		if reach(island.spots[4]) < 17 then
			return "Ice"
		elseif slope > 0.95 then
			return "Limestone"
		elseif path < 5 + 2 * math.noise(x / 9, z / 9, 7) then
			return "Pavement"
		elseif reach(island.spots[2]) < 52 then
			return "Snow"
		end
	end
	if slope > 0.95 then
		return if id == "Ruins" then "Sandstone" else "Rock"
	elseif path < 5 + 2 * math.noise(x / 9, z / 9, 7) then
		return "Ground"
	end
	if id == "Ruins" then
		return "Sand"
	end
	return if math.noise(x / 40, z / 40, 9) > (if id == "OldForest" then -0.35 else 0.18) then "LeafyGrass" else "Grass"
end

-- Где стоять нельзя: лава обжигает, а сквозь облака вокруг Небесного предела проваливаешься.
function Land.burns(id: string, x: number, z: number): boolean
	return Land.islands[id].sea ~= nil and (Land.height(x, z) < Land.water or Land.material(x, z) == "CrackedLava")
end

return Land
