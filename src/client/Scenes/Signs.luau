-- Свой удар каждого существа: небо, вступление и финал берутся у его стихии, а бьёт огромная вещь самого существа.
-- Десять способов удара (ACTS), какому существу какой: SIGNS. Кого здесь нет, у того сцена стихии целиком.
-- Каждый удар идёт одинаково: вещь появляется и видно, насколько она больше врага, замах, миг темноты, удар, угли гаснут.
local Signs = {}

-- act: способ. kind: деталь Fx. big: во сколько раз крупнее обычного. count: сколько штук. jaw: у головы есть челюсть.
-- turn: насколько повёрнута лицом к камере. down: деталь остриём вверх, бьёт остриём вниз. spin: крутится вокруг своей оси, оборотов в секунду.
Signs.of = {
	Djinn = { act = "gaze", kind = "Lamp", eye = Vector3.new(0, 2.6, -6.8) },
	ElfRanger = { act = "fly", kind = "Arrow", spin = 1.2 },
	ForestSpirit = { act = "slash", kind = "Leaf" },
	Harpy = { act = "fall", kind = "Talon", big = 1.6 },
	Sabertooth = { act = "bite", kind = "Saber", big = 0.95 },
	SkyDragon = { act = "fall", kind = "Island", big = 1.35 },
	Thunderbird = { act = "fly", kind = "Bird", big = 1.2 },

	Basilisk = { act = "cage", kind = "Petal", count = 7 },
	Behemoth = { act = "rise", kind = "Peak", big = 1.3 },
	Gargoyle = { act = "gaze", kind = "Goyle", eye = Vector3.new(0, -2.4, -3.4) },
	KoboldMiner = { act = "fly", kind = "Cart", big = 1.2 },
	Minotaur = { act = "cage", kind = "Wall", count = 6 },
	MossBoar = { act = "rise", kind = "Boar", big = 1.35, turn = 0.6 },
	Owlbear = { act = "fall", kind = "Paw", big = 1.6 },
	StoneGolem = { act = "rise", kind = "Fist", big = 1.4, turn = 1 },
	Treant = { act = "cage", kind = "Root", count = 7, big = 1.7 },

	FlameLord = { act = "chop", kind = "FlameSword", big = 1.3 },
	GoblinRaider = { act = "rain", kind = "Knife", down = 8.6 },
	Kitsune = { act = "cage", kind = "Tail", count = 9 },
	Manticore = { act = "chop", kind = "Sting", ground = true },
	OniWarlord = { act = "chop", kind = "Club", big = 1.2 },
	OrcWarlord = { act = "march", kind = "Boot", stomp = true },
	Salamander = { act = "rise", kind = "Volcano" },
	SkeletonGuard = { act = "cage", kind = "Shield", count = 6, lift = 4.6, turn = math.pi },
	Wyvern = { act = "rise", kind = "Twister", big = 1.6, spin = 1.3 },

	AnubisGuard = { act = "gaze", kind = "Gate" },
	CelestialStag = { act = "rise", kind = "Stag", big = 1.35, turn = 0.6 },
	Phoenix = { act = "fall", kind = "Sun", big = 1.3 },
	Qilin = { act = "fly", kind = "Dragon", big = 1.4 },
	Sphinx = { act = "gaze", kind = "SunDisk", spin = 0.12 },
	StormTitan = { act = "fall", kind = "Thunder", big = 2.3, down = 5, wide = 2.3 },
	WingedGuard = { act = "fall", kind = "HolySword", big = 1.7, down = 9.2, wide = 1.6 },

	BoneDragon = { act = "bite", kind = "Skull" },
	Cerberus = { act = "bite", kind = "Hound", count = 3 },
	DeathKnight = { act = "march", kind = "GraveSword" },
	Leshy = { act = "cage", kind = "Thorn", count = 8, big = 1.6 },
	Lich = { act = "fall", kind = "Crown", big = 1.25 },
	Nightmare = { act = "fly", kind = "Horse", count = 5 },
	RavenPriest = { act = "fly", kind = "Raven", count = 9, big = 0.7 },
	Werewolf = { act = "slash", kind = "Claw", big = 1.25 },

	AbyssGuardian = { act = "cage", kind = "Tentacle", count = 7, big = 1.6 },
	DragonTurtle = { act = "fly", kind = "Turtle", big = 1.3 },
	FrostBear = { act = "rain", kind = "Icicle" },
	FrostGiant = { act = "chop", kind = "IceClub", big = 1.25 },
	Hydra = { act = "bite", kind = "Hydra", count = 3 },
	MoonUnicorn = { act = "fall", kind = "Moon", big = 1.4, middle = 5 },
	Moroz = { act = "fly", kind = "Snowflake", big = 1.1, wheel = 2 },
	RiverDrake = { act = "chop", kind = "FinTail", ground = true },
	SwampShaman = { act = "cage", kind = "SwampHand", count = 6 },
}

-- Что нужно от стихии. Первая: небо.
Signs.parts = {
	Fire = { "Sky", "Slab", "Rift", "Crater", "Flame" },
	Water = { "Aurora", "Slab", "Pool", "Fissure", "Pit", "Jet" },
	Air = { "Vortex", "Slab", "Fissure", "Pit", "Jet" },
	Earth = { "Cave", "Slab", "Fissure", "Pit", "Jet" },
	Light = { "Heaven", "Slab", "Halo", "Fissure", "Pit", "Jet" },
	Shadow = { "Night", "Slab", "Iris", "Lid", "Puddle", "Fissure", "Pit", "Jet" },
}

local WHITE = Color3.fromHex("FFE9D2")
local OPEN = 0.66 -- столько длится вступление стихии
local DARK = 0.09 -- темнота перед ударом

local ACTS = {}

-- Падает с неба: сначала висит над врагом, потом камера смотрит вниз на крошечного врага, потом удар.
function ACTS.fall(s, sign, hit: number, last: number)
	local spot, within, smooth, far, foe, big = s.spot, s.within, s.smooth, s.far, s.foe, s.big
	local drop = hit - 0.3
	local top = 11 + 5 * big
	local base, shape = (sign.down or sign.middle or 0) * big, Vector3.new(sign.wide or 1, 1, sign.wide or 1) * big
	local place = CFrame.new(spot(far, 0, 0)) * s.ahead * (if sign.down then CFrame.Angles(math.pi, 0, 0) else CFrame.new())
	s.put(sign.kind, OPEN, last, function(time)
		local come = s.kit.out(within(time, OPEN, 1.3))
		local fall = within(time, drop, hit) ^ 1.8
		local high = base + (top + 26 * big * (1 - come)) * (1 - fall) + math.sin(time * 5) * 0.25 * (1 - fall)
		local turn = if sign.down then 0 else (time - OPEN) * 0.35 * (1 - fall)
		return CFrame.new(0, high, 0) * place * CFrame.Angles(0, turn, 0), shape * (0.6 + 0.4 * come), within(time, last - 0.1, last)
	end)
	return {
		{ OPEN, function()
			s.play("storm", 0.5)
			s.target:play("Hit", 0.5)
			s.kit.shake(0.5)
			s.lamp(spot(far, top * 0.7, 6 * big), 60, 2.4, OPEN + 0.1, hit)
			s.lamp(spot(far - 2, 7 * foe, 3 * foe), 24, 2.4, 1.3, hit, WHITE) -- враг виден и с высоты
			s.ripple(spot(far, 0.2, 0), 9 * foe, 0.9, 0.15)
			s.sparks(spot(far, 0, 0), 26, 7 * foe, 0.9, 0.03)
		end },
		{ drop, function()
			s.play("slash", 0.6)
			for index = 1, 10 do -- воздух рвётся следом
				local at = spot(far, 0, 0) + s.kit.around(index * 2.4, (2 + index % 4) * big)
				s.show("Ray", s.pale, 0.3, function(t)
					return CFrame.new(at + Vector3.yAxis * (top * (1.3 - t) + 6 * big)) * CFrame.Angles(math.pi / 2, 0, 0), Vector3.new(0.35, 0.35, 1.1) * big, 0.35 + 0.6 * t
				end, index * 0.012)
			end
		end },
	}, {
		{ OPEN, function(t)
			return spot(far + 8 * foe, 0.9, 6.4 * foe):Lerp(spot(far + 8.8 * foe, 0.8, 7 * foe), t), spot(far, s.high, 0):Lerp(spot(far, top * 0.86, 0), smooth(t * 1.7)), 58 + 12 * t, 5 - 5 * t
		end },
		{ 1.42, function(t)
			return spot(far - (6 - t) * big, top + (4 - t) * big, 8 * big), spot(far, top * 0.8, 0), 76, 10 * t - 5
		end },
		{ drop, function(t)
			return spot(far - 10 * big, 2 + t, 13 * big), spot(far, top * 0.55 * (1 - t) + 4 * big, 0), 66, 4
		end },
	}
end

-- Огромное оружие или хвост замахивается из-за спины бойца и рубит сверху.
function ACTS.chop(s, sign, hit: number, last: number)
	local spot, within, smooth, far, foe, size, big = s.spot, s.within, s.smooth, s.far, s.foe, s.size, s.big
	local long = 9.4
	local final = math.rad(if sign.ground then 82 else 112)
	local back = if sign.ground then -3.4 * size else math.min(-1, far - 17 * big)
	local scale = (far - back) / (long * math.sin(final))
	local low = if sign.ground then 0 else 1.2 - long * scale * math.cos(final)
	local begin = hit - 0.26
	s.put(sign.kind, OPEN, last, function(time)
		local come = s.kit.out(within(time, OPEN, 1.25))
		local wind = smooth(within(time, 1.3, begin))
		local cut = within(time, begin, hit) ^ 1.7
		local bounce = math.sin(within(time, hit, hit + 0.3) * math.pi) * 0.1
		local lean = -0.15 - 0.55 * wind + (final + 0.7) * cut - bounce
		local up = low - (1 - come) * (if sign.ground then 11 else -9) * scale + 1.4 * scale * wind * (1 - cut) * (if sign.ground then 0 else 1)
		return CFrame.new(spot(back, up, 0)) * s.ahead * CFrame.Angles(-lean, 0, 0) * CFrame.Angles(0, 1.2 * (1 - wind), 0), Vector3.new(1.35, 1, 1.35) * scale * (0.35 + 0.65 * come), within(time, last - 0.1, last)
	end)
	return {
		{ OPEN, function()
			s.play(if sign.ground then "slam" else "storm", 0.6)
			s.kit.shake(0.6)
			s.target:play("Hit", 0.5)
			s.lamp(spot(back + 3, 9 * scale, 5), 50, 2.4, OPEN + 0.1, hit + 0.3)
			s.lamp(spot(far - 3, 2, 6), 20, 1, 1.2, hit)
			if sign.ground then
				s.kit.crack(spot(back, 0.2, 0), s.matter, 5 * size, 1.5)
			end
			for index = 1, 22 do -- искры слетаются к оружию
				local from = spot(back, 5 * scale, 0) + s.kit.around(index * 2.4, 9 * scale, (index % 5 - 2) * 2 * scale)
				s.show("Star", s.pale, 0.55, function(t)
					return CFrame.new(from:Lerp(spot(back, 5 * scale, 0), t * t)), 0.22 * scale * math.sin(t * math.pi)
				end, index * 0.02)
			end
		end },
		{ hit - 0.8, function()
			s.strike(hit)
		end },
		{ begin, function() -- след от замаха
			s.play("slash", 0.5)
			for index = 1, 7 do
				s.show("Blade", s.pale, 0.3, function(t)
					local lean = -0.7 + (final + 0.7) * (index / 7)
					local reach = long * scale * (0.62 + 0.06 * (index % 3))
					return CFrame.new(spot(back, low, 0)) * s.ahead * CFrame.Angles(-lean, 0, 0) * CFrame.new(0, reach, 0) * CFrame.Angles(0, math.pi / 2, 0),
						Vector3.new(0.9, 0.8, 0.5) * scale * (1 - t * 0.5), 0.2 + 0.8 * t
				end, 0.05 + index * 0.022)
			end
		end },
	}, {
		{ OPEN, function(t)
			return spot(far + 7 * foe, 1, 7.4 * foe):Lerp(spot(far + 8 * foe, 0.9, 7.8 * foe), t), spot(back + 2, 3, -1):Lerp(spot(back + 3, 7.4 * scale, -1), smooth(t * 1.5)), 56 + 8 * t, 5 - 5 * t
		end },
		{ 1.42, function(t)
			return spot(far * 0.55, 2.2 * scale, (9.6 - t) * scale + 3), spot(far * 0.36, 5 * scale, 0), 70, 4 - 9 * t
		end },
		{ begin, function(t)
			return spot(far + 5.4 * foe, 0.9, 4.6 * foe), spot(back + far * 0.5 * t, 7 * scale * (1 - t) + 3, 0), 74, 8
		end },
	}
end

-- Встаёт из земли под врагом и поднимает его на себе, наверху взрыв.
function ACTS.rise(s, sign, hit: number, last: number)
	local spot, within, smooth, far, foe, size, big = s.spot, s.within, s.smooth, s.far, s.foe, s.size, s.big
	local tall = 9 * big
	local function up(time: number): number
		return 0.36 * s.kit.out(within(time, 1.36, 1.5)) + 0.64 * smooth(within(time, 1.5, hit - 0.3))
	end
	s.put(sign.kind, 1.3, last, function(time)
		local jolt = math.sin(within(time, hit, hit + 0.35) * math.pi) * 0.1
		local shiver = if time < hit then math.sin(time * 70) * 0.09 * big else 0
		return CFrame.new(spot(far + shiver, (up(time) - 1) * tall * 1.12 - 0.2, 0)) * s.ahead * CFrame.Angles(0, (sign.spin or 0) * (time - 1.3) * 2 * math.pi - s.way.X * (sign.turn or 0), 0),
			Vector3.new(1 - jolt, 1 + jolt * 1.4, 1 - jolt) * big, within(time, last - 0.1, last)
	end)
	s.leap = 1.2 -- при промахе враг отскакивает раньше, чем под ним вырастет вещь
	s.shift = function(time: number): CFrame -- враг едет наверх, потом слетает в сторону
		local thrown = within(time, hit, hit + 0.62)
		local high = tall * 0.94 * up(time) * (1 - thrown ^ 1.6) + math.sin(thrown * math.pi) * 5 * foe
		local rock = if time < hit then math.sin(time * 26) * 0.12 * up(time) else 0
		return CFrame.new(s.way * thrown * 7 * foe + Vector3.new(0, high, -3 * thrown)) * CFrame.Angles(0, if sign.spin then up(time) * 12 else 0, rock)
	end
	return {
		{ OPEN, function() -- разлом бежит к врагу
			s.play("slam", 0.6)
			s.kit.shake(0.8)
			s.rift(spot(2 * size, 0, 0), 0, far, 1.3, 0.5)
			for index = 1, 12 do
				local side = if index % 2 == 0 then 1 else -1
				s.chunk(spot(2 * size + index * (far - 2) / 12, 0.2, side * (0.8 + math.random())), Vector3.new(0, 6 + math.random() * 5, side * 3), 0.5 + math.random() * 0.4, 0.7, index * 0.04)
			end
			for index = 1, 3 do
				s.lamp(spot(index * far / 3, 1.4, 1), 18, 1.8, OPEN + index * 0.12, 1.7)
			end
		end },
		{ 1.36, function() -- пол вспучивается
			s.play("burst", 0.6)
			s.kit.shake(1.2)
			s.target:play("Hit", 0.6)
			s.crater(spot(far, 0.05, 0), 1.2 * big, last - 1.36)
			for index = 1, 18 do
				local angle = index * 2.4
				s.chunk(spot(far, 0.3, 0) + s.kit.around(angle, 3.4 * big), s.kit.around(angle, 5 + math.random() * 8, 8 + math.random() * 11), 0.5 + index % 4 * 0.3, 0.95)
			end
			s.kit.puff(spot(far, 1, 0), s.smoke, 34, 5, 26, 5)
			s.ripple(spot(far, 0.3, 0), 17 * big, 0.7)
			s.lamp(spot(far, 4, 8 * big), 44, 3, 1.36, hit + 0.4)
		end },
		{ hit - 0.8, function()
			s.strike(hit)
			s.lamp(spot(far + 3, tall + 7 * big, 7 * big), 26, 2, hit - 0.4, hit)
		end },
		{ hit, function() -- взрыв на вершине
			local crown = spot(far, tall, 0)
			for index = 1, 9 do
				s.flame(CFrame.new(crown) * CFrame.Angles(0, index * 0.7, 0) * CFrame.new(0, -1, 1.2 * big), 1.1 * big, 1.7 + index % 3 * 0.5, 0.6, 0, math.rad(20 + index * 4))
			end
			s.kit.debris(crown, s.floor, s.matter, 20, 18)
			s.lamp(crown + Vector3.new(0, 3, 5), 60, 5.4, hit, hit + 0.7)
		end },
	}, {
		{ OPEN, function(t)
			return spot(1.5 * size + far * 0.35 * t, 2.6, 8 + 1.6 * size), spot(far * (0.4 + 0.6 * t), 1 + t, 0), 56, 5
		end },
		{ 1.32, function(t)
			return spot(far - 6 * big, 1.6, (12 + 2.5 * t) * big), spot(far, (1.6 + 5.4 * smooth(t * 1.3)) * big, 0), 60 + 8 * t, 5 - 8 * t
		end },
		{ hit - 0.36, function(t) -- сверху: враг на вершине, земля далеко внизу
			return spot(far + 5.4 * big, tall + (9 - t) * big, 8.4 * big), spot(far, tall * 0.96 + foe, 0), 60, -6
		end },
	}
end

-- Собирается над бойцом и летит сквозь врага: одна вещь или целая стая.
function ACTS.fly(s, sign, hit: number, last: number)
	local spot, within, smooth, far, foe, size, big = s.spot, s.within, s.smooth, s.far, s.foe, s.size, s.big
	local count = sign.count or 1
	local each = big * (if count > 1 then 0.95 else 1.45)
	local from = Vector3.new(-5 * big, s.tall + 4.6 * big, 0)
	local rush = 0.62
	local function path(time: number, index: number): (Vector3, number)
		local late = (count - index) * 0.055 * (if count > 5 then 0.8 else 1) -- последней прилетает самая крупная
		local go = within(time, hit - rush - late, hit - late) ^ 1.7
		local through = within(time, hit - late, hit - late + 0.4)
		local fan = if count == 1 then Vector3.zero else Vector3.new(-(index % 3) * 2.2 * big, (index * 5 % 7 - 3) * 1.5 * big, (index % 2 * 2 - 1) * math.ceil(index / 2) * 2.1 * big) * (if index == count then 0 else 1)
		local start, goal = from + fan, Vector3.new(far, s.high * 0.5, 0) + fan * 0.3
		local at = start:Lerp(goal, go) + Vector3.new(through * 15 * big, through * 5 * big, 0)
		return at, through
	end
	for index = 1, count do
		local own = each * (if index == count and count > 1 then 1.45 else 1)
		s.put(sign.kind, OPEN + (index - 1) * 0.045, hit + 0.5, function(time)
			local at, gone = path(time, index)
			local come = s.grow(time, OPEN + (index - 1) * 0.045, 0.5)
			local sway = math.sin(time * 6 + index) * 0.3 * (1 - within(time, hit - rush, hit - 0.2))
			local dive = math.atan2(from.Y - s.high * 0.5, far + 5 * big) * within(time, hit - rush, hit - rush + 0.2)
			local turn = CFrame.Angles(-dive * (1 - gone * 2), 0, 0)
				* (if sign.wheel then CFrame.Angles(-time * sign.wheel * 6.28, 0, 0) elseif sign.spin then CFrame.Angles(0, 0, time * sign.spin * 6.28) else CFrame.Angles(0, 0, sway * 0.3))
			return CFrame.new(spot(at.X, at.Y + sway, at.Z)) * s.ahead * turn, own * come, gone ^ 2
		end)
	end
	return {
		{ OPEN, function()
			s.play("aura", 0.6)
			s.kit.shake(0.4)
			s.target:play("Hit", 0.5)
			s.lamp(spot(from.X + 3, from.Y, 8), 50, 2.4, OPEN + 0.1, hit - 0.3)
			for index = 1, 28 do -- сила стекается со всех сторон
				local angle = s.kit.around(index * 2.4, 11 * big, (index % 7 - 3) * 2 * big)
				s.show("Star", s.pale, 0.6, function(t)
					return CFrame.new(spot(from.X, from.Y, 0) + angle * (1 - t * t)), 0.24 * big * math.sin(t * math.pi)
				end, index * 0.018)
			end
			for index = 1, 3 do
				s.show("Ring", s.pale, 0.6, function(t)
					return CFrame.new(spot(from.X, from.Y, 0)) * s.ahead * CFrame.Angles(math.pi / 2, 0, 0), Vector3.new(1, 0.6, 1) * 1.9 * big * (1 - t), 0.3 + t * 0.4
				end, index * 0.14)
			end
		end },
		{ hit - 0.8, function()
			s.strike(hit)
		end },
		{ hit - rush, function()
			s.play("slash", 0.6)
			s.kit.shake(0.6)
			for index = 1, 6 do -- кольца пробитого воздуха
				local along = index / 7
				local at = path(hit - rush + rush * along ^ (1 / 1.7), count)
				s.show("Ring", s.pale, 0.4, function(t)
					return CFrame.new(spot(at.X, at.Y, at.Z)) * s.ahead * CFrame.Angles(math.pi / 2, 0, 0), Vector3.new(1, 0.5, 1) * big * (0.4 + 1.3 * t), 0.35 + 0.65 * t
				end, rush * along ^ (1 / 1.7))
			end
			for index = 1, 14 do
				local side = Vector3.new(0, math.random() * 9, -2.5 - math.random() * 9) * big -- за врагом, не перед камерой
				s.show("Ray", s.pale, 0.34, function(t)
					return CFrame.new(spot(from.X + (far + 8 - from.X) * t, 0.5, 0) + side) * s.ahead, Vector3.new(0.2, 0.2, 1.2) * big, 0.4 + 0.5 * t
				end, 0.1 + index * 0.028)
			end
		end },
	}, {
		{ OPEN, function(t)
			return spot(10 * size + 2, 1.1, 5.4 * size):Lerp(spot(11.4 * size + 2, 0.9, 6 * size), t), spot(0, s.tall * 0.6, 0):Lerp(spot(from.X + 4, from.Y * 0.76, 0), smooth(t * 1.6)), 54 + 16 * t, -5 + 5 * t
		end },
		{ hit - rush - 0.12, function(_, time) -- летим следом
			local at = path(time, count)
			if count > 1 then -- вся стая в кадре
				return spot(at.X - 4 * each, at.Y + 5 * each, 17 * each), spot(at.X + 2 * each, at.Y - 1, 0), 70, 7
			end
			return spot(at.X - 9.5 * each, at.Y + 3 * each, 6.4 * each), spot(at.X + 7 * big, at.Y - 1, 0), 66, 7
		end },
		{ hit - 0.2, function(t)
			return spot(far + 6.4 * foe, 1.2, 4.6 * foe), spot(far - 8 * (1 - t), s.high * 0.9, 0), 74 - 8 * t, -7
		end },
	}
end

-- Пасти выходят из темноты, раскрываются и захлопываются на враге.
function ACTS.bite(s, sign, hit: number, last: number)
	local spot, within, smooth, far, foe, big = s.spot, s.within, s.smooth, s.far, s.foe, s.big
	local count = sign.count or 1
	local each = math.max(big, s.size * 1.05) * (if count > 1 then 1.3 else 1.75)
	local begin = hit - 0.2
	for index = 1, count do
		local side = if index == 1 then 0 elseif index == 2 then 1 else -1 -- головы рядом, как у одного зверя
		local late = (index - 1) * 0.1
		local function head(time: number): (CFrame, number)
			local come = s.kit.out(within(time, OPEN + late, 1.35 + late))
			local lunge = within(time, begin, hit) ^ 1.6
			local away = (13 + math.abs(side) * 1.5 - 2 * within(time, 1.2, begin) - (if side == 0 then 7.4 else 6) * lunge) * each
			local high = (6.4 + math.abs(side) * 1.2 - 15 * (1 - come) - (3.6 + math.abs(side) * 0.8) * lunge) * each + math.sin(time * 4 + index) * 0.3
			local shake = if time > hit then math.sin((time - hit) * 32) * 0.13 * (1 - within(time, hit, hit + 0.55)) else 0
			local wide = 0.72 * smooth(within(time, 1.25 + late, 1.75 + late)) * (1 - lunge)
			return CFrame.lookAt(spot(far - away, high, side * (7.6 - 3.4 * lunge) * each), spot(far + 2 * each, high, 0)) * CFrame.Angles(-0.12 - 0.2 * lunge, shake, 0), wide
		end
		local function fade(time: number): number
			return within(time, last - 0.1, last)
		end
		s.put(sign.kind, OPEN + late, last, function(time)
			local at, wide = head(time)
			return at * CFrame.Angles(wide * 0.55, 0, 0), each, fade(time)
		end)
		s.put(sign.kind .. "Jaw", OPEN + late, last, function(time)
			local at, wide = head(time)
			return at * CFrame.Angles(-wide, 0, 0), each, fade(time)
		end)
	end
	s.shift = function(time: number): CFrame -- держит в зубах, треплет и бросает
		local held = within(time, hit, hit + 0.08) * (1 - within(time, last - 0.16, last + 0.1))
		return CFrame.new(0, 1.6 * foe * held, math.sin((time - hit) * 32) * 0.7 * held) * CFrame.Angles(0, 0, 0.5 * held)
	end
	return {
		{ OPEN, function()
			s.play("storm", 0.4)
			s.kit.shake(0.8)
			s.target:play("Hit", 0.4)
			s.kit.puff(spot(far - 12 * each, 1, 0), s.smoke, 40, 7, 24, 5)
			s.kit.crack(spot(far - 11 * each, 0.2, 0), s.matter, 9 * big, 1.8)
			s.lamp(spot(far - 5 * each, 9 * each, 9 * big), 54, 2.4, OPEN + 0.15, last)
			s.lamp(spot(far - 9 * each, 1, 6), 30, 1.8, OPEN, hit)
		end },
		{ 1.3, function() -- рёв
			s.play("aura", 0.4)
			s.kit.shake(1)
			for index = 1, 3 do
				s.show("Ring", s.pale, 0.55, function(t)
					return CFrame.new(spot(far - (8 - 9 * t) * each, 4.6 * each, 0)) * s.ahead * CFrame.Angles(math.pi / 2, 0, 0), Vector3.new(1, 0.5, 1) * each * (0.4 + 1.6 * t), 0.35 + 0.65 * t
				end, index * 0.12)
			end
		end },
		{ hit - 0.8, function()
			s.strike(hit)
		end },
	}, {
		{ OPEN, function(t)
			return spot(far + 6.6 * foe, 0.9, 5.4 * foe):Lerp(spot(far + 7.8 * foe, 0.8, 6 * foe), t), spot(far - 4, 2, -1):Lerp(spot(far - 8 * each, 6.4 * each, -1), smooth(t * 1.5)), 58 + 8 * t, 5
		end },
		{ 1.6, function(t)
			return spot(far + (4.6 - 2.4 * t) * each, 2.2 * each, (12 - 1.6 * t) * each), spot(far - (6 - t) * each, 5.4 * each, 0), 62, -6 + 8 * t
		end },
		{ begin - 0.02, function(t)
			return spot(far + 8 * foe, 1.3, 4.6 * foe), spot(far - 5 * each * (1 - t), 4.8 * each, 0), 78 - 8 * t, 8
		end },
	}
end

-- Встают кольцом вокруг врага и смыкаются.
function ACTS.cage(s, sign, hit: number, last: number)
	local spot, within, smooth, far, foe, big = s.spot, s.within, s.smooth, s.far, s.foe, s.big
	local count = sign.count
	local wide = math.max(6.6 * foe, count * 0.95 * big)
	local close = hit - 0.24
	for index = 1, count do
		local angle = (index + 0.5) * 2 * math.pi / count + math.pi / 2 -- перед камерой просвет
		local born = OPEN + 0.12 + (index - 1) * 0.62 / count
		s.put(sign.kind, born, last, function(time)
			local up = s.grow(time, born, 0.42)
			local shut = within(time, close, hit) ^ 1.6
			local pulse = math.sin(time * 5 + index) * 0.05 * (1 - shut)
			local reach = wide * (1 - 0.44 * shut) + within(time, hit, last) * 0.4
			local sway = 0.16 * smooth(within(time, 1.2, close)) * -1 + 0.42 * shut + pulse
			local at = spot(far, 0, 0) + s.kit.around(angle, reach)
			local face = CFrame.lookAt(at, spot(far, 0, 0))
			return face * CFrame.Angles(-sway, 0, 0) * CFrame.new(0, (sign.lift or -1.3) * big - 10.5 * big * (1 - math.min(1, up)), 0) * CFrame.Angles(0, sign.turn or 0, 0), big * (0.5 + 0.5 * up), within(time, last - 0.1, last)
		end)
	end
	s.shift = function(time: number): CFrame
		local held = smooth(within(time, 1.3, close)) * (1 - within(time, last - 0.2, last))
		return CFrame.new(0, 1.3 * foe * held + math.sin(time * 40) * 0.1 * held, 0)
	end
	return {
		{ OPEN, function()
			s.play("slam", 0.5)
			s.kit.shake(0.7)
			s.kit.crack(spot(far, 0.2, 0), s.matter, wide * 1.4, 2)
			s.ripple(spot(far, 0.2, 0), wide * 1.5, 0.8)
			s.lamp(spot(far, 7 * big, 3), 44, 2.4, OPEN + 0.2, hit)
			s.lamp(spot(far, 1, 0), 24, 1.8, 1, last)
			for index = 1, count do
				local at = spot(far, 0.2, 0) + s.kit.around((index + 0.5) * 2 * math.pi / count + math.pi / 2, wide)
				for piece = 1, 3 do
					s.chunk(at, s.kit.around(piece * 2.1 + index, 3 + math.random() * 3, 7 + math.random() * 6), 0.35 + math.random() * 0.4, 0.75, 0.12 + (index - 1) * 0.62 / count)
				end
			end
		end },
		{ 1.3, function()
			s.play("shield", 0.6)
			s.target:play("Hit", 0.4)
			s.sparks(spot(far, 0, 0), 26, 4 * foe, 0.7, 0.03)
		end },
		{ hit - 0.8, function()
			s.strike(hit)
		end },
		{ hit, function() -- изнутри рвётся свет
			for index = 1, 12 do
				local out = CFrame.new(spot(far, 3 * big, 0)) * CFrame.Angles(0, index * math.pi / 6, 0)
				s.show("Ray", s.pale, 0.5, function(t)
					return out * CFrame.Angles(0.25 * math.sin(index * 5), 0, 0), Vector3.new(0.7 * (1 - t), 0.7 * (1 - t), 1.2 + t) * big, 0.2 + 0.8 * t
				end)
			end
		end },
	}, {
		{ OPEN, function(t)
			return spot(far + 3 * foe, 1.4, 1.65 * wide):Lerp(spot(far - 2 * foe, 1.8, 1.75 * wide), t), spot(far, 2.4 * big, 0):Lerp(spot(far, 4.6 * big, 0), t), 62 + 4 * t, 5 - 5 * t
		end },
		{ 1.5, function(t) -- сверху: враг внутри кольца
			local eye = s.kit.around(math.pi / 2 - 0.5 + t * 0.9, 1.25 * wide, (21 - 2 * t) * math.min(big, 1.2))
			return spot(far, 0, 0) + eye, spot(far, 1.5 * big, 0), 62, -10 + 14 * t
		end },
		{ close, function(t)
			return spot(far - 0.3 * wide, 3, 2.35 * wide), spot(far - 0.2 * wide, 4.6 * big, 0), 62 - 6 * t, -5 -- напротив просвета
		end },
	}
end

-- Огромная вещь встаёт за бойцом, смотрит на врага и бьёт лучом.
function ACTS.gaze(s, sign, hit: number, last: number)
	local spot, within, smooth, far, foe, size, big = s.spot, s.within, s.smooth, s.far, s.foe, s.size, s.big
	local home = Vector3.new(-6.5 * size - 2 * big, s.tall * 0.7 + 7.2 * big, 0)
	local goal = spot(far, s.high * 0.45, 0)
	local each = 1.65 * big
	local eye = (CFrame.lookAt(spot(home.X, home.Y, 0), goal) * CFrame.new((sign.eye or Vector3.new(0, 0, -1)) * each)).Position -- откуда бьёт луч
	s.put(sign.kind, OPEN, last, function(time)
		local come = s.kit.out(within(time, OPEN, 1.4))
		local kick = math.sin(within(time, hit, hit + 0.4) * math.pi)
		local at = spot(home.X - kick * 1.6, home.Y - 17 * big * (1 - come) + math.sin(time * 3) * 0.3, 0)
		return CFrame.lookAt(at, goal) * CFrame.Angles(0, 0, (sign.spin or 0) * time * 6.28), each * (0.7 + 0.3 * come), within(time, last - 0.1, last)
	end)
	for index = 1, 3 do -- луч: яркая середина и две оболочки
		s.put("Ray", hit - 0.05, last - 0.12, function(time)
			local shoot = within(time, hit - 0.05, hit + 0.02)
			local calm = 1 - within(time, last - 0.4, last - 0.14)
			local thick = (0.9 + index * 0.75) * big * calm * (1 + 0.14 * math.sin(time * 60 + index * 2))
			local along = CFrame.lookAt(eye, goal)
			return along * CFrame.Angles(0, 0, time * (4 - index * 3)), Vector3.new(thick, thick, (goal - eye).Magnitude * 1.25 / 10 * shoot + 0.01), (index - 1) * 0.36
		end, if index == 1 then s.pale else s.matter)
	end
	return {
		{ OPEN, function()
			s.play("aura", 0.45)
			s.kit.shake(0.6)
			s.target:play("Hit", 0.4)
			s.lamp(spot(home.X + 9 * big, home.Y, 6), 56, 2.7, OPEN + 0.15, hit)
			s.kit.puff(spot(home.X, 1, 0), s.smoke, 30, 6, 20, 5)
			s.ripple(spot(home.X, 0.3, 0), 14 * big, 0.8)
		end },
		{ hit - 0.8, function() -- свет стягивается в одну точку
			s.strike(hit)
			s.play("aura", 1)
			for index = 1, 30 do
				local from = s.kit.around(index * 2.4, 9 * big, (index % 7 - 3) * 2.2 * big)
				s.show("Star", s.pale, 0.42, function(t)
					return CFrame.new(eye + from * (1 - t * t)), 0.26 * big * math.sin(t * math.pi)
				end, index * 0.012)
			end
			for index = 1, 4 do
				s.show("Ring", s.pale, 0.4, function(t)
					return CFrame.lookAt(eye, goal) * CFrame.Angles(math.pi / 2, 0, 0), Vector3.new(1, 0.5, 1) * 1.7 * big * (1 - t), 0.2 + t * 0.5
				end, index * 0.09)
			end
		end },
		{ hit, function()
			s.play("bolt", 0.5)
			for index = 1, 5 do -- волны вдоль луча
				local at = eye:Lerp(goal, index / 6)
				s.show("Ring", s.pale, 0.45, function(t)
					return CFrame.lookAt(at, goal) * CFrame.Angles(math.pi / 2, 0, 0), Vector3.new(1, 0.6, 1) * big * (0.3 + 0.9 * t), t
				end, index * 0.035)
			end
			s.lamp(goal + Vector3.new(0, 3, 6), 56, 4.8, hit, last)
		end },
	}, {
		{ OPEN, function(t)
			return spot(11.5 * size + 2, 1, 5.4 * size):Lerp(spot(13 * size + 2, 0.9, 6 * size), t), spot(0, s.tall * 0.6, 0):Lerp(spot(home.X, home.Y * 0.86, 0), smooth(t * 1.6)), 54 + 14 * t, -4 + 4 * t
		end },
		{ 1.5, function(t) -- из-за спины врага: какой он маленький
			return spot(far + (8 - t) * foe, 2.2 * foe, (5.4 - 0.8 * t) * foe), spot(home.X + 2, home.Y * 0.8, 0), 58 - 10 * smooth(t), 0
		end },
	}
end

-- Три огромных лезвия раскрываются за спиной бойца и рубят врага по очереди.
function ACTS.slash(s, sign, hit: number, last: number)
	local spot, within, smooth, far, foe, size, big = s.spot, s.within, s.smooth, s.far, s.foe, s.size, s.big
	local each = 1.15 * big
	local middle = Vector3.new(far, s.high * 0.55, 0)
	local LEAN = { 0.95, -0.95, 0.12 } -- наклон каждого удара
	local WHEN = { hit - 0.52, hit - 0.27, hit }
	for index = 1, 3 do
		local fan = (index - 2) * 0.72
		local rest_ = Vector3.new(-3.4 * size, s.tall * 0.62, 0)
		local strike = WHEN[index]
		s.put(sign.kind, OPEN + index * 0.08, strike + 0.4, function(time)
			local come = s.grow(time, OPEN + index * 0.08, 0.45)
			local go = smooth(within(time, strike - 0.34, strike - 0.1))
			local cut = within(time, strike - 0.1, strike + 0.12)
			local still = CFrame.new(spot(rest_.X, rest_.Y, 0)) * s.ahead * CFrame.Angles(0, 0, fan) * CFrame.new(0, 5.6 * each, 0) * CFrame.Angles(0.12 * math.sin(time * 4 + index), 0, 0)
			local roll = CFrame.new(spot(middle.X, middle.Y, 0)) * s.ahead * CFrame.Angles(0, 0, LEAN[index])
			local ready = roll * CFrame.new(0, (13 - 26 * cut) * each, 1.5 * each) * CFrame.Angles(-0.5 + cut, 0, 0)
			return still:Lerp(ready, go), each * come, within(time, strike + 0.12, strike + 0.36)
		end)
	end
	local plan: { any } = {
		{ OPEN, function()
			s.play("slash", 0.7)
			s.kit.shake(0.4)
			s.target:play("Hit", 0.4)
			s.lamp(spot(4 * size, s.tall * 1.4, 7 * size), 36, 2.4, OPEN + 0.1, hit)
			s.sparks(spot(0, 0, 0), 30, 5 * size, 0.8, 0.02)
			s.ripple(spot(0, 0.2, 0), 10 * size, 0.7)
		end },
		{ hit - 0.85, function()
			s.strike(hit)
		end },
	}
	for index = 1, 3 do
		table.insert(plan, index + 2, { WHEN[index] - 0.03, function() -- горящий след пореза
			s.play("slash", 0.6 + index * 0.1)
			s.kit.shake(0.7)
			s.target:play("Hit", 0.8)
			for line = 1, 3 do
				local at = CFrame.new(spot(middle.X, middle.Y, 0)) * s.ahead * CFrame.Angles(0, 0, LEAN[index]) * CFrame.new((line - 2) * 1.5 * big, 0, -0.8 * line)
				s.show("Ray", if line == 2 then s.pale else s.matter, 0.42, function(t)
					local long = 2.1 * big * s.kit.out(math.min(1, t * 5))
					return at * CFrame.new(0, 10 * long * 0.5, 0) * CFrame.Angles(-math.pi / 2, 0, 0), Vector3.new(0.4 * (1 - t) ^ 1.4 * big, 0.4 * (1 - t) ^ 1.4 * big, long), t * t
				end, line * 0.02)
			end
			s.kit.debris(spot(middle.X, middle.Y, 0), s.floor, s.matter, 8, 11, s.way)
			s.lamp(spot(far, 5, 5), 34, 3.6, WHEN[index] - 0.03, WHEN[index] + 0.2)
		end })
	end
	return plan, {
		{ OPEN, function(t)
			return spot(12 * size + 2, 1.2, 5 * size):Lerp(spot(13.4 * size + 2, 1, 5.6 * size), t), spot(0, s.tall * 0.6, 0):Lerp(spot(-2 * size, s.tall * 0.9, 0), smooth(t)), 56 + 14 * smooth(t * 1.4), -4 + 4 * t
		end },
		{ hit - 0.8, function(t)
			return spot(far + 6.4 * foe, 1.6 * foe, 9.4 * foe):Lerp(spot(far + 3 * foe, 1.4 * foe, 11 * foe), t), spot(far - 1, s.high * 0.6, 0), 62, 6 - 12 * t
		end },
	}
end

-- Сыплются с неба вокруг врага, последняя и самая большая: точно в него.
function ACTS.rain(s, sign, hit: number, last: number)
	local spot, within, smooth, far, foe, big = s.spot, s.within, s.smooth, s.far, s.foe, s.big
	local count = 15
	local top = 26 * big
	local lands = {}
	for index = 1, count do
		local final = index == count
		local own = big * (if final then 1.7 else 0.5 + index * 5 % 6 * 0.08)
		local spread = s.kit.around(index * 2.4, (4 + index * 7 % 9 * 0.9) * foe)
		local at = spot(far, 0, 0) + (if final then Vector3.zero else if spread.Z > 0 and spread.X * s.way.X < 0 then spread * Vector3.new(1, 0, -1) else spread) -- не перед камерой
		local land = if final then hit else 1.5 + (hit - 1.62) * index / count
		lands[index] = { at = at, land = land, size = own }
		local tilt = if final then CFrame.new() else CFrame.Angles((math.random() - 0.5) * 0.5, math.random() * 6, (math.random() - 0.5) * 0.5)
		s.put(sign.kind, OPEN + index * 0.03, last, function(time)
			local come = s.grow(time, OPEN + index * 0.03, 0.4)
			local fall = within(time, land - 0.24, land) ^ 1.5
			local high = (if sign.down then sign.down * own else 0) - 0.12 * 9 * own + (top + index % 4 * 2 * big) * (1 - fall)
			local hang = CFrame.Angles(0, time * 0.6 * (1 - fall), 0)
			return CFrame.new(at + Vector3.yAxis * high) * tilt * hang * (if sign.down then CFrame.Angles(math.pi, 0, 0) else CFrame.new()), own * come, within(time, last - 0.1, last)
		end)
	end
	local plan: { any } = {
		{ OPEN, function()
			s.play("rain", 0.5)
			s.target:play("Hit", 0.5)
			s.lamp(spot(far, top * 0.75, 8), 60, 2.7, OPEN + 0.1, hit)
			s.ripple(spot(far, 0.2, 0), 10 * foe, 0.9)
		end },
	}
	for index, drop in lands do
		if index < count then
			table.insert(plan, { drop.land, function()
				s.play("slam", 1.1 + math.random() * 0.3)
				s.kit.shake(0.35)
				s.kit.crack(drop.at + Vector3.yAxis * 0.2, s.matter, 5 * drop.size, 1)
				for piece = 1, 3 do
					s.chunk(drop.at, s.kit.around(piece * 2 + index, 4, 6 + math.random() * 5), 0.3 + math.random() * 0.3, 0.6)
				end
				if index % 3 == 1 then
					s.lamp(drop.at + Vector3.yAxis * 2, 18, 2.4, drop.land, drop.land + 0.3)
				end
			end })
		end
	end
	table.insert(plan, { hit - 0.8, function()
		s.strike(hit)
	end })
	return plan, {
		{ OPEN, function(t) -- взгляд врага вверх
			return spot(far + 4.4 * foe, 0.8, 5 * foe):Lerp(spot(far + 5 * foe, 0.7, 5.4 * foe), t), spot(far, s.high, 0):Lerp(spot(far - 1, top * 0.8, -1), smooth(t * 1.8)), 62 + 12 * t, 6 - 6 * t
		end },
		{ 1.44, function(t)
			return spot(far - 9 * foe, 3 * foe, 14 * foe):Lerp(spot(far - 5 * foe, 2 * foe, 15 * foe), t), spot(far, 4.6 * foe, 0), 64, -5
		end },
		{ hit - 0.24, function(t)
			return spot(far - 8 * big, 1.8, 11 * big), spot(far, top * 0.6 * (1 - t) + 4 * big, 0), 68, 5
		end },
	}
end

-- Шагают от бойца к врагу: каждый шаг ближе, последний самый большой.
function ACTS.march(s, sign, hit: number, last: number)
	local spot, within, smooth, far, foe, size, big = s.spot, s.within, s.smooth, s.far, s.foe, s.size, s.big
	local count = 8
	local steps = {}
	for index = 1, count do
		local final = index == count
		local own = big * (if final then 1.75 else 0.85)
		local along = if final then far else 2.4 * size + (far - 2.4 * size - 3 * big) * (index - 1) / (count - 2)
		local side = if final then 0 else (if index % 2 == 0 then 2.5 else -2.5) * big
		local land = if final then hit else 0.95 + (hit - 1.35) * (index - 1) / (count - 2)
		steps[index] = { at = spot(along, 0, side), land = land, size = own }
		s.put(sign.kind, land - 0.3, last, function(time)
			local go = within(time, land - (if sign.stomp then 0.2 else 0.1), land) ^ 1.5
			local gone = if sign.stomp and not final then smooth(within(time, land + 0.34, land + 0.6)) else 0
			local high = if sign.stomp then (1 - go) * 15 * own + gone * 9 * own else -12 * own * (1 - go) + 1.2 * own
			local lean = if sign.stomp then 0 else 0.16 * math.sin(index * 2.7)
			return CFrame.new(spot(along, high, side)) * s.ahead * CFrame.Angles(-lean, if sign.stomp then 0 else 0.8, lean), own, math.max(gone, within(time, last - 0.1, last), if time < land - 0.28 then 1 else 0)
		end)
	end
	if not sign.stomp then
		s.shift = function(time: number): CFrame -- последний меч подбрасывает врага
			local thrown = within(time, hit, hit + 0.62)
			return CFrame.new(s.way * thrown * 5 * foe + Vector3.new(0, math.sin(thrown * math.pi) * 9 * foe, -3 * thrown))
		end
	end
	local plan: { any } = {}
	for index, step in steps do
		if index < count then
			table.insert(plan, { step.land, function()
				s.play("slam", 0.95 - index * 0.05)
				s.kit.shake(0.4 + index * 0.07)
				s.kit.crack(step.at + Vector3.yAxis * 0.2, s.matter, 6 * step.size, 1.1)
				s.ripple(step.at + Vector3.yAxis * 0.2, 7 * big, 0.5)
				s.lamp(step.at + Vector3.new(0, 3, 3), 24, 2.4, step.land, step.land + 0.4)
				for piece = 1, 5 do
					s.chunk(step.at, s.kit.around(piece * 1.3 + index, 5, 7 + math.random() * 7), 0.35 + math.random() * 0.45, 0.7)
				end
			end })
		end
	end
	table.insert(plan, { hit - 0.7, function()
		s.strike(hit)
		s.target:play("Hit", 0.5)
	end })
	return plan, {
		{ OPEN, function(t)
			return spot(-3 * size, 5.4 * big, 13 * big):Lerp(spot(far * 0.3, 4 * big, 14 * big), t), spot(far * (0.15 + 0.35 * t), 3 * big, 0), 60, 5
		end },
		{ 1.44, function(t)
			return spot(far + 7.4 * foe, 1.2, 4.6 * foe):Lerp(spot(far + 8.2 * foe, 1, 5 * foe), t), spot(far * 0.35, 4.4 * big, 0), 60 + 6 * t, -6 + 4 * t
		end },
		{ hit - 0.22, function(t)
			return spot(far - 9 * big, 1.8, 13 * big), spot(far, 6 * big, 0), 66 - 4 * t, 6
		end },
	}
end

-- Собирает показ: base даёт сцена стихии, sign: чем бьёт это существо.
function Signs.scene(s, base, sign)
	local kit, spot, within, far, foe = s.kit, s.spot, s.within, s.far, s.foe
	local first, last = base.shots[1], base.shots[#base.shots]
	local ends = last[1]
	local hit = math.min(base.hit, ends - 0.7)
	s.big = math.clamp(math.max(foe, s.size * 0.72), 0.85, 1.7) * (sign.big or 1)
	s.pale = kit.bright(s.matter)
	local own = table.clone(s.own) -- у вещей свои цвета в точках
	own.plate = own.color

	-- Деталь живёт с секунды from до to, look считает по часам сцены.
	function s.put(kind: string, from: number, to: number, look, stuff)
		s.show(kind, stuff or own, to - from, function()
			return look(s.clock())
		end, from - s.clock())
	end
	-- Вырастает с перехлёстом.
	function s.grow(time: number, from: number, seconds: number): number
		local x = within(time, from, from + seconds)
		return x * (1 + 0.5 * (1 - x))
	end

	local plan, shots = ACTS[sign.act](s, sign, hit, ends)
	table.insert(plan, { hit, function() -- общий удар: осколки, языки стихии, волны, пыль, свет, долгие угли
		local at = spot(far, 0.1, 0)
		s.play("slam", 0.5)
		s.play("burst", 0.6)
		kit.shake(1.5)
		if sign.act ~= "rise" then
			s.crater(at, 1.15 * foe, ends - hit)
		end
		for index = 1, 12 do
			local out = CFrame.new(at) * CFrame.Angles(0, index * math.pi / 6, 0)
			s.flame(out * CFrame.new(0, 0, 3 * foe), 1 + math.random() * 0.7, 1.5 + math.random() * 1.2, 0.6, 0, math.rad(34 + math.random() * 28))
		end
		for index = 1, 24 do
			local angle = index * 2.4
			s.chunk(at + kit.around(angle, 2.6 * foe), kit.around(angle, 7 + math.random() * 12, 9 + math.random() * 14), 0.4 + index % 5 * 0.24, 0.85, 0, true)
		end
		s.ripple(at + Vector3.yAxis * 0.3, 36, 0.8)
		s.ripple(at + Vector3.yAxis * 1, 24, 0.65, 0.05)
		kit.crack(at, s.matter, 13 * foe, 1.4)
		kit.puff(at + Vector3.yAxis * 2, s.smoke, 36, 6, 30, 4)
		kit.debris(at + Vector3.yAxis * 2, at.Y, s.matter, 26, 18)
		s.lamp(at + Vector3.new(0, 6, 3), 54, 5.4, hit, hit + 0.7)
		for index = 1, 34 do
			local from = at + kit.around(index * 2.4, 2 + math.random() * 11 * foe, math.random() * 7)
			local lift, drift = 1.5 + math.random() * 3, math.random() * 6
			s.show("Star", if index % 3 == 0 then s.pale else s.matter, 1.1 + math.random() * 0.5, function(t)
				return CFrame.new(from + Vector3.new(math.sin(t * 4 + drift), t * lift, 0)), 0.13 * (1 - t) * math.min(1, t * 9) + 0.01
			end, 0.05)
		end
	end })
	s.lamp(spot(far * 0.5, 9 * math.min(s.big, 1.5), 13 * math.min(s.big, 1.5)), 70, 2.4, OPEN, ends, WHITE) -- белый свет сбоку: вещь читается на тёмном небе
	for _, step in base.plan do
		if step[1] < 0.6 or step[1] >= ends then
			table.insert(plan, step)
		end
	end
	table.sort(plan, function(a, b)
		return a[1] < b[1]
	end)

	table.insert(shots, 1, first)
	table.insert(shots, { hit, function(t)
		local back = math.max(1, foe * 0.85, s.big * 0.8)
		return spot(far - 8 * back, 2.2, 16.5 * back):Lerp(spot(far - 9.6 * back, 3.2, 19.5 * back), kit.out(t)), spot(far - 0.5, 6 * back, 0):Lerp(spot(far - 1, 5.4 * back, 0), t), 62, 0
	end })
	table.insert(shots, last)

	local scene = table.clone(base)
	scene.hit, scene.plan, scene.shots = hit, plan, shots
	scene.shade = function(time: number): number
		return if time >= hit - DARK and time < hit then 1 else 0
	end
	scene.sky = function(time: number): number
		return base.sky(time) * (1 - scene.shade(time))
	end
	scene.move = function(time: number)
		s.actor.cframe = CFrame.new(spot(if time >= ends then base.stand or 0 else 0, 0, 0)) * s.face(time)
		local thrown = kit.out(within(time, hit, hit + 0.55))
		s.move(time, s.leap or hit - 0.35, if s.shift then s.shift(time) else CFrame.new(s.way * thrown * 6 * foe + Vector3.new(0, math.sin(thrown * math.pi) * 3, -4 * thrown)))
	end
	return scene
end

return Signs
