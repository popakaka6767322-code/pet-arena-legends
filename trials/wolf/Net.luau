-- Сетка из светящихся нитей: раскрывается на лету, накрывает зверя колпаком, он в ней бьётся, а потом она стягивается
-- в искру и улетает к хозяину или рвётся. Только картинка: кто пойман, решает Hunt.luau.
local Effects = require(script.Parent.Effects)
local Glow = require(script.Parent.Glow)
local Land = require(game:GetService("ReplicatedStorage").Shared.Land)

local Net = {}

local kit = Effects.kit
local up = Vector3.yAxis
local ROWS, COLS = 5, 9 -- рядов узлов от макушки до обода и узлов в ряду
local THREAD, CORE, DEEP = Color3.fromHex("6CFFDC"), Color3.fromHex("E6FFF8"), Color3.fromHex("18C8A8")
Net.COLOR = THREAD
local WRAP = 0.16 -- столько сетка накрывает
local GATHER, TEAR, FALL, FLIGHT = 0.34, 0.4, 0.55, 0.55

-- Форма: колпак. place: середина обода, макушка вдоль его «вверх», wide и long: полуоси обода, tall: высота.
type Cap = { place: CFrame, wide: number, long: number, tall: number }

local now: any = nil -- сетка всего одна

local function node(row: number, col: number): Vector3
	return now.spots[row][if row == 0 then 0 else col % COLS]
end

local function shape(cap: Cap, shiver: number)
	local time = os.clock() * 17
	for row = 0, ROWS do
		local down = row / ROWS * math.pi / 2
		local out, high = math.sin(down), math.cos(down) * cap.tall
		for col = 0, if row == 0 then 0 else COLS - 1 do
			local angle = (col + (row % 2) * 0.5) / COLS * 2 * math.pi -- через ряд со сдвигом: ячейки ромбами
			local at = cap.place * Vector3.new(math.cos(angle) * out * cap.wide, high, math.sin(angle) * out * cap.long)
			local seed = row * 7.3 + col * 3.1
			now.spots[row][col] = at + Vector3.new(math.noise(time, seed), math.noise(time, seed, 9) * (if row == ROWS then 0.2 else 1), math.noise(time, seed, 5)) * shiver
		end
	end
	now.cap = cap
end

local function blend(a: Cap, b: Cap, t: number): Cap
	return { place = a.place:Lerp(b.place, t), wide = a.wide + (b.wide - a.wide) * t, long = a.long + (b.long - a.long) * t, tall = a.tall + (b.tall - a.tall) * t }
end

local function dots(at: Vector3, count: number, size: number, speed: number)
	if Glow.ready() then
		Glow.spray("star", CFrame.new(at), {
			count = count,
			life = { 0.25, 0.7 },
			speed = { speed * 0.3, speed },
			size = { 0.9 * size, 0.6 * size, 0 },
			color = { CORE, THREAD, DEEP },
			bright = 1.6,
			spread = 180,
			drag = 3,
			spin = 200,
		})
	else
		kit.puff(at, kit.matter.Light, count, 0.7 * size, speed)
	end
end

local function flash(at: Vector3, size: number)
	if not Glow.ready() then
		kit.flare(at, kit.matter.Light, 2.4 * size)
		return
	end
	local turn = math.random() * 6
	Glow.quad("burst", CORE, 0.26, function(t)
		local wide = 7 * size * (0.4 + 0.6 * Glow.out(t))
		return Glow.facing(at, turn), wide, wide, 1 - t
	end, nil, { bright = 1.5, near = 3, thick = 0.2 })
	Glow.quad("dot", THREAD, 0.4, function(t)
		local wide = 9 * size * (0.7 + 0.3 * t)
		return Glow.facing(at), wide, wide, 0.8 * (1 - t) ^ 1.5
	end, nil, { near = 2 })
	Glow.lamp(at, THREAD, 20 * size, 2.5, 0.5)
end

-- Кольцо света расходится по земле.
local function ripple(at: Vector3, radius: number, seconds: number)
	if Glow.ready() then
		Glow.quad("ring", THREAD, seconds, function(t)
			local wide = 2 * radius * (0.25 + 0.75 * Glow.out(t))
			return CFrame.new(at + up * 0.35), wide, wide, (1 - t) ^ 1.4
		end, nil, { bright = 1.4 })
	else
		kit.wave(CFrame.new(at + up * 0.3), kit.matter.Light, radius, seconds)
	end
end

-- Все нити сразу. Живут, пока жива эта сетка.
local function weave()
	local mine, soft = now, Glow.ready()
	local function thread(row: number, col: number, other: number, last: number)
		local rim, frail = row == ROWS, math.random() < 0.5 -- такие лопаются первыми
		Glow.beam("thread", if rim then CORE else THREAD, 30, function(_, beam, first, final)
			if now ~= mine then
				return false
			end
			first.WorldPosition, final.WorldPosition = node(row, col), node(other, last)
			local wide = mine.thick * (if rim then 1.5 else 1) * (if soft then 1 else 0.22)
			beam.Width0, beam.Width1 = wide, wide
			beam.Transparency = NumberSequence.new(1 - math.clamp(mine.seen * (if frail then 1 - mine.torn else 1), 0, 1))
			beam.Brightness = mine.bright
			return nil
		end, nil, { face = true, thick = 0.15, near = 0.4 })
	end
	for col = 0, COLS - 1 do
		thread(0, 0, 1, col)
		thread(ROWS, col, ROWS, col + 1)
		for row = 1, ROWS - 1 do
			thread(row, col, row + 1, col)
			thread(row, col, row + 1, if row % 2 == 1 then col + 1 else col - 1)
		end
		if soft then -- грузики на ободе
			Glow.quad("dot", CORE, 30, function()
				if now ~= mine then
					return nil, 0, 0, 0
				end
				local wide = mine.thick * 2.6
				return Glow.facing(node(ROWS, col)), wide, wide, mine.seen
			end, nil, { bright = 1.4, near = 0.6 })
		end
	end
end

local function begin(mode: string)
	now.mode, now.began, now.from = mode, os.clock(), now.cap
end

-- from: откуда вылетает, size: рост бросившего.
function Net.throw(net, from: Vector3, size: number)
	now = { net = net, mode = "fly", began = os.clock(), start = from, size = size, spots = {}, seen = 1, torn = 0, bright = 1.3, thick = 0.26 + 0.1 * size, spin = 0 }
	for row = 0, ROWS do
		now.spots[row] = {}
	end
	shape({ place = CFrame.new(from), wide = 0.1, long = 0.1, tall = 0.1 }, 0)
	weave()
	if Glow.ready() then
		local mine = now
		Glow.tail("flow", DEEP, 1.2, 0.22, function()
			return mine.cap.place.Position, if mine.mode == "fly" then 2.4 * size else 0
		end, nil, 1.2)
	end
	dots(from, 12, size, 14 * size)
end

-- Накрывает существо.
function Net.hold(net, creature)
	if not now or now.net ~= net then
		return
	end
	now.creature, now.jerked = creature, -9
	begin("hold")
	ripple(creature.cframe.Position, 1.6 * creature:front() + 2, 0.45)
	flash(creature:middle(), 0.6 * creature.size + 0.3)
	dots(creature:middle(), 26, creature.size, 20 * creature.size)
end

-- Зверь рванулся, а хозяин затянул сетку. tight: насколько она уже затянута, torn: насколько порвана, от 0 до 1.
function Net.pull(net, good: boolean, tight: number, torn: number)
	if not now or now.net ~= net then
		return
	end
	local creature = now.creature
	now.jerked, now.tight, now.torn = os.clock(), tight, torn
	now.lean = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * (if good then 0.7 else 2) * creature.size
	dots(creature:middle(), if good then 16 else 30, 0.8 * creature.size, (if good then 14 else 26) * creature.size)
	if good then
		ripple(creature.cframe.Position, 1.3 * creature:front() + 1.5, 0.4)
	end
end

-- Стянулась в искру, искра летит к хозяину. shut: зверя больше не видно, home: где хозяин, done: искра долетела.
function Net.gather(net, creature, shut: () -> (), home: () -> Vector3?, done: (Vector3) -> ())
	local size = creature.size
	local middle = creature:middle()
	if now and now.net == net then
		now.creature = creature
		begin("gather")
	end
	task.delay(GATHER, function()
		shut()
		flash(middle, 0.9 * size + 0.4)
		ripple(creature.cframe.Position, 3 * size + 4, 0.6)
		dots(middle, 40, size, 30 * size)
		kit.shake(0.5)
		local last = middle
		local function path(t: number): Vector3
			local to = home() or last
			last = to
			local t2 = t * t * (3 - 2 * t)
			return middle:Lerp(to, t2) + up * (5 + 2.5 * size) * 4 * t2 * (1 - t2)
		end
		if Glow.ready() then
			Glow.tail("flow", THREAD, FLIGHT, 0.35, function(t)
				return path(t), 1.6 * size + 0.8
			end, nil, 1.5)
			for index, picture in { "dot", "star" } do
				Glow.quad(picture, if index == 1 then THREAD else CORE, FLIGHT, function(t)
					local wide = (if index == 1 then 4.5 else 3.4) * (0.5 + 0.4 * size)
					return Glow.facing(path(t), t * 9), wide, wide, 1
				end, nil, { bright = 1.8, near = 1, thick = 0.1 })
			end
			Glow.lamp(path, THREAD, 22, 2.2, FLIGHT)
		else
			kit.show("Rock", kit.bright(kit.matter.Light), FLIGHT, function(t)
				return CFrame.new(path(t)) * CFrame.Angles(t * 9, t * 7, 0), 0.8
			end)
		end
		task.delay(FLIGHT, function()
			local at = home() or last
			flash(at, 1.3)
			dots(at, 34, 1.2, 26)
			done(at)
		end)
	end)
end

function Net.tear(net)
	if now and now.net == net then
		begin("tear")
		dots(now.cap.place.Position + up * now.cap.tall * 0.5, 40, 0.5 + 0.6 * now.size, 34)
	end
end

-- Соскользнула или никого не задела.
function Net.fall(net)
	if now and now.net == net then
		begin("fall")
	end
end

function Net.clear()
	now = nil
end

-- Каждый кадр после того, как расставлены звери.
function Net.step(dt: number)
	if not now then
		return
	end
	local net, since = now.net, os.clock() - now.began
	if now.mode == "fly" then
		local size, open = now.size, math.min(1, 0.15 + net.way / (7 + 5 * now.size))
		now.spin += dt * 6
		local ahead = Vector3.new(net.dx, 0, net.dz)
		local share = math.min(1, net.way / (12 + 6 * size))
		local at = Vector3.new(net.x, 0, net.z)
		local floor = Land.height(net.x, net.z) + 1 + 1.7 * size
		at += up * (now.start.Y + (floor - now.start.Y) * share + math.sin(share * math.pi) * (1 + size))
		local back = (up * 0.45 - ahead).Unit -- обод впереди, макушка тянется сзади
		local wide = (1 + 2.1 * size) * open
		shape({ place = CFrame.fromMatrix(at, ahead:Cross(up), back) * CFrame.Angles(0, now.spin, 0), wide = wide, long = wide, tall = (1 + 1.4 * size) * (1.3 - 0.6 * open) }, 0.12 * size)
	elseif now.mode == "hold" then
		local creature, held = now.creature, since
		local jerk = math.max(0, 1 - (os.clock() - now.jerked) / 0.35) ^ 2
		local snug = 1 - 0.16 * (now.tight or 0) -- чем туже затянута, тем ближе к телу
		local frame = creature.cframe
		local right = frame.RightVector
		if right:Dot(now.from.place.RightVector) < 0 then
			right = -right
		end
		local long, tall, size = creature:front(), creature:height(), creature.size
		local flat = Vector3.new(right.X, 0, right.Z).Unit
		local over = {
			place = CFrame.fromMatrix(frame.Position + up * 0.25 + (now.lean or Vector3.zero) * jerk, flat, up),
			wide = math.max(0.62 * long, 0.5 * tall) * (1 + 0.2 * jerk) * snug + 0.4,
			long = long * 1.25 * (1 + 0.14 * jerk) * snug + 0.4,
			tall = tall * 1.18 * (1 + 0.16 * jerk) * snug + 0.3,
		}
		local k = math.min(1, held / WRAP)
		now.bright, now.thick = 1.2 + 1.3 * jerk, 0.28 + 0.12 * size
		shape(blend(now.from, over, 1 - (1 - k) ^ 2), (0.1 + 0.5 * jerk) * size)
	elseif now.mode == "gather" then
		local t = math.min(1, since / GATHER)
		local middle, small = now.creature:middle(), 1 - 0.96 * t * t
		local from = now.from
		now.bright = 1.6 + 2 * t
		now.thick *= math.exp(-dt * 2)
		shape({
			place = CFrame.new(from.place.Position:Lerp(middle, t * t)) * from.place.Rotation * CFrame.Angles(0, 3 * t * t, 0),
			wide = from.wide * small,
			long = from.long * small,
			tall = from.tall * small,
		}, 0.1)
		if t == 1 then
			now = nil
		end
	elseif now.mode == "tear" then
		local t = math.min(1, since / TEAR)
		local from, grow = now.from, 1 + 1.1 * Glow.out(t)
		now.torn, now.seen, now.bright = math.min(1, t * 5), (1 - t) ^ 1.3, 2.4 - 1.4 * t
		shape({ place = from.place + up * 1.5 * t, wide = from.wide * grow, long = from.long * grow, tall = from.tall * grow }, 2.2 * t)
		if t == 1 then
			now = nil
		end
	else
		local t = math.min(1, since / FALL)
		local from = now.from
		local at = from.place.Position
		local down = CFrame.fromMatrix(Vector3.new(at.X, Land.height(at.X, at.Z) + 0.3, at.Z), Vector3.new(from.place.RightVector.X, 0, from.place.RightVector.Z + 1e-3).Unit, up)
		now.seen = math.min(1, (1 - t) * 1.8)
		local wide = math.max(from.wide, 1 + 1.8 * now.size) -- ложится на землю раскрытой
		shape(blend(from, { place = down, wide = wide, long = wide, tall = 0.3 }, math.min(1, (t * 1.6) ^ 2)), 0.15)
		if t == 1 then
			now = nil
		end
	end
end

return Net
