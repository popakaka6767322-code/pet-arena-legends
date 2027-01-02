--!native
--!optimize 2
-- Текстуры существ и предметов: цвет, рельеф, блеск, металл и свечение. Лежат сжатыми на сервере в Skins, картинки собираются на устройстве игрока.
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Picture = require(ReplicatedStorage.Shared.Picture)

local Skin = {}

local STORED = 1024 -- сторона записанной картинки с цветом, у предметов бывает меньше; рельеф вдвое меньше, остальное вчетверо
-- На телефоне памяти и скорости меньше, а экран мал: картинки вдвое мельче.
local POINTS = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then 4 else 8
local GLOW = 2 -- во сколько раз раскалённые места ярче обычных
local BRIGHTNESS = vector.create(0.3, 0.59, 0.11)

-- Каналы картинок: шаг округления (такой же в models/src/hq_export.py) и вклад в красный, зелёный и синий.
local GRAY = { { quality = 2.5, axis = vector.one } }
local SNOW = { { quality = 6, axis = vector.one } }
local RELIEF = {
	{ quality = 2.6, axis = vector.create(1, 0, 0) },
	{ quality = 2.6, axis = vector.create(0, 1, 0) },
}
Skin.COLOR = { -- яркость, синева, краснота
	{ quality = 2, axis = vector.one },
	{ quality = 4.5, axis = vector.create(0, -0.344, 1.772) },
	{ quality = 4.5, axis = vector.create(1.402, -0.714, 0) },
}

local PAUSE = 0.01 -- столько секунд каждого кадра считаем, остальное время кадра у игры

-- Собираем несколько существ сразу, а время кадра у них общее. time() меняется раз в кадр.
local frame, since = -1, 0
function Skin.rest()
	while true do
		if time() ~= frame then
			frame, since = time(), os.clock()
		end
		if os.clock() - since < PAUSE then
			return
		end
		task.wait()
	end
end
local rest = Skin.rest

-- Память под сетки и живые картинки общая. Не хватило: соседняя сборка скоро отдаст свою, поэтому ждём до 5 секунд.
function Skin.claim(make: () -> any): any
	local made = make()
	for _ = 1, 10 do
		if made then
			break
		end
		task.wait(0.5)
		made = make()
	end
	return made
end

local function draw(pixels: buffer): EditableImage
	local side = math.sqrt(buffer.len(pixels) / 4)
	local size = Vector2.new(side, side)
	local picture = Skin.claim(function()
		return AssetService:CreateEditableImage({ Size = size })
	end)
	assert(picture, "кончилась память под картинки")
	picture:WritePixelsBuffer(Vector2.zero, size, pixels)
	return picture
end

-- Второй ответ: запеклась ли. Незапечённую картинку ленты и частицы не показывают.
function Skin.image(pixels: buffer): (Content, boolean)
	local picture = draw(pixels)
	-- как и сетки: готовую картинку «запекаем», рабочую копию удаляем
	local ok, result, content = pcall(function()
		return AssetService:CreateDataModelContentAsync(Content.fromObject(picture))
	end)
	if ok and result == (Enum :: any).CreateContentResult.Success then
		picture:Destroy()
		return content, true
	end
	return Content.fromObject(picture), false
end

-- Картинка интерфейса из models/src/ui/pack.py: сначала записана прозрачность всех точек, за ней цвет.
function Skin.art(packed: buffer, side: number): Content
	local data, count = EncodingService:DecompressBuffer(packed, Enum.CompressionAlgorithm.Zstd), side * side
	local pixels = Picture.decode(data, count, side, 8, Skin.COLOR, rest)
	for index = 0, count - 1 do
		if index % 8192 == 0 then
			rest()
		end
		buffer.writeu8(pixels, index * 4 + 3, buffer.readu8(data, index))
	end
	return (Skin.image(pixels))
end

-- Кадры огня из models/src/fx/fireart.py. Записано, насколько точка видна, сколько в ней жара и как освещён дым, а цвет получается тут.
local FIRE = { -- { каналы } для Picture.decode: красный, зелёный и синий это видимость, жар и дым
	{ quality = 2.5, axis = vector.create(1, 0, 0) },
	{ quality = 2.2, axis = vector.create(0, 1, 0) },
	{ quality = 4, axis = vector.create(0, 0, 1) },
}
local HEAT = { { 0, 0, 0, 0 }, { 0.1, 48, 10, 4 }, { 0.26, 146, 48, 14 }, { 0.44, 232, 112, 30 }, { 0.64, 255, 178, 66 }, { 0.88, 255, 240, 192 }, { 1, 255, 252, 232 } }
local SMOKE = { 0.30, 0.265, 0.25 }
-- У воды вместо жара белизна: от синей глубины до пены.
Skin.WATER = { { 0, 4, 34, 56 }, { 0.22, 10, 84, 116 }, { 0.42, 28, 146, 176 }, { 0.62, 112, 212, 224 }, { 0.82, 212, 244, 248 }, { 1, 255, 255, 255 } }
function Skin.fire(packed: buffer, side: number, tones: { { number } }?): Content
	local HEAT = tones or HEAT
	local data = EncodingService:DecompressBuffer(packed, Enum.CompressionAlgorithm.Zstd)
	local pixels = Picture.decode(data, 0, side, POINTS, FIRE, rest)
	local red, green, blue, at = table.create(256), table.create(256), table.create(256), 1
	for heat = 0, 255 do
		while heat / 255 > HEAT[at + 1][1] do
			at += 1
		end
		local low, high = HEAT[at], HEAT[at + 1]
		local part = (heat / 255 - low[1]) / (high[1] - low[1])
		red[heat + 1], green[heat + 1], blue[heat + 1] = low[2] + (high[2] - low[2]) * part, low[3] + (high[3] - low[3]) * part, low[4] + (high[4] - low[4]) * part
	end
	for index = 0, buffer.len(pixels) / 4 - 1 do
		if index % 8192 == 0 then
			rest()
		end
		local seen, heat, smoke = math.max(0, buffer.readu8(pixels, index * 4) - 2), buffer.readu8(pixels, index * 4 + 1) + 1, buffer.readu8(pixels, index * 4 + 2)
		local r, g, b = math.min(255, red[heat] + smoke * SMOKE[1]) // 1, math.min(255, green[heat] + smoke * SMOKE[2]) // 1, math.min(255, blue[heat] + smoke * SMOKE[3]) // 1
		buffer.writeu32(pixels, index * 4, r + g * 256 + b * 65536 + seen * 16777216)
	end
	return (Skin.image(pixels))
end

-- Окрас из магазина: чем светлее место у существа, тем светлее новый цвет. middle: обычная яркость этого существа.
function Skin.shade(light: number, paint, middle: number): Color3
	local level, mid = math.clamp(light / middle - 0.5, 0, 1), Color3.fromHex(paint.mid)
	return if level < 0.5
		then Color3.fromHex(paint.dark):Lerp(mid, level * 2)
		else mid:Lerp(Color3.fromHex(paint.light), level * 2 - 1)
end

-- Цвет для каждой яркости от 0 до 255: шкура и раскалённые места.
local function palette(paint, middle: number)
	local skin, hot, glow = {}, {}, Color3.fromHex(paint.glow)
	for level = 0, 255 do
		local light = level / 255
		local fire = if light < 0.5
			then Color3.new():Lerp(glow, 0.3 + light * 1.4)
			else glow:Lerp(Color3.new(1, 1, 1), light - 0.5)
		local fur = Skin.shade((light + middle) / 2, paint, middle) -- у картинок светлого и тёмного больше, поэтому мягче
		skin[level] = vector.create(fur.R, fur.G, fur.B) * 255
		hot[level] = vector.create(fire.R, fire.G, fire.B) * 255
	end
	return skin, hot
end

-- Красит цветную картинку под окрас. Где светится, там цвет огня из окраса.
local function dye(pixels: buffer, glow: buffer, side: number, paint, middle: number)
	local skin, hot = palette(paint, middle)
	for y = 0, side - 1 do
		rest()
		for x = 0, side - 1 do
			local place = (y * side + x) * 4
			local old = vector.create(
				buffer.readu8(pixels, place),
				buffer.readu8(pixels, place + 1),
				buffer.readu8(pixels, place + 2)
			)
			local level = vector.dot(old, BRIGHTNESS) // 1
			local fire = math.min(buffer.readu8(glow, (y // 4 * side // 4 + x // 4) * 4) / 170, 1)
			local new = skin[level] * (1 - fire) + hot[level] * fire
			new += (old - new) * paint.keep
			buffer.writeu8(pixels, place, new.x)
			buffer.writeu8(pixels, place + 1, new.y)
			buffer.writeu8(pixels, place + 2, new.z)
		end
	end
end

-- Поворот цвета на turn градусов при той же яркости: так выглядят сияющие.
local function rotation(turn: number): (vector, vector, vector)
	local c, s = math.cos(math.rad(turn)), math.sin(math.rad(turn))
	local rest = BRIGHTNESS * (1 - c)
	return rest + vector.create(c - 0.3 * s, -0.59 * s, 0.89 * s),
		rest + vector.create(0.143 * s, c + 0.14 * s, -0.283 * s),
		rest + vector.create(-0.7 * s, 0.59 * s, c + 0.11 * s)
end

function Skin.turn(color: Color3, turn: number): Color3
	local red, green, blue = rotation(turn)
	local old = vector.create(color.R, color.G, color.B)
	local new = vector.clamp(vector.create(vector.dot(red, old), vector.dot(green, old), vector.dot(blue, old)), vector.zero, vector.one)
	return Color3.new(new.x, new.y, new.z)
end

local function turnAll(pixels: buffer, turn: number)
	local red, green, blue = rotation(turn)
	for place = 0, buffer.len(pixels) - 4, 4 do
		if place % 4096 == 0 then
			rest()
		end
		local old = vector.create(buffer.readu8(pixels, place), buffer.readu8(pixels, place + 1), buffer.readu8(pixels, place + 2))
		buffer.writeu8(pixels, place, math.clamp(vector.dot(red, old), 0, 255))
		buffer.writeu8(pixels, place + 1, math.clamp(vector.dot(green, old), 0, 255))
		buffer.writeu8(pixels, place + 2, math.clamp(vector.dot(blue, old), 0, 255))
	end
end

-- Снег на предмете: snow, где он лежит, картинка вдвое мельче цветной.
local function whiten(pixels: buffer, snow: buffer, side: number, white: Color3)
	local color = vector.create(white.R, white.G, white.B) * 255
	for y = 0, side - 1 do
		rest()
		for x = 0, side - 1 do
			local cover = buffer.readu8(snow, (y // 2 * side // 2 + x // 2) * 4) / 270
			if cover > 0.03 then
				local place = (y * side + x) * 4
				local old = vector.create(
					buffer.readu8(pixels, place),
					buffer.readu8(pixels, place + 1),
					buffer.readu8(pixels, place + 2)
				)
				local new = old + (color - old) * cover
				buffer.writeu8(pixels, place, new.x)
				buffer.writeu8(pixels, place + 1, new.y)
				buffer.writeu8(pixels, place + 2, new.z)
			end
		end
	end
end

-- Рельеф: записаны наклоны вправо и вверх, третье число восстанавливаем.
local function deepen(pixels: buffer)
	for place = 0, buffer.len(pixels) - 4, 4 do
		if place % 8192 == 0 then
			rest()
		end
		local x, y = buffer.readu8(pixels, place) / 127.5 - 1, buffer.readu8(pixels, place + 1) / 127.5 - 1
		buffer.writeu8(pixels, place + 2, math.sqrt(math.max(0, 1 - x * x - y * y)) * 127.5 + 127.5)
	end
end

-- Покрытие из запечённых картинок Roblox пока собирает только в бета-режиме Studio «Mixed Content for CreateSurfaceAppearanceAsync».
-- Пробуем один раз на крошечной картинке. Где нельзя, покрытие держится на живых картинках.
local mixes: boolean?
local function canMix(): boolean
	if mixes == nil then
		mixes = pcall(function()
			AssetService:CreateSurfaceAppearanceAsync({ ColorMap = (Skin.image(buffer.create(8 * 8 * 4))) })
		end)
	end
	return mixes :: boolean
end

-- Память под живые картинки и сетки общая, и в Studio она тоже ограничена: замер в версии 0.751 дал около 84 МБ.
-- У игроков, по отзывам разработчиков, бывает и 32. Сетка, пока собирается, занимает около 10 МБ, поэтому картинкам отдаём не больше:
local ROOM = 16e6
-- shortcut: картинки существ вдвое мельче, а предметам хватает одного цвета. Уйдёт само, когда Roblox откроет эту бету всем.
local used = 0

-- Освобождает живые картинки заготовки, которую выбросили.
function Skin.free(pictures: { EditableImage })
	for _, picture in pictures do
		used -= picture.Size.X * picture.Size.Y * 4
		picture:Destroy()
	end
end

-- Чем покрыть сетку: surface (цвет, рельеф, блеск, свечение), иначе texture (только цвет).
-- Нет ни того, ни другого: красим точки самой сетки цветами из pixels. pictures: живые картинки, которые держит surface.
local function coverOf(data: buffer, body, paint)
	local info = body.skin
	local live = not canMix()
	local full = not live or (body.walk ~= nil and used < ROOM)
	local points = if live and full then 4 else POINTS
	local layers: { [string]: buffer }, at, stored = {}, 0, info.side or STORED
	for _, map in { "EmissiveMask", "RoughnessMap", if info.metal then "MetalnessMap" else nil } do
		layers[map], at = Picture.decode(data, at, stored // 4, points, GRAY, rest)
	end
	layers.NormalMap, at = Picture.decode(data, at, stored // 2, points, RELIEF, rest)
	deepen(layers.NormalMap)
	layers.ColorMap, at = Picture.decode(data, at, stored, points, Skin.COLOR, rest)
	if paint and paint.white then
		if info.snow then
			whiten(layers.ColorMap, (Picture.decode(data, at, stored // 2, points, SNOW, rest)), stored // 8 * points, paint.white)
		end
	elseif paint and paint.turn then
		turnAll(layers.ColorMap, paint.turn)
	elseif paint then
		dye(layers.ColorMap, layers.EmissiveMask, stored // 8 * points, paint, info.middle)
	end
	local cover = { pixels = layers.ColorMap, pictures = {} } :: any
	local ok, problem = pcall(function()
		if not full then
			return
		end
		local maps = {}
		for map, pixels in layers do
			if live then
				local picture = draw(pixels)
				used += buffer.len(pixels)
				table.insert(cover.pictures, picture)
				maps[map] = Content.fromObject(picture)
			else
				maps[map] = Skin.image(pixels)
			end
		end
		local surface = AssetService:CreateSurfaceAppearanceAsync(maps)
		surface.EmissiveStrength = GLOW
		cover.surface = surface
	end)
	if not ok then
		warn("Покрытие не собралось, оставляю один цвет.", problem)
		Skin.free(cover.pictures)
		cover.pictures = {}
	end
	if not cover.surface then
		ok, problem = pcall(function()
			cover.texture = Skin.image(layers.ColorMap)
		end)
		if not ok then
			warn("Картинка не собралась, крашу саму сетку.", problem)
		end
	end
	return cover
end

-- Просит у сервера сетки и картинки существа или предмета. Ждёт, пока придут.
function Skin.fetch(name: string): string
	return assert(ReplicatedStorage.SkinFunction:InvokeServer(name), "сервер не дал текстуры")
end

-- Всё для сборки существа с текстурами, по порядку data.meshes. text: ответ Skin.fetch, decode: перевод текста в байты.
-- Вторым возвращает живые картинки: их надо освободить через Skin.free, когда заготовка не нужна.
function Skin.open(text: string, data, paint, decode: (string) -> buffer)
	local pieces = string.split(text, "|") -- сетки по порядку, последними картинки
	local function open(index: number): buffer
		return EncodingService:DecompressBuffer(decode(pieces[index]), Enum.CompressionAlgorithm.Zstd)
	end
	local cover = coverOf(open(#pieces), data, paint)
	local pixels, forms = cover.pixels, {}
	local side = math.sqrt(buffer.len(pixels) / 4)
	for index, info in data.meshes do
		local form = Picture.mesh(open(index), info)
		form.surface, form.texture = cover.surface, cover.texture
		if not cover.surface and not cover.texture then
			form.colors = {}
			for corner, place in form.uvs do
				local x, y = place.X * side // 1, place.Y * side // 1
				local at = (math.min(y, side - 1) * side + math.min(x, side - 1)) * 4
				form.colors[corner] =
					Color3.fromRGB(buffer.readu8(pixels, at), buffer.readu8(pixels, at + 1), buffer.readu8(pixels, at + 2))
			end
		end
		forms[index] = form
	end
	return forms, cover.pictures
end

return Skin
