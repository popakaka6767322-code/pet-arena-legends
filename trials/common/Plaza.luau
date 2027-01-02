-- Площадь, где начинается игра: форма земли и что где стоит. Игрок выбирает здесь питомца и уходит в порталы к занятиям.
-- Без Roblox API, как и Isle.luau: до порталов и постаментов сначала доходит проверка из tests/. Север (к порталам) это -z.
local Plaza = {}

Plaza.id = "Plaza"
Plaza.X, Plaza.Z = 0, 1152 -- середина площади: к югу от острова охоты, с площади он виден за порталами
local REACH = 168 -- половина стороны куска земли вместе с водой. Края куска и середина площади кратны 4: такие клетки у земли Roblox
local BORDER = Plaza.Z - 200 -- севернее уже море и остров охоты
Plaza.FLOOR = 6 -- высота мостовой
Plaza.PAVED = 57 -- радиус мостовой
Plaza.STEP = 1.1 -- на столько портал выше мостовой
Plaza.ARRIVAL = { 0, 44 } -- где появляется игрок, от середины площади
Plaza.STARTS = { -8, -4, 0, 4, 8 } -- и на сколько правее или левее: чтобы игроки не падали друг на друга
Plaza.SEATS = { { 0, 9 }, { -17, 15 }, { 17, 15 } } -- постаменты с питомцами: стоят, пока игрок не выбрал первого

local AWAY = 67 -- порталы стоят полукругом на таком расстоянии
-- angle: угол от юга, у среднего портала он равен π
Plaza.PORTALS = {
	{ id = "Hunt", angle = math.pi, title = "Охота", note = "Станьте своим питомцем", color = { 70, 226, 190 }, open = true },
	{ id = "Duel", angle = math.pi + 0.86, title = "Бои питомцев", note = "Один на один", color = { 255, 110, 70 }, open = true },
	{ id = "Next", angle = math.pi - 0.86, title = "Новое занятие", note = "Скоро", color = { 176, 120, 255 } },
}
for _, portal in Plaza.PORTALS :: { any } do
	portal.x, portal.z = Plaza.X + math.sin(portal.angle) * AWAY, Plaza.Z + math.cos(portal.angle) * AWAY
end

local noise = math.noise
local function smooth(from: number, to: number, value: number): number
	local t = math.clamp((value - from) / (to - from), 0, 1)
	return t * t * (3 - 2 * t)
end

-- Высота земли и насколько она далеко от воды (0 море, 1 суша). К югу холмы выше, к порталам земля ровная: за ними море.
local function shape(x: number, z: number): (number, number)
	x, z = x - Plaza.X, z - Plaza.Z
	local away = math.sqrt(x * x + z * z)
	local south = z / math.max(away, 1)
	local shore = smooth(0, 16, 126 + 13 * noise(x / 38, z / 38, 3) - 16 * smooth(0.3, 1, -south) - away)
	local hill = smooth(64, 98, away) * (1.5 + 8 * smooth(-0.55, 0.6, south) + 5 * noise(x / 31, z / 31, 5))
	local land = if away < Plaza.PAVED - 1 then Plaza.FLOOR - 4 else Plaza.FLOOR + hill -- под мостовой земля ниже
	return -10 + (land + 10) * shore, shore
end

local function material(x: number, z: number): string
	local height, shore = shape(x, z)
	local away = math.sqrt((x - Plaza.X) ^ 2 + (z - Plaza.Z) ^ 2)
	if shore < 0.9 or height < 0.6 then
		return "Sand"
	elseif math.max(math.abs(shape(x + 4, z) - height), math.abs(shape(x, z + 4) - height)) > 4 and away > Plaza.PAVED + 6 then
		return "Rock"
	elseif away < Plaza.PAVED + 1.5 + 2 * noise(x / 7, z / 7, 9) then
		return "Cobblestone"
	end
	local patch = noise(x / 24, z / 24, 21) + 0.5 * noise(x / 8, z / 8, 22)
	return if away < 78 and patch > 0.3 then "Ground" elseif patch > 0.05 then "LeafyGrass" else "Grass"
end

local function randomizer(seed: number)
	return function(from: number, to: number): number
		seed = (seed * 16807) % 2147483647
		return from + (to - from) * seed / 2147483647
	end
end

local ROOM = { AncientTree = 15, Arch = 26, HouseBlue = 12, HouseRed = 12, Stall = 9, Fountain = 9, ValleyTree = 4 } -- сколько места нужно вокруг

local function dress(): { any }
	local props, random = {}, randomizer(53)
	-- angle от юга против часовой стрелки: предмет смотрит на середину площади
	local function add(kind: string, angle: number, away: number, scale: number?, sink: number?, turn: number?)
		local x, z = Plaza.X + math.sin(angle) * away, Plaza.Z + math.cos(angle) * away
		local y = if away < Plaza.PAVED then Plaza.FLOOR + 0.6 else (shape(x, z))
		table.insert(props, { island = Plaza.id, kind = kind, x = x, y = y - (sink or 0), z = z, yaw = angle + (turn or 0), scale = scale or 1 })
		return props[#props]
	end
	local function early(prop) -- такие предметы появляются раньше остальных
		prop.early = true
		return prop
	end

	for _, portal in Plaza.PORTALS :: { any } do
		early(add("Arch", portal.angle, AWAY)).y = Plaza.FLOOR + Plaza.STEP + 0.25
		for _, side in { -1, 1 } do
			add("Banner", portal.angle + side * 0.36, AWAY - 11, 1.25)
		end
	end
	for _, seat in Plaza.SEATS do
		early(add("Altar", math.atan2(seat[1], seat[2]), math.sqrt(seat[1] ^ 2 + seat[2] ^ 2))).own = true -- у каждого игрока свои: преграды ставит Square.luau
	end
	for _, side in { -1, 1 } do
		early(add("Fountain", side * 1.62, 44, 1.15))
		add("WingStatue", math.pi + side * 0.43, 74, 1.5)
		add("AncientTree", side * 0.42, 98, 1.35, 5, side * 1.4)
		add("AncientTree", side * 2.06, 103, 1.15, 4, side * 0.6)
		for index = 0, 2 do -- дома полукругом, фасадом к площади
			add(if (index + side) % 2 == 0 then "HouseBlue" else "HouseRed", side * (0.92 + 0.4 * index), 77 + 3 * (index % 2), 1.3)
		end
		for _, angle in { 0.34, 0.95, 1.3, 1.95 } do
			add("Lamp", side * angle, 52, 1.15, 0, -math.pi / 2)
		end
		add("Stall", side * 0.64, 62, 1.1)
	end
	add("Cart", 0.8, 64, 1.1, 0, 1.2)
	add("Cart", -1.16, 63, 1.1, 0, 2)
	add("AncientTree", 0.02, 110, 1.5, 5, 2.2)

	local function scatter(count: number, gap: number, kinds: { string }, from: number)
		local placed = 0
		for _ = 1, count * 40 do
			if placed == count then
				return
			end
			local angle, away = random(-math.pi, math.pi), random(from, 126)
			local x, z = Plaza.X + math.sin(angle) * away, Plaza.Z + math.cos(angle) * away
			local _, shore = shape(x, z)
			local free = shore > 0.9 and math.abs(angle) < 2.6 -- вид за средним порталом открыт
			for _, other in props do
				local room = gap + (ROOM[other.kind] or 0) * other.scale
				free = free and (other.x - x) ^ 2 + (other.z - z) ^ 2 > room * room
			end
			if free then
				placed += 1
				local kind = kinds[1 + math.floor(random(0, #kinds - 0.001))]
				add(kind, angle, away, if kind == "BoulderLow" then random(0.7, 1.05) else random(1.5, 2), 0.5, random(0, 6.28))
			end
		end
	end
	scatter(18, 14, { "ValleyTree", "ValleyTree", "Spruce" }, 92)
	scatter(14, 9, { "BoulderLow" }, 74)
	return props
end

-- Цветы и трава вокруг мостовой: тот же вид, что у Isle.flora.
function Plaza.flora(props: { any }): { any }
	local list, random = {}, randomizer(71)
	local KINDS = { "Wildflowers", "Wildflowers", "Wildflowers", "GrassTuft", "Bracken", "Bush" }
	for _ = 1, 190 do
		local angle, away = random(0, 6.28), 62 + 62 * math.sqrt(random(0, 1))
		local kind = KINDS[1 + math.floor(random(0, #KINDS - 0.001))]
		for _ = 1, if kind == "Wildflowers" then 5 else 2 do
			local x, z = Plaza.X + math.sin(angle) * away + random(-4, 4), Plaza.Z + math.cos(angle) * away + random(-4, 4)
			local height, shore = shape(x, z)
			local free = shore > 0.93 and (x - Plaza.X) ^ 2 + (z - Plaza.Z) ^ 2 > (Plaza.PAVED + 3) ^ 2
			for _, prop in props do
				if prop.island == Plaza.id then
					free = free and (prop.x - x) ^ 2 + (prop.z - z) ^ 2 > (0.5 * (ROOM[prop.kind] or 6)) ^ 2
				end
			end
			if free then
				table.insert(list, { kind = kind, x = x, y = height - 0.1, z = z, yaw = random(0, 6.28), scale = random(1, 1.7) })
			end
		end
	end
	return list
end

-- Это место на площади или рядом с ней, а не на острове охоты?
function Plaza.here(z: number): boolean
	return z > BORDER
end

-- Ставит площадь рядом с островом. Звать после Isle.raise: Land и Layout из src/shared знают тогда обоих.
function Plaza.raise(Land, Layout)
	Land.islands[Plaza.id] = {
		x = Plaza.X,
		z = Plaza.Z,
		radius = 126,
		wide = REACH,
		arrival = Plaza.ARRIVAL,
		music = "Square",
	}
	local isle = { height = Land.height, ground = Land.ground, material = Land.material, level = Land.level, at = Land.at }
	function Land.height(x: number, z: number): number
		if not Plaza.here(z) then
			return isle.height(x, z)
		end
		local paved = (x - Plaza.X) ^ 2 + (z - Plaza.Z) ^ 2 < Plaza.PAVED ^ 2
		return if paved then Plaza.FLOOR + 0.4 else (shape(x, z))
	end
	function Land.ground(x: number, z: number): number
		return if Plaza.here(z) then (shape(x, z)) else isle.ground(x, z)
	end
	function Land.material(x: number, z: number): string
		return if Plaza.here(z) then material(x, z) else isle.material(x, z)
	end
	function Land.level(x: number, z: number): number
		return if Plaza.here(z) then Land.water else isle.level(x, z)
	end
	function Land.at(x: number, z: number): (number, number, number, string?)
		if not Plaza.here(z) then
			return isle.at(x, z)
		end
		local height, shore = shape(x, z)
		return height, 99, shore, Plaza.id
	end
	local props = dress()
	table.move(props, 1, #props, #Layout.props + 1, Layout.props)
end

return Plaza
