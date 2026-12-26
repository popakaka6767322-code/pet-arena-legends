-- Свет: темнеет, в небе раскрываются золотые кольца и загорается солнце, копья света бьют вокруг врага, последнее падает с солнца.
local HIT, LONG = 2.72, 4.2

return function(s)
	local kit, spot, within, smooth, show, lamp = s.kit, s.spot, s.within, s.smooth, s.show, s.lamp
	local actor, target, far, way, size, foe, tall = s.actor, s.target, s.far, s.way, s.size, s.foe, s.tall
	local pole = (Vector3.yAxis * 0.74 - way * 0.62 + Vector3.new(0, 0, -0.26)).Unit
	local sun = spot(far / 2, 0, 0) + pole * 46
	local toward = CFrame.lookAt(sun, spot(far, 0, 4)) -- кольца лицом к врагу
	local gold = kit.bright(s.matter)
	local COUNT = 12

	-- Копьё остриём из точки from в точку to.
	local function aimed(from: Vector3, to: Vector3): CFrame
		return CFrame.lookAt(from, to) * CFrame.Angles(math.pi / 2, 0, 0)
	end
	local function above(index: number, time: number): Vector3
		local angle = index / COUNT * 2 * math.pi + time * 0.7
		return spot(far, (7.6 + index % 2 * 1.4) * foe, 0) + kit.around(angle, 6.4 * foe)
	end

	local plan = {
		{ 0, function() -- свет падает на бойца
			actor:play("Buff")
			s.play("aura", 0.5)
			s.shine(2.5, 0.9)
			lamp(spot(4 * size, 3 * size, 3 * size), 18, 3, 0.1, 1.4)
			for index = 1, 3 do
				show("Ray", gold, 1.3, function(t)
					local wide = (0.6 + index * 0.75) * size * math.min(1, t * 6, (1 - t) * 5)
					return CFrame.new(spot(-2 * size, 34, -3 * size)) * CFrame.Angles(-math.pi / 2, 0, index + t), Vector3.new(wide, wide, 3.6), 0.9 -- за спиной, чтобы не засветить бойца
				end)
			end
			s.sparks(spot(0, 0, 0), 26, 3.4 * size, 0.9, 0.03)
			s.ripple(spot(0, 0.2, 0), 8 * size, 0.8, 0.1)
		end },
		{ 0.62, function() -- кольца раскрываются, загорается солнце
			s.play("shield", 0.5)
			for index = 1, 3 do
				local side = CFrame.Angles(if index == 1 then 1.45 else 0.3, if index == 1 then 0.2 elseif index == 2 then 1.5 else -1.4, 0)
				show("Halo", s.own, HIT - 0.62, function()
					local time = s.clock()
					local open = kit.out(within(time, 0.62 + index * 0.08, 1.3))
					return toward * side:Lerp(CFrame.new(), open) * CFrame.Angles(0, 0, time * (0.7 - index * 0.45)), (1 + index * 0.75) * (0.25 + 0.75 * open) * 0.95
				end)
			end
			show("Orb", gold, HIT - 0.62, function()
				local time = s.clock()
				return toward * CFrame.Angles(time, time, 0), 0.85 * kit.out(within(time, 0.75, 1.25)) * (1 + 0.04 * math.sin(time * 25))
			end)
			for index = 1, 14 do -- лучи из солнца
				show("Ray", gold, HIT - 0.8, function()
					local time = s.clock()
					local grow = kit.out(within(time, 0.85, 1.35))
					return toward * CFrame.Angles(0, 0, index * 2 * math.pi / 14 + time * 0.12) * CFrame.new(0, 3, 1) * CFrame.Angles(math.pi / 2, 0, 0),
						Vector3.new(0.6, 0.6, (1.1 + index * 5 % 4 * 0.45) * grow), 0.35
				end, 0.18)
			end
			target:play("Hit", 0.5)
			lamp(spot(far * 0.6, 14, 2), 60, 4, 1, 2.5)
		end },
		{ 1.32, function() -- двенадцать копий встают кругом
			s.play("heal", 0.8)
			for index = 1, COUNT do
				local late = index * 0.03
				local falls = 2 + index * 0.034
				local foot = spot(far, 0, 0) + kit.around(index / COUNT * 2 * math.pi + 0.5, (3.1 + index % 2 * 1) * foe)
				show("Lance", s.own, HIT + 0.05 - 1.32 - late, function()
					local time = s.clock()
					local from = above(index, math.min(time, falls))
					local down = within(time, falls, falls + 0.09)
					local fly = aimed(from, foot)
					local grow = 0.62 * foe * kit.pop(math.min(0.5, (time - 1.32 - late) * 2), 0.3, 0.001)
					return fly.Rotation + from:Lerp(foot - Vector3.yAxis * 0.8, down), grow
				end, late)
			end
			for index = 1, COUNT do
				kit.crack(spot(far, 0.1, 0) + kit.around(index / COUNT * 2 * math.pi + 0.5, (3.1 + index % 2 * 1) * foe), s.matter, 1.7 * foe, 0.8, 0.77 + index * 0.034)
			end
			lamp(spot(far + 2, 9 * foe, 4), 40, 4, 1.4, 2.5)
		end },
		{ 2, function()
			s.play("hit", 1.3)
			kit.shake(0.7)
			target:play("Hit", 0.8)
			s.strike(HIT)
		end },
		{ 2.42, function() -- последнее копьё срывается с солнца
			s.play("bolt", 0.7)
			show("Lance", s.own, LONG - 2.42, function(t)
				local time = s.clock()
				local down = within(time, 2.42, HIT) ^ 1.6
				local gone = kit.out(within(time, 3.05, 3.35))
				local foot = spot(far, -1.5, 0)
				return aimed(sun:Lerp(foot, down), foot + (foot - sun).Unit), Vector3.new(1 - gone, 1 + gone * 0.4, 1 - gone) * 3 * math.max(1, foe * 0.85)
			end)
			lamp(spot(far - 2, 12, 4), 50, 7, 2.42, HIT)
		end },
		{ HIT, function()
			local at = spot(far, 0.1, 0)
			s.play("slam", 0.6)
			s.play("burst", 1)
			kit.shake(1.5)
			s.crater(at, 1.1 * foe, 3.36 - HIT)
			show("Ray", gold, 0.75, function(t) -- столб света
				local wide = 5.5 * foe * (0.3 + 0.7 * kit.out(math.min(1, t * 7))) * (1 - t) ^ 1.4
				return CFrame.new(at + Vector3.yAxis * 46) * CFrame.Angles(-math.pi / 2, 0, 0), Vector3.new(wide, wide, 5), 0.25 + 0.4 * t
			end)
			s.ripple(at + Vector3.yAxis * 0.2, 38, 0.8)
			s.ripple(at + Vector3.yAxis * 0.8, 26, 0.65, 0.05)
			for index = 1, 15 do -- лучи по полу во все стороны
				local out = CFrame.new(at + Vector3.yAxis * 0.6) * CFrame.Angles(0, index * 2 * math.pi / 15 + 0.1, 0) * CFrame.Angles(math.rad(6 + index * 7 % 5 * 9), 0, 0)
				show("Ray", if index % 2 == 0 then gold else s.matter, 0.55, function(t)
					local thin = 0.4 * foe * (1 - t)
					return out * CFrame.new(0, 0, -1.5 * foe), Vector3.new(thin, thin, (1 + index % 3 * 0.35) * kit.out(math.min(1, t * 4)) * foe)
				end)
			end
			for index = 1, 34 do -- осколки копий взлетают
				local angle = index * 2.4
				s.chunk(at + kit.around(angle, (1.5 + index % 4) * foe, 1), kit.around(angle, 5 + math.random() * 11, 12 + math.random() * 14), 0.3 + index % 4 * 0.16, 0.95, 0, true, if index % 3 == 0 then "Slab" else "Spire", if index % 2 == 0 then gold else s.matter)
			end
			kit.puff(at + Vector3.yAxis * 2, s.matter, 40, 2.6, 28, 5)
			kit.debris(at + Vector3.yAxis * 2, at.Y, s.matter, 26, 18)
			lamp(at + Vector3.yAxis * 5, 52, 10, HIT, HIT + 0.8)
		end },
		{ 3.36, function() -- кольца смыкаются нимбом за спиной бойца
			actor:play("Buff", 1.6)
			s.play("aura", 0.8)
			for index = 1, 2 do
				show("Halo", s.own, 1.2, function()
					local time = s.clock()
					local grow = kit.pop(math.min(0.5, (time - 3.36) * 1.6), 0.35, 0.001)
					return CFrame.new(spot(-2.4 * size - index * 0.6, tall * 0.62, -0.6)) * s.ahead * CFrame.Angles(0, 0, time * (if index == 1 then 0.5 else -0.8)),
						tall / 5 * (if index == 1 then 0.62 else 0.95) * (1 + 2 * (1 - grow)) , 0
				end)
			end
			for index = 1, 12 do
				show("Ray", gold, 1.2, function(t)
					return CFrame.new(spot(-3.4 * size, tall * 0.62, -0.6)) * s.ahead * CFrame.Angles(0, 0, index * 2 * math.pi / 12 + t * 0.2) * CFrame.new(0, tall * 0.5, 0) * CFrame.Angles(math.pi / 2, 0, 0),
						Vector3.new(0.5, 0.5, (1 + index * 5 % 4 * 0.4) * kit.out(math.min(1, t * 3))) * size, 0.45
				end, 0.08)
			end
			s.sparks(spot(0, 0, 0), 24, 4 * size, 0.8, 0.01)
			s.ripple(spot(0, 0.2, 0), 7 * size, 0.6)
			lamp(spot(-3 * size, tall, 1), 26, 5, 3.4, LONG + 1)
			lamp(spot(6 * size, 3, 5), 22, 2.4, 3.4, LONG + 1)
		end },
	}

	local shots = {
		{ 0, function(t)
			return spot(9.4 * size, 0.9 * size, 5 * size):Lerp(spot(8.6 * size, 0.7 * size, 4.6 * size), t), spot(0.4 * size, tall * 0.6, 0):Lerp(spot(0.4 * size, tall * 0.76, 0), t), 42 + 6 * t, -4
		end },
		{ 0.64, function(t)
			return spot(far + 5.5 * foe, 1, 6 * foe):Lerp(spot(far + 6.2 * foe, 0.9, 6.4 * foe), t), spot(0, 8, -1):Lerp(sun - Vector3.yAxis * 14, smooth(t * 1.4)), 58 + 6 * t, 5 - 5 * t
		end },
		{ 1.34, function(t)
			local angle = (if way.X > 0 then 0.5 else math.pi - 0.5) + (if way.X > 0 then 1 else -1) * t * 0.9
			return spot(far, 2.2 + t, 0) + kit.around(angle, 14.5 * foe), spot(far, 6.4 * foe, 0), 66, -4
		end },
		{ 2.02, function(t)
			return spot(far - 8.4 * foe, 1.6 * foe, 9.4 * foe):Lerp(spot(far - 7.6 * foe, 1.4 * foe, 8.6 * foe), t), spot(far, 4 * foe, 0), 62, 6
		end },
		{ 2.42, function(t)
			local foot = spot(far, 0, 0) -- летим следом за копьём
			local back = (sun - foot).Unit
			return sun:Lerp(foot, t ^ 1.6) + back * 34 * math.max(1, foe * 0.85) + Vector3.new(0, 5, 6), foot + back * 6, 50, 10
		end },
		{ HIT, function(t)
			local back = math.max(1, foe * 0.85)
			return spot(far - 8 * back, 2.2, 16.5 * back):Lerp(spot(far - 9.5 * back, 3, 19 * back), kit.out(t)), spot(far - 0.5, 6.6 * back, 0):Lerp(spot(far - 1, 5.4 * back, 0), smooth(t)), 62, 0
		end },
		{ 3.36, function(t)
			return spot(11 * size, 1.2 * size, 4.6 * size):Lerp(spot(9.4 * size, 0.9 * size, 3.8 * size), smooth(t)), spot(0, tall * 0.6, 0):Lerp(spot(0, tall * 0.76, 0), t), 44 + 4 * t, 4 - 4 * t
		end },
	}

	return {
		hit = HIT,
		long = LONG,
		light = { Brightness = 0.45, Ambient = Color3.fromRGB(58, 46, 52), OutdoorAmbient = Color3.fromRGB(70, 56, 56) },
		pole = function(): Vector3
			return pole
		end,
		plan = plan,
		shots = shots,
		sky = function(time: number): number
			return 0.16 + 0.84 * smooth(within(time, 0.75, 1.2))
		end,
		move = function(time: number)
			actor.cframe = CFrame.new(spot(0, 0, 0)) * s.face(time)
			local thrown = kit.out(within(time, HIT, HIT + 0.55))
			s.move(time, HIT - 0.35, CFrame.new(way * thrown * 5 * foe + Vector3.new(0, math.sin(thrown * math.pi) * 2.6, -4 * thrown)))
		end,
	}
end
