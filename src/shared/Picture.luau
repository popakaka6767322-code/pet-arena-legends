--!native
--!optimize 2
-- Распаковка картинок и сеток для существ с текстурами.
-- Картинки готовит models/src/codec.py: блоки 8×8 точек, косинусное преобразование. Сетки: models/src/gamekit.py. Сверху zstd.
local Picture = {}

-- Порядок частот в блоке: змейкой от плавных к мелким.
local ZIGZAG = {}
for diagonal = 0, 14 do
	for step = math.max(0, diagonal - 7), math.min(7, diagonal) do
		local row, column = diagonal - step, step
		if diagonal % 2 == 0 then
			row, column = column, row
		end
		table.insert(ZIGZAG, row * 8 + column)
	end
end

local WAVES = { [8] = {}, [4] = {} } -- [точек на блок][частота * 8 + точка + 1] = вес
for size, waves in WAVES do
	for frequency = 0, 7 do
		for point = 0, 7 do
			waves[frequency * 8 + point + 1] = (if frequency == 0 then math.sqrt(1 / 8) else 0.5)
				* math.cos((2 * point + 1) * frequency * math.pi / size / 2)
		end
	end
end

-- Шаг округления: чем мельче частота, тем он грубее.
local function steps(quality: number): { number }
	local result = table.create(64)
	for index, place in ZIGZAG do
		local u, v = place % 8, place // 8
		result[index] = 8 * quality * (1 + 0.28 * (u + v) + 0.045 * (u * u + v * v))
	end
	result[1] = 4 * quality -- общий цвет блока точнее всего, иначе видны квадратики
	return result
end

-- Квадратная картинка со стороной side в буфере RGBA. Каналов до трёх, все одного размера.
-- size: сколько точек делать из блока 8×8. При 4 картинка выходит вдвое меньше и собирается вчетверо быстрее.
-- channels: у каждого шаг округления quality и axis, как он складывается в красный, зелёный и синий.
-- Три цвета считаются разом одним вектором: так в несколько раз быстрее, чем по каналам.
-- rest() зовётся между рядами, чтобы игра не замирала. Возвращает место в data сразу после картинки.
function Picture.decode(data: buffer, at: number, side: number, size: number, channels, rest: () -> ()): (buffer, number)
	local columns, blocks, line = side // 8, side * side // 64, side // 8 * size * 4
	local pixels, waves = buffer.create(line * line // 4), WAVES[size]
	local sources = {}
	for index, channel in channels do
		local longest = 0
		for block = 0, blocks - 1 do
			longest = math.max(longest, buffer.readu8(data, at + block))
		end
		local scale = steps(channel.quality)
		for frequency, step in scale do
			scale[frequency] = channel.axis * step :: any
		end
		sources[index] = { counts = at, levels = at + blocks, scale = scale }
		at += blocks * (longest + 1)
	end
	local middle, low, high = vector.one * 128.5, vector.zero, vector.one * 255
	local half = table.create(64, vector.zero) -- [частота по вертикали * 8 + точка по горизонтали + 1]
	for block = 0, blocks - 1 do
		if block % columns == 0 then
			rest()
		end
		local used = 0 -- какие частоты по вертикали есть в блоке
		for _, source in sources do
			local scale, from = source.scale, source.levels + block
			for index = 1, buffer.readu8(data, source.counts + block) do
				local level = buffer.readi8(data, from)
				from += blocks
				local place = ZIGZAG[index]
				if level ~= 0 and place // 8 < size and place % 8 < size then
					local row, wave, value = place // 8, place % 8 * 8, scale[index] * level
					local base, bit = row * 8, bit32.lshift(1, row)
					if bit32.btest(used, bit) then
						for point = 1, size do
							half[base + point] += value * waves[wave + point]
						end
					else
						used += bit
						for point = 1, size do
							half[base + point] = value * waves[wave + point]
						end
					end
				end
			end
		end
		local place = block // columns * size * line + block % columns * size * 4
		if used <= 1 then -- блок меняется только по горизонтали или весь одного цвета
			for x = 1, size do
				local color = middle + (if used == 1 then half[x] * waves[1] else low)
				color = vector.clamp(color, low, high)
				local whole = color.x // 1 + color.y // 1 * 256 + color.z // 1 * 65536 + 4278190080
				for y = 0, size - 1 do
					buffer.writeu32(pixels, place + y * line, whole)
				end
				place += 4
			end
		else
			for y = 1, size do
				for x = 1, size do
					local color, rows, wave = middle, used, x
					local row = y
					while rows > 0 do
						if rows % 2 == 1 then
							color += half[wave] * waves[row]
						end
						rows //= 2
						wave += 8
						row += 8
					end
					color = vector.clamp(color, low, high)
					buffer.writeu32(
						pixels,
						place + x * 4 - 4,
						color.x // 1 + color.y // 1 * 256 + color.z // 1 * 65536 + 4278190080
					)
				end
				place += line
			end
		end
	end
	return pixels, at
end

-- Числа по два байта: сперва все младшие байты, потом все старшие, по столбцам.
local function words(data: buffer, at: number, count: number, columns: number): ({ number }, number)
	local result, high = table.create(count * columns, 0), at + count * columns
	for column = 0, columns - 1 do
		for index = 0, count - 1 do
			local place = column * count + index
			result[index * columns + column + 1] = buffer.readu8(data, at + place) + buffer.readu8(data, high + place) * 256
		end
	end
	return result, high + count * columns
end

-- Номера записаны как «на сколько меньше следующего нового».
local function numbers(data: buffer, at: number, count: number): ({ number }, number)
	local result, after = words(data, at, count, 1)
	local new = 1
	for index, back in result do
		result[index] = new - back
		new = math.max(new, new - back + 1)
	end
	return result, after
end

-- Сетка существа: места точек, развёртка, треугольники (номера точек и номера углов развёртки), кости и их веса.
function Picture.mesh(data: buffer, info)
	local count = info.verts
	local steps3, steps2, at
	steps3, at = words(data, 0, count, 3)
	steps2, at = words(data, at, info.corners, 2)
	local faces, corners
	faces, at = numbers(data, at, info.tris * 3)
	corners, at = numbers(data, at, info.tris * 3)
	local signed = function(value: number): number
		return if value > 32767 then value - 65536 else value
	end
	local places, spot = table.create(count), Vector3.zero
	for index = 1, count do -- места записаны как сдвиг от прошлой точки
		spot += Vector3.new(signed(steps3[index * 3 - 2]), signed(steps3[index * 3 - 1]), signed(steps3[index * 3]))
		places[index] = spot / 500
	end
	local uvs, x, y = table.create(info.corners), 0, 0
	for index = 1, info.corners do
		x += signed(steps2[index * 2 - 1])
		y += signed(steps2[index * 2])
		uvs[index] = Vector2.new(x, y) / 4096
	end
	local ids, weights = table.create(count * 4, 0), table.create(count * 4, 0)
	for slot = 0, 3 do
		for index = 0, count - 1 do
			ids[index * 4 + slot + 1] = buffer.readu8(data, at + slot * count + index) + 1
			weights[index * 4 + slot + 1] = buffer.readu8(data, at + (slot + 4) * count + index) / 16
		end
	end
	return { places = places, uvs = uvs, faces = faces, corners = corners, ids = ids, weights = weights }
end

return Picture
