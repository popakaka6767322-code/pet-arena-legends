-- Вода: под бойцом встаёт волна до самого сияния, он летит на её гребне, волна накрывает врага и замерзает. Удар раскалывает лёд.
local FREEZE, HIT, LONG = 2.42, 3.12, 4.15

return function(s)
	local kit, spot, within, smooth, show, lamp = s.kit, s.spot, s.within, s.smooth, s.show, s.lamp
	local actor, target, far, size, foe, tall = s.actor, s.target, s.far, s.size, s.foe, s.tall
	local big = math.max(1, size * 0.8, foe * 0.85) -- размер волны
	local ice = table.clone(s.matter)
	ice.plate, ice.color, ice.light = Color3.fromHex("7CC8FF"), Color3.fromHex("8FD8FF"), Color3.fromHex("F2FCFF")
	s.own.plate = ice.plate
	local frost = table.clone(s.own) -- глыба голубая даже в тени
	frost.color = Color3.fromHex("A6E2FF")
	local foam = table.clone(s.smoke)
	foam.color, foam.light = Color3.fromHex("9FD8F0"), Color3.fromHex("F4FCFF")

	local stop = far - 2.9 * big
	local land = math.max(0, far - 9.5 * size - 4 * foe) -- куда боец спрыгнет со льда
	local function run(time: number): number
		return -1.6 * big + (stop + 1.6 * big) * within(time, 1.25, FREEZE) ^ 1.35
	end
	local function rise(time: number): number
		return smooth(within(time, 0.6, 1.35)) * (0.7 + 0.3 * smooth(within(time, 1.2, 2.1)))
	end
	local function crest(time: number): Vector3
		return spot(run(time) + 1.7 * big, 11.3 * big * rise(time), 0)
	end
	local wave, frozen

	local plan = {
		{ 0, function() -- капли поднимаются с пола к небу
			actor:play("Buff")
			s.play("heal", 0.5)
			s.shine(2.5, 0.9)
			lamp(spot(5 * size, 2, 2), 18, 2.2, 0.1, 1.2)
			show("Pool", s.own, 1.7, function(t)
				local wide = 1.7 * size * kit.out(math.min(1, t * 2.4))
				return CFrame.new(spot(0, 0.06, 0)) * CFrame.Angles(0, t, 0), Vector3.new(wide, 1, wide), math.max(0, t * 3 - 2)
			end)
			for index = 1, 34 do
				local at = spot((math.random() - 0.6) * 9 * size, 0, (math.random() - 0.7) * 9 * size)
				local lift = 2.5 + math.random() * 4
				local fat = (0.06 + math.random() * 0.1) * size
				show("Orb", if index % 3 == 0 then s.hot else s.matter, 1.1, function(t)
					return CFrame.new(at + Vector3.yAxis * t * lift * size), Vector3.new(1, 1.25 + math.sin(t * 9 + index) * 0.2, 1) * fat * 0.2 * math.min(1, t * 6, (1 - t) * 6)
				end, index * 0.022)
			end
			s.ripple(spot(0, 0.2, 0), 9 * size, 0.8, 0.1)
		end },
		{ 0.6, function() -- волна встаёт под бойцом
			s.play("rain", 0.5)
			kit.shake(0.5)
			wave = show("Wave", s.own, FREEZE - 0.6, function()
				local time = s.clock()
				local up = math.max(0.02, rise(time))
				local breath = 1 + 0.03 * math.sin(time * 11)
				return CFrame.new(spot(run(time), -0.1, 0)) * s.ahead, Vector3.new(big, big * up * breath, big * (0.55 + 0.45 * up))
			end)
			lamp(spot(6, 9, 3), 40, 3.5, 0.7, 2)
			target:play("Hit", 0.6)
		end },
		{ 1.3, function() -- пошла
			s.play("storm", 0.5)
			kit.shake(0.7)
			for index = 1, 26 do -- брызги срываются с гребня
				local side, late = (math.random() - 0.5) * 26 * big, 0.04 * index
				local lift = 4 + math.random() * 8
				show("Orb", if index % 2 == 0 then s.hot else s.matter, 0.8, function(t)
					local at = crest(1.3 + late) + Vector3.new(0, lift * t - 14 * t * t, side) - s.way * (2 - t * 5)
					return CFrame.new(at), (0.05 + index % 4 * 0.03) * math.min(1, t * 8, (1 - t) * 5) * big
				end, late)
			end
		end },
		{ 2, function()
			target:play("Hit", 0.5)
			s.play("rain", 0.7)
			lamp(spot(far + 3, 4, 3), 34, 4, 2, FREEZE + 0.1)
		end },
		{ FREEZE, function() -- мороз схватывает всё разом
			s.play("shield", 0.6)
			wave.seconds = 0
			frozen = show("Ice", frost, 3, function()
				return CFrame.new(spot(stop, -0.1, 0)) * s.ahead, big
			end)
			if not s.missed then
				target:play("Hit", 0.05) -- застыл
			end
			for index = 1, 40 do -- снег висит в воздухе
				local at = spot(far + (math.random() - 0.3) * 18, 1 + math.random() * 11, (math.random() - 0.3) * 18)
				show("Star", ice, 0.75, function(t)
					return CFrame.new(at - Vector3.yAxis * t * 0.5) * CFrame.Angles(index, index, t), 0.09 * math.min(1, t * 8)
				end)
			end
			lamp(spot(far + 5 * big, 8 * big, 14 * big), 60, 4, FREEZE, HIT + 0.2, Color3.fromHex("BFEFFF"))
			s.strike(HIT)
		end },
		{ HIT, function() -- лёд разлетается
			local at = spot(far, 0.1, 0)
			s.play("burst", 0.7)
			s.play("slam", 0.8)
			kit.shake(1.4)
			frozen.seconds = 0
			for index = 1, 46 do
				local side = (index / 46 - 0.5) * 27
				local from = spot(stop + (math.random() * 9 - 2) * big, (1 + math.random() * 10) * big, side * big)
				local push = (from - spot(far - 2, 3, 0)).Unit * (9 + math.random() * 13) + Vector3.yAxis * 7
				s.chunk(from, push, (0.35 + (index * 7 % 5) * 0.2) * big, 0.95, 0, true, if index % 3 == 0 then "Rock" else "Spire", ice)
			end
			for index = 1, 12 do
				local out = CFrame.new(at) * CFrame.Angles(0, index * 2 * math.pi / 12, 0)
				s.flame(out * CFrame.new(0, 0, 2.6 * foe), 1 + math.random() * 0.6, 2 + math.random() * 1.4, 0.5, 0, math.rad(30 + math.random() * 26))
			end
			s.flame(CFrame.new(at), 2.6 * foe, 4.4, 0.55)
			s.ripple(at + Vector3.yAxis * 0.2, 34, 0.8)
			s.ripple(at + Vector3.yAxis * 0.8, 24, 0.6, 0.06)
			kit.puff(at + Vector3.yAxis * 3, foam, 34, 5, 26, 4)
			kit.debris(at + Vector3.yAxis * 3, at.Y, ice, 26, 18, s.way) -- уносит от камеры
			lamp(at + Vector3.yAxis * 4, 46, 8, HIT, HIT + 0.7)
			lamp(spot(far + 13 * big, 9 * big, 14 * big), 60, 4, HIT, HIT + 0.8, Color3.fromHex("DDF6FF"))
		end },
		{ 3.62, function()
			actor:play("Buff", 1.7)
			s.play("aura", 0.6)
			s.ripple(spot(land, 0.2, 0), 7 * size, 0.6)
			lamp(spot(land + 6 * size, 4, 5), 24, 3, 3.6, LONG + 1)
			for index = 1, 30 do -- сверкающая ледяная пыль оседает
				local at = spot(land + (math.random() - 0.4) * 12 * size, 3 + math.random() * 8, (math.random() - 0.8) * 10 * size) -- не ближе бойца к камере
				show(if index % 3 == 0 then "Spire" else "Star", ice, 0.9, function(t)
					return CFrame.new(at - Vector3.yAxis * t * 3) * CFrame.Angles(t * 5 + index, t * 3, 0), 0.14 * math.min(1, t * 8)
				end)
			end
		end },
	}

	local shots = {
		{ 0, function(t)
			return spot(9.2 * size, 0.9 * size, 5 * size):Lerp(spot(8.2 * size, 0.7 * size, 4.4 * size), t), spot(0.6 * size, tall * 0.52, 0):Lerp(spot(0.6 * size, tall * 0.76, 0), t), 40 + 8 * t, -5
		end },
		{ 0.68, function(t)
			return spot(far + 5 * foe, 1.1, 8 * foe):Lerp(spot(far + 6 * foe, 1, 8.5 * foe), t), spot(1, 3 * big, -1):Lerp(spot(2, 7.6 * big, -1), smooth(t)), 52 + 8 * t, 4
		end },
		{ 1.4, function(t, time)
			local top = crest(time)
			return spot(run(time) + (19 - 2 * t) * big, 5 * big - 2 * t, 13 * big), top + Vector3.yAxis * tall * 0.3 - s.way * 0.5, 54, -7 + 5 * t
		end },
		{ 1.98, function(t)
			return spot(far + 6 * foe, 0.8, 3.4 * foe):Lerp(spot(far + 6.6 * foe, 0.7, 3.6 * foe), t), spot(far - 4, 5.4 * big, -1):Lerp(spot(far - 2, 7 * big, -1), t), 84, 6
		end },
		{ FREEZE, function(t)
			return spot(far + 15 * big, 2.6 * big, 15 * big):Lerp(spot(far + 14 * big, 2.4 * big, 14 * big), t), spot(stop + 3 * big, 7.4 * big, -0.5), 60, 0
		end },
		{ HIT, function(t)
			return spot(far + 12 * big, 3.4 * big, 14.5 * big):Lerp(spot(far + 13.6 * big, 3 * big, 17 * big), kit.out(t)), spot(far - 0.5, 5 * big, 0):Lerp(spot(far - 1, 4.4 * big, 0), t), 62, 0
		end },
		{ 3.62, function(t)
			return spot(land + 9.6 * size, 1.3 * size, 5 * size):Lerp(spot(land + 8.4 * size, 1.1 * size, 4.4 * size), smooth(t)), spot(land, tall * 0.55, 0):Lerp(spot(land, tall * 0.76, 0), t), 42 + 5 * t, 4 - 4 * t
		end },
	}

	return {
		hit = HIT,
		long = LONG,
		light = { Brightness = 0.7, Ambient = Color3.fromRGB(40, 58, 86), OutdoorAmbient = Color3.fromRGB(50, 78, 112) },
		pole = function(): Vector3
			return Vector3.new(0.01, 1, 0)
		end,
		stand = land,
		plan = plan,
		shots = shots,
		sky = function(time: number): number
			return 0.6 + 0.4 * smooth(within(time, 0.6, 1.1))
		end,
		mood = function(time: number): (number, number, number)
			local cold = if not s.sign and time >= FREEZE and time < HIT then 1 else 0
			local snap = if cold == 1 then (1 - within(time, FREEZE, FREEZE + 0.16)) * 0.35 else 0
			return snap + 0.03 * cold, 0.08 + 0.1 * cold, 0.12 - 0.5 * cold
		end,
		move = function(time: number)
			local at = crest(time)
			if time >= HIT then -- спрыгивает со льда
				local fall = within(time, HIT, 3.5)
				at = crest(HIT):Lerp(spot(land, 0, 0), smooth(fall)) + Vector3.yAxis * math.sin(fall * math.pi) * 2
			end
			actor.cframe = CFrame.new(at) * s.face(time)
			local thrown = kit.out(within(time, HIT, HIT + 0.55))
			s.move(time, FREEZE - 0.4, CFrame.new(s.way * thrown * 5 * foe + Vector3.new(0, math.sin(thrown * math.pi) * 3, -3 * thrown)))
		end,
	}
end
