--!native
--!optimize 2
-- Картинки для мягкого света: их рисуют формулы прямо на устройстве игрока, готовых файлов нет.
-- Каждая функция отвечает, насколько видна точка: x и y от -1 до 1, ответ от 0 до 1. Цвет даёт тот, кто показывает.
-- Огненные отвечают ещё и жаром: где он 1, точка белая, где 0, красная. Так у пламени светлая середина и тёмные края.
-- У водяных (WET) вместо жара пена: где она 1, точка белая, где 0, синяя.
-- У лент верх картинки там, где лента начинается.
local noise = math.noise

local function clamp(value: number): number
	return math.clamp(value, 0, 1)
end
-- 0 до from, 1 после to, между ними плавно.
local function step(from: number, to: number, value: number): number
	local t = clamp((value - from) / (to - from))
	return t * t * (3 - 2 * t)
end
-- Облачный шум из трёх слоёв, примерно от 0 до 1.
local function cloud(x: number, y: number, z: number): number
	return clamp(0.5 + 0.62 * noise(x, y, z) + 0.31 * noise(x * 2.1, y * 2.1, z + 7) + 0.16 * noise(x * 4.3, y * 4.3, z + 13))
end

-- Расстояние до ближайшей границы между «осколками»: около нуля там, где проходит трещина.
local function crackle(x: number, y: number): number
	local cx, cy = math.floor(x), math.floor(y)
	local first, second = 9, 9
	for ix = cx - 1, cx + 1 do
		for iy = cy - 1, cy + 1 do
			local a = math.sin(ix * 127.1 + iy * 311.7) * 43758.5453
			local b = math.sin(ix * 269.5 + iy * 183.3) * 43758.5453
			local dx, dy = ix + a - math.floor(a) - x, iy + b - math.floor(b) - y
			local far = math.sqrt(dx * dx + dy * dy)
			if far < first then
				first, second = far, first
			elseif far < second then
				second = far
			end
		end
	end
	return second - first
end

local Art = {}

-- Мягкое пятно света.
function Art.dot(x, y)
	local far = math.sqrt(x * x + y * y)
	return math.exp(-far * far * 4.5) * step(1, 0.7, far)
end

-- Искра: маленькое яркое ядро и слабое сияние.
function Art.ember(x, y)
	local far = math.sqrt(x * x + y * y)
	return clamp(math.exp(-far * far * 38) * 1.4 + math.exp(-far * far * 6) * 0.35) * step(1, 0.6, far)
end

-- Вспышка звездой: четыре прямых тонких луча.
function Art.star(x, y)
	local far = math.sqrt(x * x + y * y)
	local rays = 0.014 / (math.abs(x * y) * 3 + 0.012) * (1 - far) ^ 2
	return clamp((rays * 0.9 + math.exp(-far * far * 40)) * step(1, 0.5, far))
end

-- Рваное лезвие огня: острый нос вверху, книзу расползается на пряди.
function Art.tear(x, y)
	local along = (y + 1) / 2
	local wide = math.min(1, along * 5) ^ 0.7 * (1 - along) ^ 0.75
	wide *= 0.62 + 0.55 * noise(along * 5, 1.7) + 0.4 * noise(along * 13 + (if x > 0 then 9 else 0), 4.1)
	local side = math.abs(x) / math.max(0.02, wide)
	local strand = clamp(0.62 + 0.9 * noise(x * 9, along * 1.6, 3.3))
	local heat = clamp((1 - side) * 1.1 + strand * 0.4 - along * 0.55)
	return step(1, 0.72, side) * clamp(strand + (1 - side) * 0.5) * step(0, 0.03, along) * step(1, 0.86, along), heat
end

-- Тонкая ровная жила: сердцевина луча, следы искр.
function Art.needle(x, y)
	local along = (y + 1) / 2
	local taper = math.min(1, along * 6) * math.min(1, (1 - along) * 1.6)
	return math.exp(-(x * x) / (0.02 + 0.1 * taper * taper)) * taper
end

-- Ровная нить: вдоль одинаковая, поперёк мягкая. Из неё хвосты.
function Art.thread(x, y)
	return clamp(math.exp(-x * x * 40) + 0.45 * math.exp(-x * x * 7)) * step(1, 0.6, math.abs(x))
end

-- След когтя: слева раскалённая кромка, вправо тянутся рваные пряди.
function Art.slash(x, y)
	local across, along = (x + 1) / 2, (y + 1) / 2
	local edge = 0.05 + 0.02 * noise(along * 9, 2.2)
	local strand = clamp(0.5 + 1.1 * noise(across * 15, along * 2.2, 5.5))
	local torn = step(0.05, 0.6, strand - across * 0.75 + 0.25)
	local fat = 0.12 + math.sin(along * math.pi) ^ 0.8 -- к концам след сужается
	local body = math.exp(-(across - edge) * 3.2 / fat) * (0.25 + 0.75 * strand) * torn
	local hot = math.exp(-((across - edge) / 0.045) ^ 2)
	return clamp((if across > edge then body else 0) + hot) * step(0, 0.02, across) * step(1, 0.8, across) * step(0, 0.08, along) * step(1, 0.92, along)
end

-- Бегущее пламя для лент: бесшовно вдоль, края рваные.
function Art.flow(x, y)
	local turn = y * math.pi
	local cx, cy = math.cos(turn), math.sin(turn)
	local strand = clamp(0.5 + 0.95 * noise(x * 4.5 + 20, cx * 0.8, cy * 0.8) + 0.45 * noise(x * 11, cx * 1.7 + 5, cy * 1.7))
	local side = math.abs(x) + 0.35 * noise(x * 2, cx * 1.6 + 9, cy * 1.6)
	local body = step(0.95, 0.35, side)
	return body * strand ^ 0.9, clamp(strand * 1.3 - 0.25) * body
end

-- Бок огненного смерча: косые витки, бесшовно вдоль. Когда картинка бежит по ленте, кажется, что он крутится.
function Art.whirl(x, y)
	local turn = (y + 0.5 * x - 0.3 * math.sqrt(math.max(0, 1 - x * x))) * math.pi
	local cx, cy = math.cos(turn), math.sin(turn)
	local coil = clamp(0.42 + 1.25 * noise(cx * 1.9 + 3, cy * 1.9, x * 0.9) + 0.5 * noise(cx * 4.4, cy * 4.4 + 8, x * 1.7))
	local edge = 0.82 + 0.16 * noise(cx * 2.6, cy * 2.6, 6.2)
	local body = step(edge, edge - 0.3, math.abs(x))
	return body * clamp(coil * 1.25), clamp(coil * 1.5 - 0.45) * body
end

-- Клуб дыма.
function Art.smoke(x, y)
	local far = math.sqrt(x * x + y * y)
	return step(0.95, 0.15, far + (cloud(x * 2.2, y * 2.2, 2.5) - 0.5) * 0.9) * (0.45 + 0.55 * cloud(x * 3, y * 3, 9.1)) * step(1, 0.85, far)
end

-- Ударная волна: тонкий гребень, внутрь от него тянутся лучи.
function Art.ring(x, y)
	local far, angle = math.sqrt(x * x + y * y), math.atan2(y, x)
	local cx, cy = math.cos(angle), math.sin(angle)
	local edge = 0.86 + 0.035 * noise(cx * 3, cy * 3, 1.1)
	local crest = math.exp(-((far - edge) / 0.022) ^ 2)
	local ray = clamp(0.3 + 1.2 * noise(cx * 11, cy * 11, far * 0.8))
	local tail = if far < edge then math.exp(-(edge - far) * 5.5) * ray else 0
	return clamp(crest + tail * 0.75) * step(1, 0.93, far)
end

-- Взрыв лучей: много прямых острых лучей разной длины.
function Art.burst(x, y)
	local far, angle = math.sqrt(x * x + y * y), math.atan2(y, x)
	local cx, cy = math.cos(angle), math.sin(angle)
	local ray = clamp(0.5 + 1.05 * noise(cx * 7.3, cy * 7.3, 6.4) + 0.4 * noise(cx * 17, cy * 17, 2.4))
	local reach = 0.25 + 0.75 * ray
	return clamp(step(reach, reach * 0.25, far) * (0.35 + ray * 0.9) + math.exp(-far * far * 22)) * step(1, 0.88, far)
end

-- Трещины с лавой: у середины густые и широкие, к краю редеют.
function Art.crack(x, y)
	local far = math.sqrt(x * x + y * y)
	local wx, wy = x + 0.09 * noise(x * 4, y * 4, 1.3), y + 0.09 * noise(x * 4, y * 4, 8.8)
	local vein = crackle(wx * 3.1 + 7, wy * 3.1 + 3)
	local thin = crackle(wx * 6.4 + 1, wy * 6.4 + 11)
	local lit = math.exp(-vein * (11 + far * 16)) + 0.55 * math.exp(-thin * (17 + far * 30)) * step(0.75, 0.2, far)
	local rim = 0.8 + 0.3 * noise(x * 3, y * 3, 5.2)
	return clamp(lit + 0.3 * math.exp(-far * far * 7)) * step(rim, rim * 0.45, far)
end

-- Огненная воронка: кольца прядей, посередине тёмный провал.
function Art.vortex(x, y)
	local far = math.sqrt(x * x + y * y)
	local angle = math.atan2(y, x) + far * 1.6
	local cx, cy = math.cos(angle), math.sin(angle)
	local strand = clamp(0.42 + 1.1 * noise(cx * 1.6, cy * 1.6, far * 9) + 0.55 * noise(cx * 3.7 + 4, cy * 3.7, far * 19))
	return strand ^ 1.4 * step(0.18, 0.5, far) * step(0.98, 0.68, far + 0.12 * noise(cx * 4, cy * 4, 3))
end

-- Затмение: тёмный круг, вокруг него корона. Две картинки: сам круг и его свет.
local LIMB = 0.6
function Art.disc(x, y)
	return step(LIMB + 0.012, LIMB - 0.012, math.sqrt(x * x + y * y))
end
function Art.corona(x, y)
	local far, angle = math.sqrt(x * x + y * y), math.atan2(y, x)
	local cx, cy = math.cos(angle), math.sin(angle)
	if far < LIMB then -- по тёмному кругу идут раскалённые трещины, к краю он светлеет
		local vein = crackle(x * 4.2 + 3.7 + 0.2 * noise(x * 5, y * 5, 1), y * 4.2 + 8.1)
		return clamp(math.exp(-vein * 26) * (0.25 + 0.5 * cloud(x * 2, y * 2, 4)) + math.exp((far - LIMB) * 17) * 0.85)
	end
	local out = (far - LIMB) / (1 - LIMB)
	local tongue = clamp(0.4 + 0.85 * noise(cx * 4.5, cy * 4.5, 3.1 - out * 0.7) + 0.4 * noise(cx * 11, cy * 11, 8 - out))
	return clamp(math.exp(-out * (9 - 7 * tongue)) * (0.55 + 0.6 * tongue)) * step(1, 0.6, out)
end

-- Огненный клык остриём вверх, корень тает.
function Art.fang(x, y)
	local along = (y + 1) / 2
	local bend = 0.3 * (1 - along) ^ 2 - 0.05 -- остриё загнуто
	local wide = 0.66 * along ^ 0.72 * (1 - 0.3 * along)
	local side = (x - bend) / math.max(0.015, wide)
	local far = math.abs(side)
	local strand = clamp(0.55 + 0.8 * noise(x * 6, along * 1.6, 2.9))
	local root = step(1, 0.5, along + 0.22 * noise(x * 5, 1.4))
	local heat = clamp(0.95 - along * 0.9 + 0.7 * math.exp(-((side + 0.72) / 0.2) ^ 2) + (strand - 0.5) * 0.4)
	return step(1.06, 0.9, far) * (0.62 + 0.38 * strand) * root, heat
end

-- Язык огня, 16 кадров: вспыхнул, рвётся на пряди, истаял. age от 0 до 1.
function Art.flame(x, y, age)
	local rise = (1 - y) / 2 -- 0 внизу, 1 вверху
	local bend = 0.22 * noise(rise * 2.2 - age * 2.4, 3.3) * rise
	local wide = (0.24 + 0.5 * (1 - rise) ^ 0.7) * math.min(1, 0.45 + age * 3) * math.min(1, rise * 5 + 0.25)
	local shape = 1 - math.abs(x - bend) / wide
	local eat = cloud(x * 2.4 + 5, y * 2 + age * 3.2, age * 1.3) -- шум ползёт вверх и съедает пламя
	local left = shape * 1.25 - eat * (0.5 + age * 1.1) - rise * (0.25 + age * 0.35) - math.max(0, age - 0.55) * 1.3 + 0.38 - math.max(0, 0.3 - rise) * 2.6
	return step(0, 0.3, left) * step(1, 0.85, math.abs(y)) * step(1, 0.85, math.abs(x)), step(0.12, 0.85, left)
end

-- Бегущая вода для лент: бесшовно вдоль, прозрачное тело из тонких струй, по краям пена.
function Art.stream(x, y)
	local turn = y * math.pi
	local cx, cy = math.cos(turn), math.sin(turn)
	local strand = clamp(0.5 + 0.95 * noise(x * 7 + 11, cx * 0.7, cy * 0.7) + 0.55 * noise(x * 17, cx * 1.4 + 4, cy * 1.4))
	local edge = 0.8 + 0.17 * noise(cx * 1.8 + 6, cy * 1.8, if x > 0 then 3 else 8)
	local side = math.abs(x) / edge
	local foam = math.exp(-((side - 0.84) / 0.1) ^ 2) * clamp(0.5 + 1.1 * noise(cx * 3.4, cy * 3.4, if x > 0 then 12 else 17))
	return clamp(step(1, 0.84, side) * (0.3 + 0.7 * strand ^ 1.6) + foam), clamp(strand ^ 3 * 1.3 + foam)
end

-- Ледяное остриё вверх: две грани разной светлоты, белое ребро посередине и белая кромка.
function Art.shard(x, y)
	local along = (y + 1) / 2
	local wide = if along < 0.7 then 0.66 * (along / 0.7) ^ 0.85 else 0.66 * (1 - (along - 0.7) / 0.3) ^ 0.8
	local side = x / math.max(0.012, wide)
	local far = math.abs(side)
	local face = (if side < 0.12 then 0.75 else 0.3) * (if along > 0.7 then 0.65 else 1) + 0.25 * noise(x * 3, y * 6, 2.7)
	local line = math.exp(-((far - 0.9) / 0.08) ^ 2) + math.exp(-((side - 0.12) / 0.07) ^ 2)
	return step(1.03, 0.94, far) * clamp(0.5 + face * 0.4 + line * 0.5), clamp(face * 0.6 + line)
end

-- Водоворот: множество неровных рваных струй сходится к тёмной середине.
function Art.maelstrom(x, y)
	local far = math.sqrt(x * x + y * y)
	local angle = math.atan2(y, x) + 1.9 * math.log(far + 0.14)
	local cx, cy = math.cos(angle), math.sin(angle)
	local thick = 1 - math.abs(noise(cx * 5.3, cy * 5.3, far * 2.1)) * 3.2
	local thin = 1 - math.abs(noise(cx * 12 + 5, cy * 12, far * 4.3)) * 2.6
	local torn = clamp(0.6 + 1.3 * noise(cx * 2.3 + 9, cy * 2.3, far * 6))
	local foam = clamp(clamp(thick) ^ 3 * torn + 0.5 * clamp(thin) ^ 3)
	local rim = 0.9 + 0.12 * noise(cx * 4, cy * 4, 3)
	return step(0.06, 0.3, far) * step(rim, rim - 0.16, far) * clamp(0.34 + 0.2 * torn + foam), foam
end

-- Гребень волны для лент: бесшовно вдоль, верх слева. Рваный край с пеной, вниз стекают струи, над ним брызги.
function Art.crest(x, y)
	local turn, rise = y * math.pi, (1 - x) / 2
	local cx, cy = math.cos(turn), math.sin(turn)
	local under = 0.72 + 0.2 * noise(cx * 1.8, cy * 1.8, 2.2) + 0.13 * noise(cx * 5.2, cy * 5.2, 7.7) - rise
	if under < 0 then
		return step(0.66, 0.8, cloud(cx * 7, cy * 7, rise * 11)) * math.exp(under * 7) * step(1, 0.9, rise), 1
	end
	local strand = clamp(0.5 + 1.05 * noise(cx * 5.5, cy * 5.5, rise * 1.2) + 0.55 * noise(cx * 13, cy * 13, rise * 2.4))
	local foam = math.exp(-under * 10) * (0.55 + 0.7 * cloud(cx * 6, cy * 6, rise * 6))
	return clamp(step(0, 0.03, under) * (0.34 + 0.6 * strand ^ 1.5) * step(0, 0.3, rise) + foam), clamp(strand ^ 3 * 0.9 + foam * 1.3)
end

-- Капля: круглая спереди, сзади острый хвост.
function Art.drop(x, y)
	local along = (y + 1) / 2
	local wide = if along < 0.3 then math.sqrt(math.max(0, 1 - ((0.3 - along) / 0.26) ^ 2)) * 0.42 else 0.42 * (1 - (along - 0.3) / 0.7) ^ 1.3
	local far = math.abs(x) / math.max(0.01, wide)
	return step(1.1, 0.7, far) * step(0.02, 0.08, along), clamp(1.2 - far) * clamp(1.3 - along)
end

-- Сторона картинки в точках. Чем крупнее её показывают, тем больше.
local SIDES = {
	dot = 64,
	ember = 64,
	star = 128,
	tear = 128,
	needle = 64,
	thread = 32,
	slash = 256,
	flow = 128,
	whirl = 256,
	smoke = 128,
	ring = 256,
	burst = 256,
	crack = 256,
	vortex = 256,
	disc = 128,
	corona = 256,
	fang = 128,
	flame = 256,
	stream = 128,
	shard = 128,
	maelstrom = 384,
	crest = 256,
	drop = 64,
}
local WET = { stream = true, shard = true, maelstrom = true, crest = true, drop = true }
local FRAMES = 4 -- у пламени кадры стоят сеткой 4 на 4

-- Белая картинка, у которой нарисована видимость и, если есть, жар. rest: дать кадру отдохнуть.
local function draw(name: string, rest: () -> ()): buffer
	local side, look = SIDES[name], (Art :: any)[name]
	local pixels = buffer.create(side * side * 4)
	local cell = if name == "flame" then side // FRAMES else side
	for row = 0, side - 1 do
		if row % 4 == 0 then
			rest()
		end
		local y = (row % cell + 0.5) / cell * 2 - 1
		for column = 0, side - 1 do
			local x = (column % cell + 0.5) / cell * 2 - 1
			local seen, heat
			if cell == side then
				seen, heat = look(x, y)
			else
				seen, heat = look(x, y, (row // cell * FRAMES + column // cell) / (FRAMES * FRAMES - 1))
			end
			local cold = 1 - (heat or 1)
			local red, green, blue = 255, 255 - math.floor(cold * 165), 255 - math.floor(cold * 215)
			if WET[name] then
				red, green, blue = 255 - math.floor(cold * 225), 255 - math.floor(cold * 110), 255
			end
			local alpha = math.floor(math.clamp(seen, 0, 1) * 255 + 0.5)
			buffer.writeu32(pixels, (row * side + column) * 4, red + green * 0x100 + blue * 0x10000 + alpha * 0x1000000)
		end
	end
	return pixels
end

return { draw = draw, sides = SIDES }
