-- Арена, где бьются двое питомцев: скала в море на закате. Форма земли и что где стоит.
-- Без Roblox API, как Isle.luau и Plaza.luau: на ней же играет робот из tests/. Бойцы выходят с юга (+z) и с севера.
local Ring = {}

Ring.id = "Arena"
Ring.X, Ring.Z = -760, 500 -- видна с площади сквозь портал боёв. Море вокруг острова охоты кончается на x = -600
local REACH = 128 -- половина стороны куска земли вместе с водой, кратна 4
Ring.FLOOR = 16 -- высота пола
Ring.PAVED = 50 -- радиус пола
Ring.FIGHT = 45 -- дальше от середины бойцы не отходят
Ring.STARTS = { { 0, 25, 0, -1 }, { 0, -25, 0, 1 } } -- откуда начинают и куда смотрят, от середины

local noise = math.noise
local function smooth(from: number, to: number, value: number): number
	local t = math.clamp((value - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Высота земли и насколько она далеко от воды (0 море, 1 суша).
local function shape(x: number, z: number): (number, number)
	x, z = x - Ring.X, z - Ring.Z
	local away = math.sqrt(x * x + z * z)
	local shore = smooth(0, 15, 101 + 11 * noise(x / 23, z / 23, 7) + 5 * noise(x / 9, z / 9, 8) - away)
	local rough = smooth(56, 74, away) * (4 * noise(x / 13, z / 13, 5) + 2.5)
	local land = if away < Ring.PAVED - 1 then Ring.FLOOR - 4 else Ring.FLOOR + rough -- под полом земля ниже
	return -10 + (land + 10) * shore, shore
end

local function material(x: number, z: number): string
	local height, shore = shape(x, z)
	local away = math.sqrt((x - Ring.X) ^ 2 + (z - Ring.Z) ^ 2)
	if shore < 0.97 or height < 3 then
		return if noise(x / 11, height / 5, z / 11) > 0.1 then "Slate" else "Basalt"
	elseif away < Ring.PAVED + 2 + 2 * noise(x / 7, z / 7, 9) then
		return "Cobblestone"
	end
	return if noise(x / 14, z / 14, 31) > 0 then "Limestone" else "Slate"
end

-- Чаши с огнём вокруг пола: { x, z }. Пламя рисует Arena.luau.
Ring.BOWL = 1.35 -- во столько раз чаша больше обычной
Ring.FIRES = {}
for index = 0, 7 do
	local angle = (index + 0.5) * math.pi / 4 + (if index % 2 == 0 then -0.14 else 0.14)
	table.insert(Ring.FIRES, { Ring.X + math.sin(angle) * 53, Ring.Z + math.cos(angle) * 53 })
end

local function dress(): { any }
	local props = {}
	local function add(kind: string, angle: number, away: number, scale: number?, sink: number?, turn: number?)
		local x, z = Ring.X + math.sin(angle) * away, Ring.Z + math.cos(angle) * away
		local y = if away < Ring.PAVED then Ring.FLOOR else (shape(x, z))
		table.insert(props, { island = Ring.id, kind = kind, x = x, y = y - (sink or 0), z = z, yaw = angle + (turn or 0), scale = scale or 1, early = true })
	end
	for side = 0, 1 do
		local face = side * math.pi
		add("Arch", face, 64, 1.1, 0.5)
		for _, hand in { -1, 1 } do
			add("WingStatue", face + hand * 0.44, 61, 2, 0.3)
			add("Banner", face + hand * 0.72, 56, 1.7)
			add("OldWall", face + hand * 1.03, 66, 1.15, 0.8)
			add("Banner", face + hand * 1.34, 56, 1.7)
			add("Cliff", face + hand * 0.72, 86, 0.95, 5)
			add("Cliff", face + hand * 1.28, 90, 1.1, 5)
		end
	end
	for _, fire in Ring.FIRES do
		table.insert(props, { island = Ring.id, kind = "Brazier", x = fire[1], y = (shape(fire[1], fire[2])), z = fire[2], yaw = 0, scale = Ring.BOWL, early = true })
	end
	return props
end

-- Это место на арене или рядом с ней?
function Ring.here(x: number): boolean
	return x < -610
end

-- Можно ли тут биться.
function Ring.free(x: number, z: number): boolean
	return (x - Ring.X) ^ 2 + (z - Ring.Z) ^ 2 < Ring.FIGHT ^ 2
end

-- Всё, что нужно правилам боя.
function Ring.place()
	local starts = {}
	for index, start in Ring.STARTS do
		starts[index] = { Ring.X + start[1], Ring.Z + start[2], start[3], start[4] }
	end
	return { dry = Ring.free, rocks = {}, starts = starts }
end

-- Ставит арену рядом с остальными. Звать после Plaza.raise.
function Ring.raise(Land, Layout)
	Land.islands[Ring.id] = { x = Ring.X, z = Ring.Z, radius = 100, wide = REACH, arrival = { 0, 25 }, music = "FireMountains" }
	local rest = { height = Land.height, ground = Land.ground, material = Land.material, level = Land.level, at = Land.at }
	function Land.height(x: number, z: number): number
		if not Ring.here(x) then
			return rest.height(x, z)
		end
		local paved = (x - Ring.X) ^ 2 + (z - Ring.Z) ^ 2 < Ring.PAVED ^ 2
		return if paved then Ring.FLOOR + 0.4 else (shape(x, z))
	end
	function Land.ground(x: number, z: number): number
		return if Ring.here(x) then (shape(x, z)) else rest.ground(x, z)
	end
	function Land.material(x: number, z: number): string
		return if Ring.here(x) then material(x, z) else rest.material(x, z)
	end
	function Land.level(x: number, z: number): number
		return if Ring.here(x) then Land.water else rest.level(x, z)
	end
	function Land.at(x: number, z: number): (number, number, number, string?)
		if not Ring.here(x) then
			return rest.at(x, z)
		end
		local height, shore = shape(x, z)
		return height, 99, shore, Ring.id
	end
	local props = dress()
	table.move(props, 1, #props, #Layout.props + 1, Layout.props)
end

return Ring
