-- Огонь: оскал, рёв раскалывает небо и арену, прыжок над разломом, удар с высоты, стихия стоит в воронке.
-- Полёт: секунда, доля пути, высота, наклон. Между строками путь плавный.
local FLIGHT = { { 1.5, 0, 0, 0 }, { 1.7, 0.24, 5, 34 }, { 1.95, 0.45, 8.6, 22 }, { 2.27, 0.58, 9.4, -6 } }
local HIT, LONG = 2.5, 3.9

local Glow = require(script.Parent.Parent.Glow)
local Wolf = require(script.Parent.Parent.Powers.AshWolf)

return function(s)
	local kit, spot, within, smooth, show, flame, lamp = s.kit, s.spot, s.within, s.smooth, s.show, s.flame, s.lamp
	local actor, target, far, way, size, matter = s.actor, s.target, s.far, s.way, s.size, s.matter
	local wolf = actor.species == "AshWolf" -- у него для сцены своё движение
	local glow = wolf and Glow.ready() -- и свой огонь
	if glow then
		flame = function(at: CFrame, wide: number, tall: number, seconds: number, wait: number?, lean: number?)
			local left = LONG - s.clock() - (wait or 0) -- на арене после сцены гореть не должно
			Wolf.tongue(at, 3.2 * wide, 5.4 * tall, math.clamp(left, 0.1, seconds), wait, lean)
		end
	end
	local stone = Color3.fromHex("6E5B54")
	s.hot.plate = stone
	local slabs = table.clone(matter)
	slabs.plate = stone
	local ash = s.smoke
	ash.plate, ash.color, ash.light = Color3.fromHex("2A2220"), Color3.fromHex("241C1A"), Color3.fromHex("4A3A34")

	local land = far - 2.7 * size -- лапы попадают туда, где стоит враг
	local bulk = math.max(0, target:front() - 2) * 0.8 -- крупного врага камера обходит шире
	local low = spot(far + 1.5, 1, 5.5 * math.max(1, size * 0.8) + bulk)
	local peak = spot(land * 0.53, 9.4 + 2.6 * size, 0)
	local flung = spot(far + 6 * size, 0, -5.5 * size)

	local function flight(time: number): (number, number, number)
		if time >= HIT then
			return 1, 0, -40 * (1 - within(time, HIT, HIT + 0.09))
		elseif time >= 2.27 then
			local fall = within(time, 2.27, HIT) ^ 1.7
			return 0.58 + 0.42 * fall, 9.4 * (1 - fall), -6 - 44 * math.min(1, within(time, 2.27, HIT) * 2.2)
		end
		local row = 1
		while row < 3 and time > FLIGHT[row + 1][1] do
			row += 1
		end
		local a, b = FLIGHT[row], FLIGHT[row + 1]
		local before, after = FLIGHT[math.max(1, row - 1)], FLIGHT[math.min(4, row + 2)]
		local t = within(time, a[1], b[1])
		local function through(column: number): number
			local p, q, r, v = before[column], a[column], b[column], after[column]
			return 0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - v) * t * t + (3 * q - p - 3 * r + v) * t * t * t)
		end
		return through(2), math.max(0, through(3)), through(4)
	end
	local function body(): Vector3
		return actor.cframe * Vector3.new(0, 2.6 * size, 0)
	end

	local plan = {
		{ 0, function() -- оскал
			actor:play(if wolf then "Scene" else "Buff")
			s.play("storm", 0.6)
			kit.crack(spot(2, 0.2, 0), matter, 5 * size, 1.4)
			s.shine(2.5, 0.9)
			lamp(spot(4.5, 0.6, 1.5), 16, 2.5, 0.1, 1.3)
			s.sparks(spot(0, 0, -1), 22, 4 * size, 0.75, 0.05)
		end },
		{ 0.75, function() -- рёв: небо раскаляется
			s.play("aura", 0.5)
			s.ripple(spot(0, 0.2, 0), 11 * size, 0.6)
			lamp(spot(1, 6, 0), 34, 3, 0.8, 2.6)
			if glow then
				Wolf.howl(function()
					return actor.cframe
				end, actor:height(), size, 0.85)
			end
		end },
		{ 1.08, function() -- разломы бегут к врагу
			s.play("slam", 0.7)
			kit.shake(0.8)
			s.rift(spot(2.4, 0, 0), 0, far + 1, 1.25, 0.3)
			s.rift(spot(1.6, 0, 1), math.rad(-34), 11, 0.9, 0.36, 0.04)
			s.rift(spot(1.6, 0, -1), math.rad(38), 12, 0.95, 0.36, 0.05)
			for index = 1, 9 do
				local side = if index % 2 == 0 then 1 else -1
				local at = spot(3 + index * far / 10, 0.2, side * (1 + math.random() * 1.4))
				s.chunk(at, Vector3.new(0, 7 + math.random() * 5, side * (1.5 + math.random() * 2)) + way * 2, 0.45 + math.random() * 0.45, 0.85, index * 0.026, false, nil, slabs)
			end
			for index = 1, 3 do
				lamp(spot(index * far / 4 + 1, 1.2, 0.5), 18, 4, 1.1 + index * 0.05, HIT)
			end
			target:play("Hit", 0.7)
		end },
		{ 1.42, function() -- прыжок, из разлома бьёт лава
			s.play("burst", 0.8)
			for index = 1, 6 do
				local at = CFrame.new(spot(1 + index * far / 7.5, 0, if index % 2 == 0 then 1.9 else -1.6))
				flame(at, 0.7 + math.random() * 0.4, 1.1 + math.random() * 0.8, 0.95, 0.05 + index * 0.07)
			end
		end },
		{ 1.5, function()
			local at = spot(0, 0.2, 0)
			kit.wave(CFrame.new(at), matter, 8 * size, 0.45)
			kit.debris(at + Vector3.yAxis, at.Y, matter, 12, 9)
			kit.puff(at, ash, 14, 2, 12, 3)
		end },
		{ 1.78, function()
			if not wolf then
				s.strike(HIT)
			end
		end },
		{ 2.27, function() -- камнем вниз в огненном коконе
			s.play("bolt", 0.6)
			if glow then
				Wolf.dash(function()
					return actor.cframe
				end, actor:height(), 1.6 * size, HIT - 2.27)
			end
			for index = 1, if glow then 0 else 6 do
				local angle, wide = (if way.X > 0 then 1 else -1) * math.pi / 2 + (index - 3.5) * 0.78, 0.5 + math.random() * 0.3
				show("Flame", s.hot, HIT - 2.27, function(t)
					local chest = actor.cframe * CFrame.new(0, 2.6 * size, -1.2 * size)
					local fall = (spot(land, 0, 0) - spot(land * 0.58, 9.4, 0)).Unit
					local back = CFrame.lookAt(chest.Position, chest.Position - fall) * CFrame.Angles(-math.pi / 2, 0, 0)
					return back * CFrame.Angles(0, angle, 0) * CFrame.new(0, -1.5 * size, 0.35 * size) * CFrame.Angles(0.36, s.clock() // (1 / 14) * 2.4, 0),
						Vector3.new(wide, (0.6 + wide) * 1.5 * math.min(1, t * 3), wide) * size
				end)
			end
		end },
		{ HIT, function()
			local at = spot(far, 0.1, 0)
			s.play("slam", 0.55)
			s.play("burst", 0.6)
			kit.shake(1.5)
			s.crater(at, size, 3)
			for index = 1, 7 do
				s.rift(at + kit.around(index * 0.9, 3.6 * size), -index * 0.9 - math.pi / 2 + (if way.X > 0 then 0 else math.pi), 7 + math.random() * 5, 0.8, 0.2)
			end
			if glow then
				Wolf.erupt(at, 7 * size)
			end
			s.ripple(at + Vector3.yAxis * 0.2, 34, 0.8)
			s.ripple(at + Vector3.yAxis * 0.6, 22, 0.6, 0.06)
			-- столб лавы и венец языков вокруг него
			flame(CFrame.new(at), 2.6 * size, 3.8, 0.85)
			flame(CFrame.new(at) * CFrame.Angles(0, 2, 0), 1.7 * size, 4.8, 0.7)
			for index = 1, 11 do
				local out = CFrame.new(at) * CFrame.Angles(0, index * 2 * math.pi / 11, 0)
				flame(out * CFrame.new(0, 0, 2.4 * size), 1.1 + math.random() * 0.7, 1.7 + math.random() * 1.1, 0.72 + math.random() * 0.2, 0, math.rad(34 + math.random() * 26))
			end
			for index = 1, 20 do
				local angle = index * 2.4
				local push = kit.around(angle, 5 + math.random() * 9, 13 + math.random() * 15)
				s.chunk(at + kit.around(angle, 2 + math.random() * 3), push, 0.5 + (index * 7 % 5) * 0.24, 1.5, 0, true, nil, slabs)
			end
			for index = 1, 14 do -- по арене волной встают плиты
				local out = kit.around(index * 2.4, 7.5 + index * 0.5)
				s.chunk(at + out, Vector3.yAxis * (9 + math.random() * 4) + out.Unit * 2, 0.7 + math.random() * 0.5, 0.95, 0.05 + index * 0.014, false, nil, slabs)
			end
			kit.debris(at + Vector3.yAxis * 2, at.Y, matter, 26, 17)
			kit.puff(at + Vector3.yAxis, ash, 26, 4.5, 24, 6)
			kit.puff(at + Vector3.yAxis * 2, matter, 26, 2.4, 26, 4)
			lamp(at + Vector3.yAxis * 4, 46, 9, HIT, HIT + 0.75)
			lamp(at + Vector3.yAxis * 1, 22, 5, HIT, LONG + 1)
		end },
		{ 3.08, function() -- встаёт в полный рост, за ним стена огня и пепельный вихрь
			for index = 1, 9 do
				local at = CFrame.new(spot(land - 5.5 * size - index % 3 * 1.6, 0, (index - 5) * 2.3 * size))
				flame(at, (1.1 + math.random() * 0.6) * size, (1.5 + index * 5 % 4 * 0.35) * size, 1.5)
			end
			for index = 1, 26 do -- пепел и искры кружат
				local angle, high, reach = index * 2.4, math.random() * 8, 4 * size + math.random() * 7
				show(if index % 2 == 0 then "Star" else "Rock", if index % 2 == 0 then matter else slabs, 1.2, function(t)
					local at = spot(land, high + t * 2, 0) + kit.around(angle - t * 2.6, reach)
					return CFrame.new(at) * CFrame.Angles(t * 7, t * 5, 0), 0.2 * math.min(1, t * 8)
				end)
			end
			if glow then
				local eye = spot(land, 0, 0)
				Wolf.storm(function()
					return eye, 6 * size
				end, 1, true)
			end
			lamp(spot(land - 6, 4, -2), 30, 6, 3.05, LONG + 1)
			lamp(spot(land + 6, 3, 5), 16, 1.6, 3.05, LONG + 1)
		end },
		{ 3.42, function()
			if not wolf then
				actor:play("Buff", 1.6)
			end
			s.play("storm", 0.8)
			kit.shake(0.55)
			s.ripple(spot(land, 0.4, 0), 18 * size, 0.6)
		end },
	}

	local shots = {
		{ 0, function(t)
			return spot(11.4 * size, 1.9 * size, 5.4 * size):Lerp(spot(10.4 * size, 1.1 * size, 4.4 * size), t), spot(2.6 * size, 3.1 * size, 0.2):Lerp(spot(3.6 * size, 1.9 * size, 0.2), smooth(t * 1.5)), 42 - 8 * t, -5
		end },
		{ 0.75, function(t)
			return spot(far + 6.6, 1.8, 7.6 + bulk):Lerp(spot(far + 7.4, 1.6, 7.6 + bulk), t), spot(4 * size, s.tall * (if wolf then 0.935 else 0.6), -0.9):Lerp(spot(4.3 * size, s.tall * (if wolf then 0.785 else 0.55), -0.9), t), 24 + 4 * size + 3 * t, 3
		end },
		{ 1.46, function(t)
			return low:Lerp(low + Vector3.yAxis * 0.5 - way * 0.6, t), body(), 62 - 22 * smooth(t * 1.3), -7 + 10 * t
		end },
		{ 2.27, function(t)
			return body() + way * (5 - 1.5 * t) * size + Vector3.new(0, 0.4 + 0.8 * t, 10.5 * size), body() - way * 0.6 + Vector3.yAxis * 0.7, 56, 9
		end },
		{ HIT, function(t)
			local wide = math.max(1, size * 0.8)
			return spot(far - 7.5 * wide, 2.4, 16 * wide):Lerp(spot(far - 9 * wide, 3.1, 18.5 * wide), kit.out(t)), spot(far - 0.5, 5.6 * wide, 0):Lerp(spot(far - 1, 4.6 * wide, 0), smooth(t)), 60 + 4 * kit.out(t), 0
		end },
		{ 3.08, function(t)
			return spot(land + 14.5 * size, 2.9 * size, 8 * size):Lerp(spot(land + 12.6 * size, 2.5 * size, 6.8 * size), smooth(t)), spot(land + 1, 2.9 * size, -0.2):Lerp(spot(land + 1.4, 3.6 * size, -0.2), smooth(t)), 38 - 4 * smooth(t), 4 - 4 * t
		end },
	}

	return {
		hit = HIT,
		long = LONG,
		light = { Brightness = 0.75, Ambient = Color3.fromRGB(56, 38, 44), OutdoorAmbient = Color3.fromRGB(66, 42, 42) },
		pole = function(): Vector3 -- пролом в небе там, где боец зависнет для камеры снизу
			return (peak - low).Unit * 82 + low - spot(far / 2, 0, 0)
		end,
		stand = land,
		plan = plan,
		shots = shots,
		sky = function(time: number): number
			local heat = smooth(within(time, 0.75, 1.15))
			return 1 - 0.86 * (1 - heat) + 0.12 * heat * math.sin(time * 9) ^ 2
		end,
		move = function(time: number)
			local share, high, lean = flight(time)
			lean *= if wolf then 1 else 0.45
			local pivot = spot(land * share, high + 2.6 * size, 0)
			actor.cframe = CFrame.new(pivot) * s.face(time) * CFrame.Angles(math.rad(lean), 0, 0) * CFrame.new(0, -2.6 * size, 0)
			local from = if s.missed then HIT - 0.3 else HIT
			local thrown = kit.out(within(time, from, from + 0.5))
			target.cframe = target.cframe.Rotation + spot(far, 0, 0):Lerp(flung, thrown) + Vector3.yAxis * math.sin(thrown * math.pi) * 2.4
		end,
	}
end
