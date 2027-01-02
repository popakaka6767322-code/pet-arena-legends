--!native
--!optimize 2
-- Большой остров охоты по карте ChatGPT: светлая долина (уровни 1–3), древний лес (4–6), скалы с горой вепря (7–9).
-- Форма земли, дороги, река, поляны и что где стоит. Без Roblox API: на этом же острове играет робот из tests/.
-- Север (к арене) это -z, вход на юге. Всё считается один раз по клеткам в 4 стада: такие же клетки у земли Roblox.
local Isle = {}

Isle.id = "Wilds"
local CELL, WIDE, LONG = 4, 320, 500 -- клетка и половины сторон острова вместе с водой вокруг
local COLUMNS, ROWS = WIDE * 2 // CELL, LONG * 2 // CELL
local SEA = -2 -- уровень моря и реки
Isle.SEA = SEA
local DEEP = -2.6 -- глубже этого не зайти
local STEEP = 4.6 -- круче этого (на клетку) не забраться

local noise = math.noise
local function smooth(from: number, to: number, value: number): number
	local t = math.clamp((value - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end
local function mix(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Карта

local COAST = {
	{ -9, 452 }, { -109, 446 }, { -187, 408 }, { -241, 355 }, { -271, 310 }, { -262, 243 }, { -271, 176 }, { -283, 115 }, { -277, 36 }, { -289, -31 },
	{ -280, -109 }, { -258, -182 }, { -234, -250 }, { -190, -325 }, { -152, -400 }, { -103, -441 }, { -31, -453 }, { 34, -470 }, { 142, -470 }, { 218, -440 },
	{ 262, -380 }, { 284, -310 }, { 286, -212 }, { 284, -126 }, { 293, -53 }, { 290, 36 }, { 274, 115 }, { 268, 193 }, { 262, 255 }, { 233, 316 },
	{ 191, 372 }, { 125, 417 }, { 53, 440 },
}
local HOME = { -8, 398 } -- здесь игрок появляется
local LAIR = { 98, -362, 56, 46 } -- арена вепря: x, z, радиус, высота
-- Вокруг арены «Корона спящей горы» (автор выбрал по рисунку). Углы в градусах: 0 юг, 90 восток, 180 север, -90 запад, оттуда приходит дорога.
local RING = 70
local function around(angle: number, radius: number): (number, number, number) -- место в кольце и куда смотреть, чтобы видеть середину
	local yaw = math.rad(angle)
	return LAIR[1] + math.sin(yaw) * radius, LAIR[2] + math.cos(yaw) * radius, yaw
end
Isle.ARCHES = { { -8, 425, 0 }, { around(184, 64) } } -- откуда пришли и куда дальше: x, z, поворот
local DEN = { around(90, 74) } -- логово напротив входа
Isle.DOOR = { x = LAIR[1] - 74, y = LAIR[4], z = LAIR[2], turn = math.pi / 2 } -- скала поперёк входа: стоит, пока вепрь спит
local SHUT = 88 -- ближе этого к середине арены тогда не подойти
local GORGE = { 8, 30, 50 } -- вместо стены обрыв: середина, до какого угла в обе стороны он полный и где кончается
local CROWN = { -- угол, расстояние, предмет, размер, высота низа над ареной, доворот
	{ 62, 79, "RidgeTall", 1.1, -3, -6 },
	{ 118, 78, "RidgeTwin", 1.25, -3, 8 },
	{ 46, 73, "RidgeTwin", 1, -3, 10 },
	{ 140, 75, "RidgeTall", 1, -3, -8 },
	{ 161, 74, "RidgeTwin", 0.95, -3, 6 },
	{ 206, 74, "RidgeTwin", 1.05, -3, -8 },
	{ 226, 77, "RidgeTall", 0.95, -3, 8 },
	{ 247, 75, "RidgeTwin", 0.85, -3, -14 }, -- по сторонам от дороги
	{ -68, 66, "Talus", 1.15, -1.2, 190 },
	{ -46, 73, "RidgeLow", 1.15, -3, -8 },
	{ 74, 104, "RidgeTall", 1.35, 14, 4 }, -- второй ряд, над логовом
	{ 98, 108, "RidgeTwin", 1.6, 16, -6 },
	{ 124, 104, "RidgeTall", 1.2, 14, 10 },
	{ -26, 68, "RidgeLow", 0.8, -4, 6 }, -- низкая кромка над обрывом
	{ 5, 69, "RidgeLow", 0.72, -4, -7 },
	{ 31, 68, "RidgeLow", 0.95, -3.5, 5 },
	{ 52, 60, "Talus", 1.1, -1.2, 20 },
	{ 131, 60, "Talus", 1.2, -1.2, -30 },
	{ 218, 61, "Talus", 1, -1.2, 40 },
	{ 243, 60, "Talus", 0.8, -1, -15 },
	{ -56, 60, "Talus", 1, -1.2, 10 },
	{ 18, 61, "Talus", 0.7, -1, 70 },
	{ -12, 61, "Talus", 0.6, -0.9, -60 },
	{ -34, 75, "GorgeEdge", 1.1, -33.6, 184 }, -- стены обрыва, лицом наружу
	{ -10, 75, "GorgeEdge", 1.15, -35, 176 },
	{ 15, 75, "GorgeEdge", 1.1, -33.4, 185 },
	{ 40, 75, "GorgeEdge", 1.15, -35, 178 },
}
-- Дороги: x, z, высота. Первая ведёт от входа до арены.
local ROADS = {
	{
		{ -8, 417, 5 }, { -7, 378, 6 }, { 2, 333, 6.5 }, { -12, 302, 8 }, { 10, 271, 7.5 }, { 33, 243, 6 }, { 26, 217, 5 }, { 7, 185, 5 }, { -4, 150, 5.4 },
		{ 10, 115, 9 }, { -12, 84, 10.5 }, { -1, 53, 11 }, { -4, 25, 11 }, { -1, -3, 11 }, { -10, -31, 11 }, { 2, -59, 12 }, { 16, -98, 13 }, { 9, -130, 14 },
		{ 2, -168, 14 }, { -12, -206, 14 }, { -30, -246, 14 }, { -54, -286, 14 }, { -82, -322, 14 }, { -78, -348, 16 }, { -54, -361, 23 }, { -24, -362, 34 }, { 4, -362, 45 },
		{ 30, -362, 46 }, { 98, -362, 46 },
	},
	{ { -12, 302, 8 }, { -55, 292, 8.5 }, { -84, 318, 8 }, { -116, 336, 8 } },
	{ { -55, 292, 8.5 }, { -84, 276, 5 }, { -98, 256, -2.3 }, { -110, 236, 5 }, { -127, 213, 7 } },
	{ { 2, 333, 6.5 }, { 40, 350, 6 }, { 72, 352, 6 } },
	{ { 10, 271, 7.5 }, { 62, 292, 8 }, { 119, 283, 9 }, { 108, 246, 7.5 }, { 95, 222, 6 } },
	{ { -2, -40, 11 }, { -40, -78, 12.5 }, { -62, -98, 13 }, { -104, -66, 12.5 }, { -126, -38, 12 }, { -175, -31, 12 }, { -190, 30, 12 }, { -165, 84, 11 }, { -135, 120, 10 }, { -92, 100, 10.5 }, { -62, 66, 11 }, { -12, 84, 10.5 } },
	{ { 2, -59, 12 }, { 44, -82, 13 }, { 85, -88, 13 }, { 126, -56, 12 }, { 156, -14, 11 }, { 166, 40, 10.5 }, { 128, 112, 9.5 }, { 92, 92, 10 }, { 70, 62, 10.5 }, { -1, 40, 11 } },
	{ { 10, 115, 9 }, { 45, 138, 8 } },
	{ { 2, -168, 14 }, { 42, -172, 14 }, { 80, -178, 14 }, { 108, -196, 14 }, { 122, -224, 14 }, { 76, -246, 14 }, { 26, -254, 14 }, { -30, -246, 14 } },
	{ { -12, -206, 14 }, { -52, -204, 14 }, { -94, -212, 14 }, { -122, -246, 14 }, { -130, -288, 14 }, { -112, -318, 14 }, { -82, -322, 14 } },
	{ { -78, -348, 16 }, { -84, -386, 14 } },
}
local RIVER = {
	{ 212, -158 }, { 218, -122 }, { 232, -76 }, { 236, -25 }, { 234, 25 }, { 222, 64 }, { 206, 103 }, { 194, 137 }, { 156, 165 }, { 100, 182 }, { 49, 181 }, { 7, 185 },
	{ -35, 204 }, { -57, 238 }, { -98, 256 }, { -158, 266 }, { -214, 288 }, { -256, 322 }, { -300, 348 },
}
local STREAM = { { 226, -338 }, { 214, -286 }, { 208, -236 }, { 208, -186 } } -- ручей наверху, из него падает водопад
Isle.FALLS = { x = 208, z = -188, top = 38.4, wide = 15 }
local EDGE = -188 -- здесь обрыв водопада
local POOL = { 212, -160, 21 }
local FORD = { -98, 256 } -- брод: мелко, можно перейти
-- Мост лежит над водой: середина, направление, половина длины и ширины, высота.
Isle.BRIDGE = { x = 7, z = 185, dx = 0.34, dz = 0.94, long = 27, wide = 8, y = 5 }
-- Поляны с лагерями: x, z, радиус, высота. look: что там стоит.
local SPOTS = {
	{ -4, 343, 11, 6.3, calm = true }, { -116, 336, 24, 8, look = "camp" }, { 72, 352, 17, 6 }, { 119, 283, 24, 9, look = "camp" }, { -55, 292, 14, 8.5 }, { 95, 222, 15, 6 }, { -127, 213, 20, 7, look = "camp" },
	{ 45, 138, 18, 8, look = "fire" }, { -135, 120, 25, 10, look = "camp" }, { 128, 112, 20, 9.5, look = "stones" }, { -62, 66, 16, 11 }, { 70, 62, 17, 10.5, look = "caps" }, { -1, -3, 37, 11, look = "ruins" },
	{ -175, -31, 31, 12, look = "giants" }, { 156, -14, 27, 11, look = "camp" }, { 85, -88, 19, 13, look = "stones" }, { -62, -98, 18, 13, look = "fire" },
	{ 80, -178, 17, 14 }, { -94, -212, 21, 14, look = "fire" }, { 26, -254, 18, 14 }, { 122, -224, 22, 14, look = "fire" }, { -130, -288, 23, 14, look = "camp" }, { -84, -386, 20, 14, look = "stones" },
}
-- Скалы, которые стоят посреди ровной земли: x, z, предмет, размер, поворот в градусах. Между ними широкие проходы.
local ROCKS = {
	{ 46, -140, "RidgeTwin", 0.8, 200 },
	{ -38, -158, "RidgeTwin", 0.9, 150 },
	{ -96, -166, "RidgeTall", 0.8, 160 },
	{ 46, -212, "RidgeTall", 0.85, 20 },
	{ 80, -212, "RidgeLow", 1, 100 },
	{ -58, -244, "RidgeTwin", 1, 60 },
	{ -88, -268, "RidgeTall", 0.9, 230 },
	{ -160, -214, "RidgeTwin", 1, 110 },
	{ -12, -296, "RidgeTall", 0.9, 40 },
	{ -130, -352, "RidgeTwin", 1, 90 },
	{ 150, -176, "RidgeLow", 1.1, 0 },
}

Isle.SPOTS = SPOTS

-- Плавная линия через заданные точки.
local function curve(points: { { number } }): { { number } }
	local result = {}
	for index = 1, #points - 1 do
		local a, b = points[math.max(1, index - 1)], points[index]
		local c, d = points[index + 1], points[math.min(#points, index + 2)]
		for step = 0, 5 do
			local t, point = step / 6, {}
			for axis = 1, #b do
				local p0, p1, p2, p3 = a[axis], b[axis], c[axis], d[axis]
				point[axis] = 0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t ^ 2 + (3 * p1 - p0 - 3 * p2 + p3) * t ^ 3)
			end
			table.insert(result, point)
		end
	end
	table.insert(result, points[#points])
	return result
end
for index, road in ROADS do
	ROADS[index] = curve(road)
end
RIVER, STREAM = curve(RIVER), curve(STREAM)

-- Клетки

local COUNT = COLUMNS * ROWS
local heights = table.create(COUNT, -20) -- высота земли
local roads = table.create(COUNT, 99) -- расстояние до дороги
local levels = table.create(COUNT, 0) -- высота ближайшей дороги
local mains = table.create(COUNT, 99) -- расстояние до главной дороги: в скалах она шире остальных
local rivers = table.create(COUNT, 99)
local streams = table.create(COUNT, 99)
local shores = table.create(COUNT, 99) -- сначала расстояние до берега, потом доля: 1 суша, 0 море
local reached = table.create(COUNT, false) -- сюда можно дойти от входа

local function column(x: number): number
	return math.clamp((x + WIDE) // CELL, 0, COLUMNS - 1)
end
local function row(z: number): number
	return math.clamp((z + LONG) // CELL, 0, ROWS - 1)
end
local function middle(i: number, j: number): (number, number)
	return (i + 0.5) * CELL - WIDE, (j + 0.5) * CELL - LONG
end

-- Расстояние от клеток до ломаной, не дальше reach. into: сюда же высота ближайшей её точки.
local function trace(field: { number }, points: { { number } }, reach: number, into: { number }?)
	for index = 1, #points - 1 do
		local a, b = points[index], points[index + 1]
		local ax, az = a[1], a[2]
		local dx, dz = b[1] - ax, b[2] - az
		local long = math.max(dx * dx + dz * dz, 1e-6)
		for i = column(math.min(ax, b[1]) - reach), column(math.max(ax, b[1]) + reach) do
			for j = row(math.min(az, b[2]) - reach), row(math.max(az, b[2]) + reach) do
				local x, z = middle(i, j)
				local t = math.clamp(((x - ax) * dx + (z - az) * dz) / long, 0, 1)
				local away = math.sqrt((x - ax - dx * t) ^ 2 + (z - az - dz * t) ^ 2)
				local at = i * ROWS + j + 1
				if away < field[at] then
					field[at] = away
					if into then
						into[at] = a[3] + (b[3] - a[3]) * t
					end
				end
			end
		end
	end
end

-- На мосту ли точка. spare: запас по ширине.
local function onBridge(x: number, z: number, spare: number): boolean
	local bridge = Isle.BRIDGE
	local px, pz = x - bridge.x, z - bridge.z
	return math.abs(px * bridge.dx + pz * bridge.dz) < bridge.long and math.abs(px * bridge.dz - pz * bridge.dx) < bridge.wide + spare
end

-- Насколько здесь уже скалы: 0 лес или долина, 1 скалы.
local function rocky(x: number, z: number): number
	return smooth(-122, -150, z + 16 * noise(x / 42, z / 42, 3))
end

local function shape(x: number, z: number, at: number, coast: number): number
	-- долина и лес: мягкие холмы
	local wood = smooth(200, 130, z)
	local height = 6.5 + 5 * smooth(225, 60, z) + (9 - 3 * wood) * noise(x / 72, z / 72, 1) + 3.5 * noise(x / 27, z / 27, 2)
	height = math.max(height, 3 + 0.25 * height) -- без луж посреди луга
	-- скалы: ровная земля, по краям отвесные хребты. Уступы с петляющей дорогой автору не понравились: непонятно, куда идти
	local rock = rocky(x, z)
	if rock > 0 then
		local flat = 13.5 + 1.6 * noise(x / 40, z / 40, 4) + 0.7 * noise(x / 15, z / 15, 5)
		local rim = smooth(66, 50, coast) * smooth(-165, -215, z) -- вдоль берега
		local east = smooth(154, 172, x + 14 * noise(x / 30, z / 30, 8)) * smooth(-186, -198, z) -- отсюда падает водопад
		flat = math.max(flat + rim * math.max(14, 27 + 34 * noise(x / 31, z / 31, 6)), mix(flat, 43 + 7 * noise(x / 24, z / 24, 6), east))
		height = mix(height, flat, rock)
	end
	-- арена: ровный круг, вокруг стена, с юга обрыв, под логовом выемка
	local ring = math.sqrt((x - LAIR[1]) ^ 2 + (z - LAIR[2]) ^ 2)
	if ring < 104 then
		local turn = math.abs(math.deg(math.atan2(x - LAIR[1], z - LAIR[2])) - GORGE[1])
		local drop, door = smooth(GORGE[3], GORGE[2], turn), smooth(0.3, 0.75, (LAIR[1] - x) / math.max(1, ring)) -- у входа стена низкая: логово видно с дороги
		local wall = mix(LAIR[4] + mix(23, 9, door) + mix(9, 3, door) * noise(x / 13, z / 13, 7), 13 + 4 * noise(x / 9, z / 9, 9), drop)
		height = mix(wall, height, smooth(82 + 6 * drop, 98 + 6 * drop, ring))
		height = mix(LAIR[4], height, smooth(RING - 3, RING + 3, ring))
		height = mix(LAIR[4], height, smooth(20, 27, math.sqrt((x - DEN[1] + 4) ^ 2 + (z - DEN[2]) ^ 2)))
	end
	-- водопад: наверху полка с ручьём, внизу озерцо
	if z < EDGE then
		local shelf = math.sqrt((x - 212) ^ 2 + ((z + 232) * 0.8) ^ 2)
		height = mix(41.5 + 1.5 * noise(x / 12, z / 12, 8), height, smooth(38, 58, shelf))
	else
		local pool = math.sqrt((x - POOL[1]) ^ 2 + (z - POOL[2]) ^ 2)
		height = mix(5, height, smooth(30, 50, pool))
	end
	for _, spot in SPOTS do
		local away = math.sqrt((x - spot[1]) ^ 2 + (z - spot[2]) ^ 2)
		if away < spot[3] * 1.35 then
			height = mix(spot[4], height, smooth(spot[3] * 0.85, spot[3] * (1.35 - 0.2 * rock), away))
		end
	end
	local road, carve = roads[at], smooth(7.5 + 3.5 * rock, 20 + 4 * rock, roads[at])
	if road < 24 then
		height = mix(levels[at], height, carve)
	end
	if z > EDGE then
		local river = math.min(rivers[at], math.sqrt((x - POOL[1]) ^ 2 + (z - POOL[2]) ^ 2) - POOL[3] + 9) + 2.5 * noise(x / 17, z / 17, 9)
		if river < 34 then
			height = mix(-8, height, smooth(6, 20 + 6 * smooth(150, 200, z), river))
		end
		if road < 14 and (x - FORD[1]) ^ 2 + (z - FORD[2]) ^ 2 < 34 ^ 2 then
			height = mix(levels[at], height, smooth(6, 13, road))
		end
	elseif streams[at] < 12 then
		height = mix(33.5, math.max(height, 41), smooth(5, 9, streams[at]))
	end
	return height
end

local function build()
	trace(shores, table.move(COAST, 1, #COAST, 1, { COAST[#COAST] }), 90)
	trace(shores, { COAST[#COAST], COAST[1] }, 90)
	for _, road in ROADS do
		trace(roads, road, 26, levels)
	end
	trace(mains, ROADS[1], 26)
	trace(rivers, RIVER, 40)
	trace(streams, STREAM, 16)
	for i = 0, COLUMNS - 1 do
		local cuts, px = {}, (i + 0.5) * CELL - WIDE -- где берег пересекает этот столбец
		for index, a in COAST do
			local b = COAST[index % #COAST + 1]
			if (a[1] > px) ~= (b[1] > px) then
				table.insert(cuts, a[2] + (b[2] - a[2]) * (px - a[1]) / (b[1] - a[1]))
			end
		end
		table.sort(cuts)
		local passed = 0
		for j = 0, ROWS - 1 do
			local x, z = middle(i, j)
			while passed < #cuts and cuts[passed + 1] < z do
				passed += 1
			end
			local at = i * ROWS + j + 1
			local coast = shores[at] * (if passed % 2 == 1 then 1 else -1) + 9 * noise(x / 38, z / 38, 50) + 4 * noise(x / 13, z / 13, 51)
			local land = smooth(0, 30, coast)
			shores[at] = land
			if land > 0 then
				heights[at] = -20 + (20 + shape(x, z, at, coast)) * land
			end
		end
	end
	-- куда можно дойти: от входа по всем сухим и не слишком крутым клеткам
	local open = table.create(COUNT, false)
	for i = 1, COLUMNS - 2 do
		for j = 1, ROWS - 2 do
			local at = i * ROWS + j + 1
			local here = heights[at]
			local x, z = middle(i, j)
			local ring = math.sqrt((x - LAIR[1]) ^ 2 + (z - LAIR[2]) ^ 2)
			open[at] = onBridge((i + 0.5) * CELL - WIDE, (j + 0.5) * CELL - LONG, -2)
				or (
					here > DEEP
					and shores[at] > 0.8
					and (ring < RING - 7 or ring > RING + 16 or roads[at] < 14) -- за скалами вокруг арены есть ямы, откуда не выйти
					and math.max(math.abs(heights[at - 1] - here), math.abs(heights[at + 1] - here), math.abs(heights[at - ROWS] - here), math.abs(heights[at + ROWS] - here)) < STEEP
				)
		end
	end
	local queue, first = { column(HOME[1]) * ROWS + row(HOME[2]) + 1 }, 1
	reached[queue[1]] = true
	while first <= #queue do
		local at = queue[first]
		first += 1
		for _, side in { 1, -1, ROWS, -ROWS } do
			local next = at + side
			if open[next] and not reached[next] then
				reached[next] = true
				table.insert(queue, next)
			end
		end
	end
end
build()

local function cellOf(x: number, z: number): number
	return column(x) * ROWS + row(z) + 1
end

-- Земля без моста, плавно между клетками: так же сглаживает её Roblox.
local function ground(x: number, z: number): number
	local u, v = (x + WIDE) / CELL - 0.5, (z + LONG) / CELL - 0.5
	local i, j = math.clamp(math.floor(u), 0, COLUMNS - 2), math.clamp(math.floor(v), 0, ROWS - 2)
	local s, t, at = math.clamp(u - i, 0, 1), math.clamp(v - j, 0, 1), i * ROWS + j + 1
	return mix(mix(heights[at], heights[at + 1], t), mix(heights[at + ROWS], heights[at + ROWS + 1], t), s)
end
Isle.ground = ground

function Isle.height(x: number, z: number): number
	return if onBridge(x, z, 0) then math.max(ground(x, z), Isle.BRIDGE.y) else ground(x, z)
end

-- Можно ли тут стоять: сухо, не круто, и от входа сюда есть дорога.
function Isle.free(x: number, z: number): boolean
	return onBridge(x, z, -1.5) or reached[cellOf(x, z)]
end

-- Куда бежать отсюда, чтобы по главной дороге прийти к логову: место на ней чуть впереди.
function Isle.ahead(x: number, z: number): (number, number)
	local road, best, near = ROADS[1], 1, math.huge
	for index, point in road do
		local away = (point[1] - x) ^ 2 + (point[2] - z) ^ 2
		if away < near then
			best, near = index, away
		end
	end
	local point = road[math.min(#road, best + (if near < 40 ^ 2 then 5 else 1))]
	return point[1], point[2]
end

-- До какой высоты здесь налита вода.
function Isle.water(x: number, z: number): number
	return if z < EDGE and streams[cellOf(x, z)] < 9 then Isle.FALLS.top else SEA
end

-- Какого уровня здесь звери: чем дальше от входа, тем сильнее.
function Isle.level(_x: number, z: number): number
	return if z > 190
		then 1 + math.floor(2.99 * math.clamp((385 - z) / 195, 0, 1))
		elseif z > -130 then 4 + math.floor(2.99 * math.clamp((170 - z) / 285, 0, 1))
		else 7 + math.floor(2.99 * math.clamp((-130 - z) / 210, 0, 1))
end

-- Доли долины, леса и скал в этом месте: по ним меняются свет, дымка и музыка.
function Isle.zones(_x: number, z: number): (number, number, number)
	local wood, rock = smooth(215, 135, z), smooth(-105, -185, z)
	return 1 - wood, wood * (1 - rock), rock
end

function Isle.material(x: number, z: number): string
	local at = cellOf(x, z)
	local here, rock = heights[at], rocky(x, z)
	if shores[at] < 0.86 or here < 0.4 then
		return if rock > 0.5 and here > 0.4 then "Slate" elseif rivers[at] < 40 and shores[at] > 0.95 then "Mud" else "Sand"
	end
	local steep = math.max(math.abs(heights[at + 1] - here), math.abs(heights[at + ROWS] - here), math.abs(heights[at - 1] - here), math.abs(heights[at - ROWS] - here)) / CELL
	local patch = noise(x / 9, z / 9, 20)
	if steep > 1 then
		return if rock > 0.3 then "Slate" else "Rock"
	elseif (x - LAIR[1]) ^ 2 + (z - LAIR[2]) ^ 2 < (LAIR[3] + 3) ^ 2 then
		return "Limestone"
	elseif rock > 0.5 and mains[at] < 9 + 2 * patch then
		return "Cobblestone"
	elseif roads[at] < 5.5 + 2.5 * patch then
		return "Ground"
	end
	for _, spot in SPOTS do -- вытоптанная земля посреди поляны
		if (x - spot[1]) ^ 2 + (z - spot[2]) ^ 2 < (spot[3] * 0.5 * (1 + 0.7 * patch)) ^ 2 then
			return if rock > 0.5 then "Limestone" elseif spot.look == "ruins" then "Cobblestone" else "Ground"
		end
	end
	local broad = noise(x / 36, z / 36, 21)
	if rock > 0.5 then
		return if broad + 0.5 * patch > 0.1 and roads[at] > 15 then "Sandstone" else "Slate" -- у дорог земля одного цвета: дорогу видно издалека
	elseif z + 14 * broad + 8 * patch < 165 then
		return if broad + 0.6 * patch > 0.3 then "Mud" else "LeafyGrass"
	end
	return if broad + 0.3 * patch > 0.25 then "LeafyGrass" else "Grass"
end

-- Что где стоит

local function randomizer(seed: number)
	return function(from: number, to: number): number
		seed = (seed * 16807) % 2147483647
		return from + (to - from) * seed / 2147483647
	end
end

local function inSpot(x: number, z: number, spare: number): boolean
	for _, spot in SPOTS do
		if (x - spot[1]) ^ 2 + (z - spot[2]) ^ 2 < (spot[3] + spare) ^ 2 then
			return true
		end
	end
	return (x - LAIR[1]) ^ 2 + (z - LAIR[2]) ^ 2 < (RING + 10 + spare) ^ 2 or (x - HOME[1]) ^ 2 + (z - HOME[2]) ^ 2 < (24 + spare) ^ 2
end

-- Насколько земля наклонена вокруг точки: перепад в пределах reach.
local function tilt(x: number, z: number, reach: number): number
	local here = ground(x, z)
	return math.max(math.abs(ground(x + reach, z) - here), math.abs(ground(x - reach, z) - here), math.abs(ground(x, z + reach) - here), math.abs(ground(x, z - reach) - here))
end

-- сколько места ещё нужно вокруг
local ROOM = { AncientTree = 9, GoblinTent = 7, Palisade = 6, Arch = 16, Cliff = 15, Pillar = 4, OldWall = 13, ValleyTree = 3, BoarDen = 30, RidgeTall = 18, RidgeTwin = 15, RidgeLow = 13, GorgeEdge = 14 }
-- Размер в россыпи: у каждой модели свой, и насколько утопить.
-- Деревья высокие: зверь и в прыжке не достаёт до листьев, ветки начинаются выше камеры.
local SIZES = { ValleyTree = { 1.7, 2.4, 0.5 }, Spruce = { 1.7, 2.5, 0.5 }, DeadTree = { 1.7, 2.5, 0.2 }, BoulderLow = { 0.55, 1.15, 0.5 }, BoulderTall = { 0.55, 1.1, 0.6 }, BoulderSlate = { 0.6, 1.5, 0.6 }, Pillar = { 0.6, 0.95, 3 } }

local function dress(): { any }
	local props, random = {}, randomizer(338617813)
	local function add(kind: string, x: number, z: number, yaw: number?, scale: number?, sink: number?)
		table.insert(props, { island = Isle.id, kind = kind, x = x, y = ground(x, z) - (sink or 0), z = z, yaw = yaw or 0, scale = scale or 1 })
	end
	local function ring(kind: string, spot, radius: number, count: number, from: number, scale: number?, clear: number?) -- clear: не ближе к дороге
		for index = 1, count do
			local angle = from + (index - 1) * 2 * math.pi / count
			local x, z = spot[1] + math.sin(angle) * radius, spot[2] + math.cos(angle) * radius
			local even = math.abs(ground(x, z) - spot[4]) < 4 -- не на обрыве
			if roads[cellOf(x, z)] > (clear or 9) and even then
				add(kind, x, z, angle, scale)
			end
		end
	end
	local function great(x: number, z: number, scale: number) -- древнее дерево: у каждого своя посадка, чтобы корни были разные
		add("AncientTree", x, z, random(0, 6.28), scale, random(3, 5.5) * scale)
	end

	for _, arch in Isle.ARCHES do
		add("Arch", arch[1], arch[2], arch[3], 1, 0.3)
	end
	local function lair(kind: string, x: number, z: number, yaw: number, scale: number, lift: number) -- высота от пола арены: земля под скалами неровная
		add(kind, x, z, yaw, scale)
		props[#props].y = LAIR[4] + lift
	end
	lair("BoarDen", DEN[1], DEN[2], DEN[3], 1.25, -0.6)
	lair("TuskLeft", DEN[1] - 23, DEN[2] - 43, DEN[3], 1.15, -0.8) -- клыки слева от входа в логово
	lair("TuskSmall", DEN[1] - 17, DEN[2] - 25, DEN[3], 1.2, -0.8)
	for _, rock in CROWN do
		local x, z, yaw = around(rock[1], rock[2])
		lair(rock[3], x, z, yaw + math.rad(rock[6]), rock[4], rock[5])
	end
	for _, side in { -1, 1 } do -- водопад падает между двух скал
		add("Pillar", Isle.FALLS.x + side * 13, EDGE + 3, random(0, 6), 1.2, ground(Isle.FALLS.x + side * 13, EDGE + 3) + 4)
		add("Cliff", Isle.FALLS.x + side * 34, EDGE + 2, math.pi, 1.3, ground(Isle.FALLS.x + side * 34, EDGE + 2) + 3)
	end
	local pebble = randomizer(4242) -- свой счёт случая, чтобы лес и долина остались прежними
	for _, rock in ROCKS do
		local x, z, kind, scale, yaw = rock[1], rock[2], rock[3], rock[4], math.rad(rock[5])
		add(kind, x, z, yaw, scale, 2)
		for index = 1, 3 do -- у подножия осыпь
			local angle = yaw + index * 2.1 + pebble(-0.4, 0.4)
			local away = (ROOM[kind] - 1) * scale
			local px, pz = x + math.sin(angle) * away, z + math.cos(angle) * away
			if roads[cellOf(px, pz)] > 11 and not inSpot(px, pz, -2) then
				add("Talus", px, pz, angle, pebble(0.6, 1), 1)
			end
		end
	end
	-- скалы у подножия хребтов и горы: сначала самые высокие места
	local ledges = {}
	for i = 2, COLUMNS - 3 do
		for j = 2, row(-128) do
			local at = i * ROWS + j + 1
			local gx, gz = heights[at + ROWS] - heights[at - ROWS], heights[at + 1] - heights[at - 1]
			local long = math.sqrt(gx * gx + gz * gz)
			local x, z = middle(i, j)
			if long > 7 and shores[at] > 0.95 and roads[at] > 12 and streams[at] > 15 and (x - POOL[1]) ^ 2 + (z - POOL[2]) ^ 2 > 75 ^ 2 then
				local dx, dz = -gx / long, -gz / long -- вниз по склону
				local low, high = ground(x + dx * 11, z + dz * 11), ground(x - dx * 11, z - dz * 11)
				if high - low > 8 then
					table.insert(ledges, { x = x, z = z, dx = dx, dz = dz, low = low, rise = high - low })
				end
			end
		end
	end
	table.sort(ledges, function(a, b)
		return if a.rise == b.rise then a.x * 1000 + a.z < b.x * 1000 + b.z else a.rise > b.rise
	end)
	local lined = {}
	for _, ledge in ledges do
		local scale = math.clamp((ledge.rise + 4) / 27, 0.5, 1.1)
		local free = #lined < 36 and not inSpot(ledge.x + ledge.dx * 9, ledge.z + ledge.dz * 9, 4)
		for _, side in { -13 * scale, 13 * scale } do -- уступ должен идти ровно по всей ширине скалы
			local x, z = ledge.x - ledge.dz * side, ledge.z + ledge.dx * side
			local low = ground(x + ledge.dx * 11, z + ledge.dz * 11)
			free = free and math.abs(low - ledge.low) < 6 and ground(x - ledge.dx * 11, z - ledge.dz * 11) - low > 5 and roads[cellOf(x + ledge.dx * 7, z + ledge.dz * 7)] > 12
		end
		for _, other in lined do
			free = free and (other.x - ledge.x) ^ 2 + (other.z - ledge.z) ^ 2 > (15 * (scale + other.scale)) ^ 2
		end
		for _, prop in if free then props else {} do
			free = free and (prop.x - ledge.x) ^ 2 + (prop.z - ledge.z) ^ 2 > 18 ^ 2
		end
		if free then
			ledge.scale = scale
			table.insert(lined, ledge)
		end
	end
	for _, ledge in lined do
		local x, z = ledge.x + ledge.dx * 2, ledge.z + ledge.dz * 2
		add("Cliff", x, z, math.atan2(-ledge.dx, -ledge.dz), ledge.scale, ground(x, z) - ledge.low + 1.5)
	end
	for _, spot in SPOTS do
		if spot.look == "camp" then
			ring("GoblinTent", spot, spot[3] * 0.72, 4, spot[1] * 0.3, 0.72)
			ring("Palisade", spot, spot[3] + 3, 6, spot[1] * 0.3 + math.pi / 6, 0.95, 15) -- частокол за палатками, у дорог проходы
			add("GoblinFire", spot[1], spot[2], 0, 0.9)
			ring("Cart", spot, spot[3] * 0.72, 1, spot[1] * 0.3 + 0.8, 1.1)
		elseif spot.look == "fire" then
			add("GoblinFire", spot[1], spot[2], 0, 0.8)
			ring("GoblinTent", spot, spot[3] * 0.72, 2, spot[2] * 0.2, 0.68)
			ring("Palisade", spot, spot[3] + 2, 3, spot[2] * 0.2 + 0.8, 0.85, 14)
		elseif spot.look == "stones" then
			ring("RuneStone", spot, spot[3] * 0.85, 6, 0.4, 1.3)
		elseif spot.look == "caps" then
			ring("GlowCap", spot, spot[3] * 0.9, 7, 0.2, 1.1)
			ring("Mushrooms", spot, spot[3] * 0.6, 6, 0, 1.6)
		elseif spot.look == "ruins" then
			for index = 1, 18 do -- стена кусками, между ними обломки колонн
				local angle = index * 2 * math.pi / 18
				local x, z = spot[1] + math.sin(angle) * 35, spot[2] + math.cos(angle) * 35
				if index % 3 == 0 and roads[cellOf(x, z)] > 17 then
					add("OldWall", x, z, angle, random(0.72, 0.9), 0.5)
				elseif index % 3 ~= 0 and roads[cellOf(x, z)] > 9 and random(0, 1) < 0.6 then
					add("Column", x, z, random(0, 6), random(1.3, 1.9))
				end
			end
		elseif spot.look == "giants" then -- два великана, между ними поляна
			great(spot[1] - 34, spot[2] - 22, 1.4)
			great(spot[1] + 30, spot[2] - 34, 1.3)
			ring("GlowCap", spot, spot[3] * 0.8, 6, 0.5, 0.9)
		end
	end
	for _, road in { ROADS[1] } do -- фонари вдоль главной дороги, в скалах по обе стороны чаши с огнём: они ведут к логову вепря
		local last = { 0, 1e4 }
		for _, point in road do
			if point[2] < -138 and (point[1] - last[1]) ^ 2 + (point[2] - last[2]) ^ 2 > 27 ^ 2 and point[1] < LAIR[1] - RING then
				local away, dx, dz = 1e4, 0, 0
				for _, other in road do -- куда здесь идёт дорога
					local gap = math.abs(math.sqrt((other[1] - point[1]) ^ 2 + (other[2] - point[2]) ^ 2) - 6)
					if gap < away then
						away, dx, dz = gap, other[1] - point[1], other[2] - point[2]
					end
				end
				local long = math.sqrt(dx * dx + dz * dz)
				last = point
				for _, side in { -11.5, 11.5 } do
					local x, z = point[1] - dz / long * side, point[2] + dx / long * side
					if roads[cellOf(x, z)] > 8 then -- не посреди развилки
						add("Brazier", x, z, 0, 1.35, 0.2)
					end
				end
			end
		end
		for index = 10, #road, 9 do
			local a, b = road[index], road[math.min(index + 1, #road)]
			local long = math.max(1e-3, math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2))
			local side = if index % 2 == 0 then 8.5 else -8.5
			local x, z = a[1] - (b[2] - a[2]) / long * side, a[2] + (b[1] - a[1]) / long * side
			if z > -140 and not onBridge(x, z, 12) and not inSpot(x, z, -6) then
				add("Lamp", x, z, math.atan2(a[1] - x, a[2] - z) - math.pi / 2)
			end
		end
	end

	-- россыпью: where решает, годится ли место
	local function scatter(count: number, gap: number, kinds: { string }, from: number, to: number, where: (number, number, number) -> boolean)
		local placed = 0
		for _ = 1, count * 40 do
			if placed == count then
				return
			end
			local x, z = random(-290, 290), random(from, to)
			local at = cellOf(x, z)
			if shores[at] < 0.93 or heights[at] < 1 or (x - POOL[1]) ^ 2 + (z - POOL[2] - 20) ^ 2 < 55 ^ 2 or not where(x, z, at) then -- у водопада просторно
				continue
			end
			local free = true
			for _, other in props do
				local room = gap + (ROOM[other.kind] or 0) * other.scale
				if (other.x - x) ^ 2 + (other.z - z) ^ 2 < room * room then
					free = false
					break
				end
			end
			if free then
				placed += 1
				local kind = kinds[1 + math.floor(random(0, #kinds - 0.001))]
				if kind == "AncientTree" then
					great(x, z, random(1.2, 1.55))
				else
					local size = SIZES[kind] or { 0.85, 1.35, 0.1 }
					add(kind, x, z, random(0, 6.28), random(size[1], size[2]), size[3])
				end
			end
		end
	end
	scatter(30, 38, { "AncientTree" }, -118, 150, function(x, z, at)
		return roads[at] > 16 and rivers[at] > 28 and not inSpot(x, z, 9) and tilt(x, z, 8) < 5.5 and rocky(x, z) < 0.1
	end)
	scatter(56, 16, { "ValleyTree", "Spruce", "Spruce", "Spruce", "DeadTree" }, -125, 160, function(x, z, at)
		return roads[at] > 13 and rivers[at] > 22 and not inSpot(x, z, 3) and tilt(x, z, 4) < 3
	end)
	scatter(46, 21, { "ValleyTree", "ValleyTree", "ValleyTree", "Spruce" }, 190, 430, function(x, z, at)
		return roads[at] > 14 and rivers[at] > 24 and not inSpot(x, z, 3) and tilt(x, z, 4) < 3 and noise(x / 46, z / 46, 30) > -0.12 -- рощами, между ними луга
	end)
	scatter(36, 15, { "Spruce", "Spruce", "DeadTree" }, -440, -140, function(x, z, at)
		return roads[at] > 12 and not inSpot(x, z, 2) and tilt(x, z, 4) < 3 and streams[at] > 14
	end)
	scatter(22, 16, { "BoulderLow", "BoulderLow", "Rocks" }, 165, 430, function(x, z, at)
		return roads[at] > 9 and not inSpot(x, z, 2)
	end)
	scatter(24, 16, { "BoulderTall", "BoulderTall", "BoulderLow" }, -125, 165, function(x, z, at)
		return roads[at] > 9 and not inSpot(x, z, 2)
	end)
	scatter(26, 11, { "BoulderLow", "Rocks", "BoulderLow" }, -130, 330, function(x, z, at) -- по берегам реки
		return rivers[at] > 15 and rivers[at] < 24 and roads[at] > 14 and not onBridge(x, z, 10)
	end)
	scatter(18, 9, { "Pillar" }, -445, -138, function(x, z, at)
		return roads[at] > 16 and not inSpot(x, z, 5) and streams[at] > 20 and tilt(x, z, 5) < 9
	end)
	scatter(54, 12, { "BoulderSlate" }, -450, -135, function(x, z, at)
		return roads[at] > 12 and not inSpot(x, z, 0) and streams[at] > 13
	end)
	return props
end

-- Мелкая зелень: кусты, цветы, папоротники, в скалах сухая трава. Растёт кучками, преградой не бывает.
local CLUMPS = { -- сколько в кучке, на сколько разбросаны, размер
	Wildflowers = { 3, 6, 4, 1.1, 1.8 },
	Bracken = { 1, 3, 4, 0.8, 1.5 },
	GrassTuft = { 2, 4, 3.5, 0.9, 1.7 },
	Mushrooms = { 2, 4, 3, 0.9, 1.7 },
	Bush = { 1, 2, 4, 1, 2 },
	DryGrass = { 2, 5, 5, 1, 1.9 },
}
function Isle.flora(): { any }
	local list, random = {}, randomizer(97)
	local VALLEY = { "Wildflowers", "Wildflowers", "GrassTuft", "Bush" }
	local FOREST = { "Bracken", "Bracken", "Bracken", "Mushrooms", "Bush", "Wildflowers", "GrassTuft" }
	for _ = 1, 620 do
		local cx, cz = random(-285, 285), random(-440, 440)
		local kinds = if rocky(cx, cz) > 0.5 then { "DryGrass" } elseif cz < 165 then FOREST else VALLEY
		local kind = kinds[1 + math.floor(random(0, #kinds - 0.001))]
		local clump = CLUMPS[kind]
		for _ = 1, math.round(random(clump[1], clump[2])) do
			local angle, away = random(0, 6.28), clump[3] * math.sqrt(random(0, 1))
			local x, z = cx + math.cos(angle) * away, cz + math.sin(angle) * away
			local at = cellOf(x, z)
			if shores[at] > 0.93 and heights[at] > 1 and roads[at] > 6.5 and not inSpot(x, z, -8) and tilt(x, z, 3) < 2.8 then
				table.insert(list, { kind = kind, x = x, y = ground(x, z) - 0.1, z = z, yaw = random(0, 6.28), scale = random(clump[4], clump[5]) })
			end
		end
	end
	return list
end

-- Цвета земли: у скал свои, сиреневые, как на картинке ChatGPT.
Isle.colors = {
	Grass = "78AE42",
	LeafyGrass = "4C8A3E",
	Ground = "A87B4C",
	Rock = "857F74",
	Mud = "5F5636",
	Slate = "7B62A0",
	Sandstone = "B8703A",
	Limestone = "BE9068",
	Cobblestone = "8C7A68", -- темнее: низкое солнце в скалах выжигает светлую дорогу добела
}

-- Ставит остров вместо остальных: Land и Layout из src/shared после этого знают только его.
function Isle.raise(Land, Layout)
	table.clear(Land.islands)
	Land.islands[Isle.id] = {
		x = 0,
		z = 0,
		radius = LONG,
		wide = WIDE,
		long = LONG,
		top = 116,
		arrival = HOME,
		arena = LAIR,
		music = "GreenHills",
	}
	Land.height, Land.ground, Land.material, Land.level = Isle.height, ground, Isle.material, Isle.water
	function Land.at(x: number, z: number): (number, number, number, string?)
		local at = cellOf(x, z)
		return Isle.height(x, z), roads[at], shores[at], Isle.id
	end
	if Layout then
		Layout.solid.AncientTree = { { 13, 30, 12, 1.2, 12, 0.4, true } }
		Layout.solid.Pillar = { { 10, 30, 10, 0, 14, 0, true } }
		Layout.solid.ValleyTree = { { 5.4, 14, 5.4, 0.3, 7, 0, true } }
		Layout.solid.Spruce = { { 3.6, 14, 3.6, 0, 7, 0, true } }
		Layout.solid.BoulderLow = { { 5.6, 3.2, 5.4, -2, 1.4, 0 }, { 5, 3, 5.2, 2.4, 1.3, 0 } }
		Layout.solid.BoulderTall = { { 7.2, 8, 5.8, 0, 3.6, 0 } }
		Layout.solid.BoulderSlate = { { 9, 6.6, 6.2, 0, 3, 0 } }
		Layout.solid.GoblinTent = { { 11, 8, 13, 0, 4, 0 } }
		Layout.solid.GoblinFire = { { 6.4, 1.4, 6.4, -0.3, 0.3, 0, true } } -- низкий: звери через него перебегают
		Layout.solid.Palisade = { { 4.6, 6.4, 2.4, -4.5, 3, 0 }, { 4.6, 6.4, 2.4, 0, 3, 0 }, { 4.6, 6.4, 2.4, 4.5, 3, 0 } }
		Layout.solid.OldWall = { { 7, 7, 4.6, -12, 3, 0 }, { 7, 10, 4.6, -5, 5, 0 }, { 7, 10, 4.6, 2, 5, 0 }, { 6, 13, 5, 8.5, 6, 0 }, { 6, 13, 5, 13.5, 6, 0 }, { 5, 11, 5, 14, 5, 6 } }
		Layout.solid.Arch = { { 11, 20, 11, -13.6, 10, 0, true }, { 11, 20, 11, 13.6, 10, 0, true } }
		Layout.solid.Cliff = {}
		for index = -1.5, 1.5 do
			table.insert(Layout.solid.Cliff, { 17, 28, 17, index * 9.5, 13, 1.5, true })
		end
		Layout.solid.BoarDen = { { 20, 34, 20, 20, 17, 0, true }, { 24, 34, 24, 0, 17, -2, true }, { 20, 34, 20, -20, 17, 0, true } } -- внутрь не пускаем: камере там тесно
		Layout.solid.TuskLeft = { { 10, 30, 10, -4, 14, 0, true }, { 9, 30, 9, 5, 14, 0, true } }
		Layout.solid.TuskSmall = { { 8, 20, 8, 0, 9, 0, true } }
		Layout.solid.RidgeTall = { { 21, 40, 21, -9, 19, 0, true }, { 21, 24, 21, 9, 11, 0, true } }
		Layout.solid.RidgeTwin = { { 18, 30, 18, -7, 14, 0, true }, { 18, 18, 18, 7, 8, 0, true } }
		Layout.solid.RidgeLow = { { 15, 12, 15, -7.5, 5, 0, true }, { 15, 9, 15, 7.5, 4, 0, true } }
		table.clear(Layout.spawns)
		table.clear(Layout.props)
		table.clear(Layout.portals)
		table.move(dress(), 1, 1e4, 1, Layout.props)
	end
end

-- Всё, что нужно правилам охоты. rocks: преграды из Rocks.luau.
function Isle.place(rocks)
	local camps = {}
	for index, spot in SPOTS do
		camps[index] = { x = spot[1], z = spot[2], level = Isle.level(spot[1], spot[2]), calm = spot.calm }
	end
	return { dry = Isle.free, rocks = rocks, home = HOME, lair = { LAIR[1], LAIR[2] }, shut = SHUT, level = Isle.level, camps = camps }
end

return Isle
