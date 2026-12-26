-- Воздух: небо закручивается в глаз бури, смерч уносит врага вверх вместе с полом, молния вбивает его обратно.
local HIT, LONG = 2.72, 4.15

return function(s)
	local kit, spot, within, smooth, show, lamp = s.kit, s.spot, s.within, s.smooth, s.show, s.lamp
	local actor, target, far, size, foe, tall = s.actor, s.target, s.far, s.size, s.foe, s.tall
	local wide, column = math.max(1.6, foe * 2), 34 * math.max(1, foe * 0.8) -- смерч: толщина и высота
	local lifted = 15 * math.max(1, foe * 0.8) -- куда уносит врага
	local eye = spot(far, 60, 0)
	local dust = s.smoke

	-- Где враг: подъём по спирали, миг наверху, падение.
	local function carried(time: number): (Vector3, number)
		local up = smooth(within(time, 1.25, 2.15))
		local fall = within(time, 2.5, HIT) ^ 1.6
		local angle = up * 9 + math.max(0, time - 2.15) * 1.5
		return Vector3.new(0, lifted * up * (1 - fall), 0) + kit.around(angle, 1.7 * foe * math.sin(up * math.pi * 0.8) * (1 - fall)), angle * (1 - fall)
	end

	local plan = {
		{ 0, function()
			actor:play("Buff")
			s.play("storm", 0.7)
			s.shine(2.5, 0.9)
			lamp(spot(5 * size, 2, 2), 18, 2.2, 0.1, 1.2)
			for index = 1, 5 do -- ветер обвивает бойца
				show("Swirl", if index % 2 == 0 then s.hot else s.matter, 1.1, function(t)
					local grow = size * (0.55 + index * 0.13)
					return CFrame.new(spot(0, 0.1, 0)) * CFrame.Angles(0, index * 1.3 + t * 7, 0), Vector3.new(grow, size * 1.1 * (0.3 + t), grow), 0.25 + 0.75 * t * t
				end, index * 0.07)
			end
			s.sparks(spot(0, 0, 0), 14, 4 * size, 0.7, 0.05)
			s.ripple(spot(0, 0.2, 0), 9 * size, 0.7, 0.1)
		end },
		{ 0.68, function() -- смерч спускается из глаза бури
			s.play("storm", 0.45)
			kit.shake(0.6)
			target:play("Hit", 0.5)
			for index, kind in { "Funnel", "Funnel", "Core" } do
				show(kind, s.own, LONG - 0.68, function()
					local time = s.clock()
					local down = kit.out(within(time, 0.68, 1.3))
					local burst = kit.out(within(time, HIT, HIT + 0.6))
					local fat = wide * (0.5 + 0.5 * down) * (if index == 2 then 1.35 else 1) * (1 + burst * 2.4)
					return CFrame.new(spot(far, column * (1 - down), 0)) * CFrame.Angles(0, time * (if index == 2 then -6.5 else -9) + index * 2, 0),
						Vector3.new(fat, column / 10 * down + 0.02, fat),
						math.max(if index == 1 then 0 elseif index == 2 then 0.35 else within(time, 1.15, 1.34) * 0.86, burst, if time < HIT then (if index == 3 then 1 else 0.86) * within(time, 2.36, 2.42) else 0)
				end)
			end
			for index = 1, 26 do -- плиты пола отрываются и кружат
				local angle, reach = index * 2.4, (5.6 + index % 7 * 1.3) * foe
				local late, climb = 0.35 + index * 0.02, 5 + index * 5 % 11 * 1.7
				local turn = kit.roll()
				show("Slab", s.matter, HIT - 0.68 - late, function(t)
					local up = smooth(math.min(1, t * 1.5))
					local at = spot(far, 0.2 + climb * up, 0) + kit.around(angle - t * 7, reach * (1 - 0.35 * up))
					return CFrame.new(at) * CFrame.Angles(t * 5, t * 4, 0) * turn, (0.35 + index % 4 * 0.2) * math.min(1, t * 9)
				end, late)
			end
			kit.crack(spot(far, 0.2, 0), s.matter, 8 * foe, 1.8, 0.45)
			kit.puff(spot(far, 1, 0), dust, 26, 3.5, 20, 8)
			lamp(spot(far, 16, 4), 46, 4, 0.9, 2.4)
		end },
		{ 1.3, function()
			s.play("storm", 0.5)
			lamp(spot(far + 1, 3, 3), 30, 3, 1.3, 2.2)
		end },
		{ 2.04, function() -- боец собирает молнии
			s.strike(HIT - 0.06)
			s.play("bolt", 1.3)
			lamp(spot(4 * size, tall, 4 * size), 26, 5, 2.04, 2.5)
			for index = 1, 5 do
				local at = spot(0, tall * 0.7, 0)
				kit.bolt(at + kit.around(index * 1.3, 7 * size, 4 + math.random() * 7), at, s.matter, 0.8 * size, index * 0.07)
			end
		end },
		{ 2.46, function() -- из глаза бури бьёт молния
			s.play("bolt", 0.5)
			local top = spot(far, lifted, 0) + (carried(2.46)) * Vector3.new(1, 0, 1)
			for index = 1, 4 do
				kit.bolt(eye + kit.around(index * 1.6, 7), top + Vector3.yAxis * s.high * 0.6, s.matter, 2.2 * foe, index * 0.035)
			end
			lamp(top + Vector3.new(0, 3, 4), 40, 9, 2.46, HIT)
		end },
		{ HIT, function()
			local at = spot(far, 0.1, 0)
			s.play("slam", 0.6)
			s.play("burst", 0.8)
			kit.shake(1.5)
			s.crater(at, 1.1 * foe, 3.36 - HIT)
			for index = 1, 3 do
				kit.bolt(eye + kit.around(index * 2.1, 9), at, s.matter, 4 * foe, (index - 1) * 0.06)
			end
			s.ripple(at + Vector3.yAxis * 0.2, 36, 0.8)
			s.ripple(at + Vector3.yAxis * 1.4, 26, 0.65, 0.05)
			for index = 1, 13 do
				local out = CFrame.new(at) * CFrame.Angles(0, index * 2 * math.pi / 13, 0)
				s.flame(out * CFrame.new(0, 0, 2.6 * foe), 1 + math.random() * 0.6, 1.8 + math.random() * 1.2, 0.6, 0, math.rad(48 + math.random() * 20))
			end
			for index = 1, 24 do -- всё, что кружило, падает
				local angle = index * 2.4
				s.chunk(at + kit.around(angle, (3 + index % 6) * foe, 4 + index % 7 * 2), kit.around(angle, 6 + math.random() * 9, 6 + math.random() * 9), 0.4 + index % 4 * 0.22, 0.95, 0, true)
			end
			kit.puff(at + Vector3.yAxis * 2, dust, 34, 5.5, 30, 5)
			kit.debris(at + Vector3.yAxis * 2, at.Y, s.matter, 26, 18)
			lamp(at + Vector3.yAxis * 5, 48, 9, HIT, HIT + 0.7)
		end },
		{ 3.36, function() -- буря стихла, глаз открыт
			actor:play("Buff", 1.5)
			s.play("aura", 0.7)
			s.ripple(spot(0, 0.2, 0), 7 * size, 0.6)
			for index = 1, 26 do
				local angle, reach, high = index * 2.4, 3 * size + math.random() * 7, math.random() * 8
				show(if index % 3 == 0 then "Rock" else "Blade", s.matter, 1, function(t)
					local at = spot(0, high + t, 0) + kit.around(angle - t * 2.2, reach)
					return CFrame.new(at) * CFrame.Angles(t * 6 + index, t * 4, 0), 0.13 * math.min(1, t * 8)
				end)
			end
			lamp(spot(7 * size, 5, 5), 26, 2.5, 3.36, LONG + 1)
		end },
	}

	local shots = {
		{ 0, function(t)
			return spot(9.2 * size, 0.9 * size, 5 * size):Lerp(spot(8.4 * size, 0.7 * size, 4.4 * size), t), spot(0.6 * size, tall * 0.55, 0):Lerp(spot(0.6 * size, tall * 0.76, 0), t), 40 + 8 * t, -5
		end },
		{ 0.68, function(t)
			return spot(far - 11 * foe, 1, 9 * foe):Lerp(spot(far - 10 * foe, 0.8, 8 * foe), t), spot(far, 22, 0):Lerp(spot(far, 12, 0), smooth(t)), 74, 6
		end },
		{ 1.34, function(t, time)
			local body = spot(far, s.high * 0.4, 0) + (carried(time)) -- при промахе там пустой вихрь
			return spot(far - 2.4 * foe, 0.7, 2.4 * foe):Lerp(spot(far - 2 * foe, 0.6, 2 * foe), t), body + Vector3.yAxis * 2, 82 - 14 * t, time * 40 % 360 - 60
		end },
		{ 2.04, function(t)
			return spot(8.4 * size, 0.8 * size, 4.8 * size):Lerp(spot(7.6 * size, 0.7 * size, 4.2 * size), t), spot(0, tall * 0.62, 0), 44 - 4 * t, 5
		end },
		{ 2.4, function(t, time)
			local body = spot(far, s.high * 0.4, 0) + (carried(time)) -- при промахе там пустой вихрь
			return spot(far - 8 * foe, lifted - 7 * foe, 9 * foe):Lerp(spot(far - 9 * foe, lifted * 0.35, 10 * foe), t * t), body + Vector3.yAxis * 5 * (1 - t), 66, -8
		end },
		{ HIT, function(t)
			local back = math.max(1, foe * 0.85)
			return spot(far - 8 * back, 2.4, 16 * back):Lerp(spot(far - 9.5 * back, 3.1, 18.5 * back), kit.out(t)), spot(far - 0.5, 6 * back, 0):Lerp(spot(far - 1, 4.8 * back, 0), smooth(t)), 62, 0
		end },
		{ 3.36, function(t)
			return spot(10.4 * size, 1.4 * size, 5.4 * size):Lerp(spot(9 * size, 1 * size, 4.6 * size), smooth(t)), spot(0, tall * 0.58, 0):Lerp(spot(0, tall * 0.76, 0), t), 42 + 5 * t, 4 - 4 * t
		end },
	}

	return {
		hit = HIT,
		long = LONG,
		light = { Brightness = 0.7, Ambient = Color3.fromRGB(52, 70, 76), OutdoorAmbient = Color3.fromRGB(64, 92, 98) },
		dawn = 3.3,
		pole = function(time: number): Vector3 -- глаз бури над врагом, а в конце за спиной бойца
			return if time < 3.36 then eye - spot(far / 2, 0, 0) else Vector3.new(0, 0.42, -0.3) - s.way * 0.85
		end,
		spin = 0.35,
		plan = plan,
		shots = shots,
		sky = function(time: number): number
			return 0.55 + 0.45 * smooth(within(time, 0.5, 0.9)) + (if time > 2.46 and time < HIT and time * 24 % 2 < 1 then 0.4 else 0)
		end,
		move = function(time: number)
			actor.cframe = CFrame.new(spot(0, 0, 0)) * s.face(time)
			local shift, angle = carried(time)
			s.move(time, 0.95, CFrame.new(shift) * CFrame.Angles(0, angle, 0))
		end,
	}
end
