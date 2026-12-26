-- Тень: свет уходит, луна раскрывается глазом, щупальца держат врага, в полной темноте мелькают когти. Веки смыкаются.
local HIT, LONG = 2.66, 4.25

return function(s)
	local kit, spot, within, smooth, show, lamp = s.kit, s.spot, s.within, s.smooth, s.show, s.lamp
	local actor, target, far, way, size, foe, tall = s.actor, s.target, s.far, s.way, s.size, s.foe, s.tall
	local moon = spot(-40, 27 + 3 * size, -13)
	local gaze = CFrame.lookAt(moon, spot(far, 3, 5)) * CFrame.Angles(0, math.pi, 0) -- глаз лицом к врагу
	local violet = kit.bright(s.matter)
	local WIDE = 3.1 -- размер луны
	local black = table.clone(s.smoke)
	black.plate, black.color, black.light = Color3.fromHex("0D0716"), Color3.fromHex("0B0614"), Color3.fromHex("2A1540")

	local function opened(time: number): number
		return kit.out(within(time, 0.98, 1.3)) * (1 - smooth(within(time, 3.86, 4.14)))
	end
	local function dark(time: number): number -- полная темнота, если бьют когти, а не своя вещь
		if s.sign then
			return 0
		end
		return within(time, 2.1, 2.16) * (if time < HIT then 1 else 0)
	end

	local plan = {
		{ 0, function() -- из-под бойца растекается тьма
			actor:play("Buff")
			s.play("storm", 0.4)
			s.shine(2.5, 0.9)
			lamp(spot(5 * size, 2.5 * size, 4 * size), 18 * size, 3, 0.1, 1.2, Color3.fromHex("D8B8FF"))
			for index = 1, 2 do
				local lid = if index == 1 then CFrame.new() else CFrame.Angles(0, 0, math.pi)
				show("Lid", s.own, LONG, function()
					local open = opened(s.clock())
					return gaze * lid * CFrame.Angles(-1.02 * open, 0, 0), WIDE
				end)
			end
			show("Iris", s.own, LONG, function()
				local time = s.clock()
				local look = 0.05 * math.sin(time * 7)
				return gaze * CFrame.Angles(look, look * 1.4, 0), WIDE * 1.06 * math.min(1, 0.2 + opened(time)), if opened(time) <= 0.02 then 1 else 0
			end)
			show("Puddle", s.own, 1.7, function(t)
				local wide = 1.7 * size * kit.out(math.min(1, t * 2))
				return CFrame.new(spot(0, 0.06, 0)) * CFrame.Angles(0, t * 0.6, 0), Vector3.new(wide, 1, wide), math.max(0, t * 4 - 3)
			end)
			for index = 1, 12 do -- чёрное пламя по краю лужи
				local at = spot((index - 8) * 1.5 * size, 0, -(3.4 + index * 5 % 7 * 0.4) * size) -- только за спиной, чтобы не закрыть бойца
				s.flame(CFrame.new(at), (0.5 + math.random() * 0.3) * size, (0.7 + math.random() * 0.7) * size, 0.9, 0.1 + index * 0.02)
			end
			s.sparks(spot(0, 0, 0), 20, 4 * size, 0.8, 0.03)
			kit.puff(spot(0, 0.6, 0), black, 16, 3, 9, 2)
		end },
		{ 0.62, function() -- тьма бежит к врагу
			s.play("aura", 0.4)
			for index = 1, 9 do
				show("Puddle", s.own, 0.75, function(t)
					local wide = (0.35 + index % 3 * 0.12) * math.min(1, t * 5) * (1 - t) ^ 0.3
					return CFrame.new(spot(2 + index * far / 10, 0.05 + index * 0.004, math.sin(index * 2.1) * 1.2)) * CFrame.Angles(0, index, 0), Vector3.new(wide * 1.5, 1, wide)
				end, index * 0.04)
			end
			target:play("Hit", 0.4)
		end },
		{ 0.98, function() -- глаз открылся
			s.play("slam", 0.35)
			kit.shake(0.9)
			lamp(spot(far * 0.4, 14, 0), 56, 5, 1, 2.1)
			show("Puddle", s.own, 2.5, function()
				local time = s.clock()
				local wide = 1.35 * foe * kit.out(within(time, 1, 1.5)) * (1 - within(time, 3.1, 3.4))
				return CFrame.new(spot(far, 0.07, 0)) * CFrame.Angles(0, time * 0.5, 0), Vector3.new(wide, 1, wide)
			end)
		end },
		{ 1.28, function() -- щупальца обвивают врага
			s.play("shield", 0.4)
			for index = 1, 9 do
				local angle, reach = math.pi / 2 + 0.55 + (index - 1) / 8 * (2 * math.pi - 1.1) + 0.12 * math.sin(index * 4), (4.1 + index % 3 * 0.8) * foe
				local long, late = (1 + index % 3 * 0.24) * foe, index * 0.03
				show("Tendril", s.own, HIT - 1.28 - late, function()
					local time = s.clock()
					local grow = kit.pop(math.min(0.5, (time - 1.28 - late) * 1.3), 0.35, 0.001)
					local foot = spot(far, -0.5, 0) + kit.around(angle, reach)
					local sway = 0.09 * math.sin(time * 8 + index)
					return CFrame.lookAt(foot, spot(far, -0.5, 0)) * CFrame.Angles(sway - 0.12 * math.min(1, grow), 0, sway), Vector3.new(0.6 + 0.4 * grow, grow, 0.35 + 0.65 * grow) * long
				end, late)
			end
			target:play("Hit", 0.5)
			lamp(spot(far, 2, 0), 26, 4, 1.3, 2.1)
			kit.puff(spot(far, 0.6, 0), black, 20, 4, 14, 2)
		end },
		{ 1.94, function()
			s.strike(HIT)
		end },
		{ 2.16, function() -- в темноте мелькают когти
			local at = spot(far, s.high * 0.5, 1)
			for index, angle in { 0.7, -0.9, 0.15, 2.4, -0.45 } do
				local late = (index - 1) * 0.09
				task.delay(late, function()
					s.play("slash", 0.6 + index * 0.08)
				end)
				for claw = -1, 1 do
					show("Blade", if claw == 0 then violet else s.matter, 0.17, function(t)
						local facing = CFrame.lookAt(at, s.eye)
						local cut = math.min(1, t * 4)
						return facing * CFrame.Angles(0, 0, angle) * CFrame.new(claw * 1.25 * foe, 0, -2 * foe), Vector3.new(1.1, 2.3 * cut, 1) * (1.5 - math.abs(claw) * 0.3) * foe * (1 - t * 0.6)
					end, late)
				end
				lamp(at + kit.around(index * 2.2, 5 * foe, 2), 20, 7, 2.16 + late, 2.16 + late + 0.3, s.matter.light)
			end
		end },
		{ HIT, function() -- тьма взрывается
			local at = spot(far, 0.1, 0)
			s.play("burst", 0.45)
			s.play("slam", 0.5)
			kit.shake(1.5)
			for index = 1, 15 do
				local out = CFrame.new(at) * CFrame.Angles(0, index * 2 * math.pi / 15, 0)
				s.flame(out * CFrame.new(0, 0, 2.2 * foe), 1.1 + math.random() * 0.7, 2 + math.random() * 1.4, 0.6 + math.random() * 0.1, 0, math.rad(34 + math.random() * 30))
			end
			s.flame(CFrame.new(at), 2.8 * foe, 5, 0.7)
			s.flame(CFrame.new(at) * CFrame.Angles(0, 2, 0), 1.8 * foe, 6.2, 0.7)
			for index = 1, 30 do -- осколки щупалец
				local angle = index * 2.4
				s.chunk(at + kit.around(angle, 3.4 * foe, 1 + math.random() * 6), kit.around(angle, 7 + math.random() * 11, 8 + math.random() * 13), 0.3 + index % 4 * 0.2, 0.7, 0, true, if index % 3 == 0 then "Rock" else "Spire", if index % 2 == 0 then black else s.matter)
			end
			s.ripple(at + Vector3.yAxis * 0.3, 36, 0.8)
			s.ripple(at + Vector3.yAxis * 1, 24, 0.65, 0.05)
			kit.crack(at, s.matter, 13 * foe, 1.4)
			kit.puff(at + Vector3.yAxis * 2, black, 34, 6, 28, 4)
			kit.debris(at + Vector3.yAxis * 2, at.Y, s.matter, 26, 18)
			lamp(at + Vector3.yAxis * 5, 50, 9, HIT, HIT + 0.7)
		end },
		{ 3.36, function() -- боец перед глазом, веки смыкаются
			actor:play("Buff", 1.5)
			s.play("storm", 0.4)
			s.ripple(spot(0, 0.2, 0), 7 * size, 0.6)
			for index = 1, 11 do
				local at = spot(-(3.5 + index * 5 % 7 * 0.35) * size, 0, (index - 6) * 1.7 * size)
				s.flame(CFrame.new(at), (0.5 + math.random() * 0.3) * size, (0.5 + math.random() * 0.5) * size, 1, index * 0.02)
			end
			s.sparks(spot(0, 0, 0), 20, 5 * size, 0.7, 0.01)
			lamp(spot(-4 * size, tall, -2), 26, 5, 3.36, 4.1)
			lamp(spot(7 * size, 0.8 * tall, 4 * size), 22 * size, 6, 3.36, 4.1, Color3.fromHex("E4CCFF"))
		end },
	}

	local shots = {
		{ 0, function(t)
			return spot(9.4 * size, 1 * size, 5.2 * size):Lerp(spot(8.6 * size, 0.8 * size, 4.6 * size), t), spot(0.4 * size, tall * 0.5, 0):Lerp(spot(0.4 * size, tall * 0.86, 0), t), 42 + 11 * t, -4
		end },
		{ 0.64, function(t)
			return spot(far + 6 * foe, 0.9, 6.4 * foe):Lerp(spot(far + 6.6 * foe, 0.8, 6.8 * foe), t), spot(0, 7, -2):Lerp(moon - Vector3.yAxis * 9, smooth(t * 1.6)), 54 - 6 * smooth(t), 5 - 5 * t
		end },
		{ 1.4, function(t)
			return spot(far + 8.5 * foe, 2.4 * foe, 10 * foe):Lerp(spot(far + 7 * foe, 1.6 * foe, 8.6 * foe), smooth(t)), spot(far, 3.6 * foe, 0), 56, -5
		end },
		{ 2.12, function(t)
			return spot(far - 6 * foe, 2.6 * foe, 10 * foe):Lerp(spot(far - 5.4 * foe, 2.4 * foe, 9 * foe), t), spot(far, s.high * 0.5, 0), 52, 3
		end },
		{ HIT, function(t)
			local back = math.max(1, foe * 0.85)
			return spot(far - 8 * back, 2.2, 16.5 * back):Lerp(spot(far - 9.5 * back, 3, 19 * back), kit.out(t)), spot(far - 0.5, 6 * back, 0):Lerp(spot(far - 1, 5 * back, 0), smooth(t)), 62, 0
		end },
		{ 3.36, function(t)
			return spot(10.6 * size, 0.9 * size, 3.4 * size):Lerp(spot(9.8 * size, 0.8 * size, 3 * size), smooth(t)), spot(0, tall * 0.86, -0.6), 54, 3 - 3 * t
		end },
	}

	return {
		hit = HIT,
		long = LONG,
		light = { Brightness = 0.5, Ambient = Color3.fromRGB(46, 38, 66), OutdoorAmbient = Color3.fromRGB(58, 46, 86) },
		pole = function(): Vector3
			return moon - spot(far / 2, 0, 0)
		end,
		plan = plan,
		shots = shots,
		sky = function(time: number): number
			return (0.45 + 0.55 * opened(time)) * (1 - dark(time))
		end,
		mood = function(time: number): (number, number, number)
			return -0.95 * smooth(within(time, 4.02, 4.2)) - 0.1 * dark(time), 0.1, 0.1
		end,
		shade = dark,
		move = function(time: number)
			actor.cframe = CFrame.new(spot(0, 0, 0)) * s.face(time)
			local sunk = 0.18 * s.high * smooth(within(time, 1.3, 1.8)) * (if time < HIT then 1 else 0)
			local thrown = kit.out(within(time, HIT, HIT + 0.55))
			s.move(time, 1.02, CFrame.new(way * thrown * 5 * foe + Vector3.new(0, math.sin(thrown * math.pi) * 3 - sunk, -4 * thrown)))
		end,
	}
end
