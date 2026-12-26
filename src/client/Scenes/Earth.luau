-- Земля: бой уходит под землю, трещина бежит к врагу, вокруг него раскрывается каменная пасть и захлопывается.
local HIT, LONG = 2.5, 4.1

return function(s)
	local kit, spot, within, smooth, show, lamp = s.kit, s.spot, s.within, s.smooth, s.show, s.lamp
	local actor, target, far, way, size, tall = s.actor, s.target, s.far, s.way, s.size, s.tall
	local maw = math.clamp(math.max(target:front() + 2, s.high * 0.62) / 4.5, 0.95, 2.7) -- размер пасти
	local dust = s.smoke
	local facing = CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, 1) - way * 0.5) -- сюда наклонится морда: к камере и бойцу

	-- Насколько пасть вышла из земли и раскрыта.
	local function gape(time: number): (number, number)
		local up = kit.out(within(time, 1.12, 1.62)) * (1 - within(time, 3.14, 3.52) ^ 1.6)
		local open = 0.95 * kit.out(within(time, 1.2, 1.8)) - 0.35 * smooth(within(time, 1.85, 2.4))
		if time >= HIT then
			open = 0.07 * math.max(0, 1 - (time - HIT) * 6) + 0.19 * smooth(within(time, 2.74, 2.92)) * (1 + 0.16 * math.sin(time * 40))
		elseif time > 2.4 then
			open *= 1 - within(time, 2.4, HIT) ^ 2
		end
		return up, open
	end
	local function half(kind: string, turn: number)
		show(kind, s.own, 2.6, function()
			local time = s.clock()
			local up, open = gape(time)
			local bow = kit.out(within(time, 2.56, 2.9)) -- проглотив, наклоняет морду к камере
			local place = CFrame.new(spot(far, ((up - 1) * 15 + 3.4 * bow) * maw, 0)) * facing * CFrame.Angles(-1.2 * bow, 0, 0) * CFrame.Angles(0, turn, 0)
			return place * CFrame.new(0, 0, 4.6 * maw) * CFrame.Angles(open, 0, 0) * CFrame.new(0, 0, -4.6 * maw), maw
		end)
	end

	local plan = {
		{ 0, function()
			actor:play("Buff")
			s.play("storm", 0.45)
			s.shine(2.5, 0.9)
			lamp(spot(5 * size, 2, 2), 18, 2.2, 0.1, 1.2)
			s.sparks(spot(0, 0, 0), 18, 4 * size, 0.7, 0.04)
			for index = 1, 18 do -- камешки поднимаются с пола
				local at = spot((math.random() - 0.35) * 10 * size, 0.1, (math.random() - 0.5) * 8 * size)
				local lift, turn = 1.5 + math.random() * 3, kit.roll()
				show("Rock", s.matter, 0.85, function(t)
					return CFrame.new(at + Vector3.yAxis * lift * size * kit.out(t)) * CFrame.Angles(t * 4, t * 3, 0) * turn, (0.14 + index % 4 * 0.08) * size * math.min(1, t * 9, (1 - t) * 9)
				end, index * 0.02)
			end
		end },
		{ 0.46, function() -- топот
			s.play("slam", 0.6)
			kit.shake(0.9)
			kit.crack(spot(1, 0.2, 0), s.matter, 8 * size, 1.6)
			kit.wave(CFrame.new(spot(0, 0.2, 0)), s.matter, 5 * size, 0.5) -- шире нельзя: гребень закроет низкую камеру
			kit.puff(spot(0, 0.6, 0), dust, 18, 2.6, 16, 2)
		end },
		{ 0.62, function() -- трещина бежит к врагу
			s.rift(spot(2, 0, 0), 0, far + 1, 1.35, 0.5)
			s.rift(spot(3, 0, 1), math.rad(-36), 10, 0.8, 0.4, 0.1)
			s.rift(spot(5, 0, -1), math.rad(34), 11, 0.85, 0.4, 0.18)
			for index = 1, 12 do
				local side = if index % 2 == 0 then 1 else -1
				local at = spot(2 + index * far / 12, 0.2, side * (0.9 + math.random() * 1.5))
				s.chunk(at, Vector3.new(0, 7 + math.random() * 6, side * (1.5 + math.random() * 2)) + way * 2, 0.45 + math.random() * 0.5, 0.95, index * 0.036)
				if index % 2 == 0 then
					s.flame(CFrame.new(spot(2 + index * far / 12, 0, -1.6)), 0.5 + math.random() * 0.2, 0.7 + math.random() * 0.5, 0.5, index * 0.036)
				end
			end
			for index = 1, 3 do
				lamp(spot(index * far / 4 + 1, 1.4, 1), 18, 3.5, 0.62 + index * 0.1, 1.6)
			end
			target:play("Hit", 0.7)
		end },
		{ 1.12, function() -- пасть выходит из земли
			s.play("slam", 0.4)
			s.play("burst", 0.5)
			kit.shake(1)
			s.crater(spot(far, 0.05, 0), 1.35 * maw, 3.46 - 1.12)
			half("Jaw", 0)
			half("Chin", math.pi)
			for index = 1, 22 do
				local angle = index * 2.4
				s.chunk(spot(far, 0.2, 0) + kit.around(angle, 5.4 * maw), kit.around(angle, 3 + math.random() * 7, 10 + math.random() * 9), 0.5 + index % 4 * 0.25, 1.1, index * 0.012)
			end
			kit.puff(spot(far, 1, 0), dust, 30, 5, 26, 3)
			lamp(spot(far, 3, 0), 34, 6, 1.12, HIT + 0.1)
			lamp(spot(far - 8 * maw, 8, 12), 34, 2.2, 1.12, 3.4, Color3.fromHex("FFE9C8"))
		end },
		{ 1.78, function()
			s.strike(HIT)
			target:play("Hit", 0.6)
		end },
		{ HIT, function() -- захлопнулась
			local at = spot(far, 0.1, 0)
			s.play("slam", 0.5)
			s.play("hit", 0.5)
			kit.shake(1.6)
			s.ripple(at + Vector3.yAxis * 0.3, 36, 0.8)
			for index = 1, 26 do
				local angle = index * 2.4
				local high = (4 + math.random() * 8) * maw
				s.chunk(spot(far, high, 0) + kit.around(angle, 4 * maw), kit.around(angle, 7 + math.random() * 10, 4 + math.random() * 10), 0.35 + index % 4 * 0.2, 1.4, 0, true)
			end
			kit.debris(spot(far, 9 * maw, 0), at.Y, s.matter, 26, 17)
			lamp(spot(far, 9 * maw, 0) + facing.LookVector * 20 * maw, 60, 2, HIT, 3.5, Color3.fromHex("FFF0D4"))
		end },
		{ 3.12, function() -- голова осыпается
			s.play("slam", 0.45)
			kit.shake(1.1)
			for index = 1, 26 do
				local angle = index * 2.4
				s.chunk(spot(far, (2 + math.random() * 9) * maw, 0) + kit.around(angle, 4 * maw), kit.around(angle, 3 + math.random() * 6, math.random() * 4), 0.6 + index % 4 * 0.35, 0.42, math.random() * 0.06)
			end
			kit.puff(spot(far, 2, 0), dust, 34, 6, 28, 3)
		end },
		{ 3.46, function() -- победный рёв под каменным дождём
			actor:play("Buff", 1.6)
			s.play("storm", 0.5)
			kit.shake(0.5)
			s.ripple(spot(0, 0.2, 0), 7 * size, 0.6)
			lamp(spot(6 * size, 4, 5), 24, 3, 3.46, LONG + 1)
			for index = 1, 16 do
				local at = spot((math.random() - 0.75) * 12 * size, 8 + math.random() * 7, (math.random() - 0.8) * 12 * size)
				s.chunk(at, Vector3.zero, 0.2 + index % 4 * 0.12, 0.9, math.random() * 0.2)
			end
		end },
	}

	local shots = {
		{ 0, function(t)
			return spot(9.2 * size, 0.9 * size, 5 * size):Lerp(spot(8.6 * size, 0.7 * size, 4.6 * size), t), spot(0.6 * size, tall * 0.55, 0):Lerp(spot(0.6 * size, tall * 0.8, 0), t), 42 + 9 * t, -5
		end },
		{ 0.64, function(t)
			return spot(2 * size, 4.4, 8.5 + size):Lerp(spot(far * 0.62, 3.4, 9), t), spot(far * (0.3 + 0.6 * t), 0.8 + 2 * t, 0), 58, 6
		end },
		{ 1.12, function(t)
			return spot(far - 10 * maw, 19 * maw, 10 * maw):Lerp(spot(far - 7 * maw, 23 * maw, 6 * maw), smooth(t)), spot(far, 2 * maw, 0), 60, -14 + 14 * t
		end },
		{ 1.78, function(t) -- сбоку: челюсти слева и справа, враг между ними
			return spot(far, 2.4 * maw, 0) + facing.RightVector * (if way.X > 0 then 1 else -1) * (17 - 3 * t) * maw, spot(far, (5.4 + t) * maw, 0), 58, 5 - 5 * t
		end },
		{ 2.44, function(t)
			local front = facing * Vector3.new(if way.X > 0 then 0.4 else -0.4, 0, -1).Unit
			local back = math.min(29 * maw, 50) -- дальше своды пещеры
			return spot(far, 6 * maw, 0) + front * back * (0.96 + 0.04 * smooth(t)), spot(far, 6.4 * maw, 0) + front * 3 * maw * t, 2 * math.deg(math.atan(13.5 * maw / back)), 0
		end },
		{ 3.46, function(t)
			return spot(10.4 * size, 1.4 * size, 5.4 * size):Lerp(spot(9 * size, 1 * size, 4.6 * size), smooth(t)), spot(0, tall * 0.55, 0):Lerp(spot(0, tall * 0.84, 0), t), 42 + 9 * t, 4 - 4 * t
		end },
	}

	return {
		hit = HIT,
		long = LONG,
		light = { Brightness = 0.85, Ambient = Color3.fromRGB(78, 80, 68), OutdoorAmbient = Color3.fromRGB(94, 98, 78) },
		pole = function(): Vector3
			return Vector3.new(0.01, 1, 0)
		end,
		spin = 0,
		plan = plan,
		shots = shots,
		sky = function(time: number): number
			return 0.75 + 0.25 * smooth(within(time, 0.4, 0.8))
		end,
		move = function(time: number)
			actor.cframe = CFrame.new(spot(0, 0, 0)) * s.face(time)
			-- пасть приподнимает врага, глотает, а осыпаясь, выбрасывает
			local up, held = kit.out(within(time, 1.12, 1.5)), 1 - within(time, 3.12, 3.4)
			local thrown = within(time, 3.12, 3.6)
			s.move(time, 0.95, CFrame.new(way * -2 * thrown + Vector3.new(0, 1.2 * up * held + math.sin(thrown * math.pi) * 5 - (if time > HIT and time < 3.12 and not s.missed then 30 else 0), 0)))
		end,
	}
end
