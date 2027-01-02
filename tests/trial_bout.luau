-- Бои питомцев: роботы бьются на арене, меряем, сколько длится раунд и кто побеждает. Потом тот же бой через плохую связь:
-- то, что игрок видит у себя, должно сходиться с тем, что посчитал сервер.
-- luau -O2 --codegen tests/trial_bout.luau        проверка
-- luau -O2 --codegen tests/trial_bout.luau -a show подробная таблица, кто кого
local Hunt = require("../trials/wolf/Hunt")
local Bout = require("../trials/common/Bout")(Hunt)
local Land = require("../src/shared/Land")
local Layout = require("../src/shared/Layout")
local Rocks = require("../trials/common/Rocks")
local Ring = require("../trials/common/Ring")
Ring.raise(Land, Layout)

local SHOW = ({ ... })[1] == "show"
local place = Ring.place()
local DT = 1 / 30
local SEED = 5 -- жребий один и тот же при каждом запуске, иначе проверка иногда падала бы без причины

local heroes = {}
for species in Hunt.heroes do
	table.insert(heroes, species)
end
table.sort(heroes)

local function side(species: string, level: number, rank: number, skill: number?)
	return { species = species, level = level, rank = rank, name = species, bot = skill }
end

-- Бой двух роботов до конца: кто победил, сколько длились раунды.
local function fight(a, b): (number, { number })
	local bout = Bout.new(place, { a, b })
	Bout.begin(bout)
	local rounds, began = {}, 0
	for _ = 1, 30 * 900 do
		for _, event in Bout.tick(bout, DT) do
			if event.kind == "phase" and event.phase == "fight" then
				began = bout.world.time
			elseif event.kind == "phase" and event.phase == "over" then
				table.insert(rounds, bout.world.time - began)
			end
		end
		for _, hero in bout.heroes do
			assert(hero.x == hero.x and place.dry(hero.x, hero.z), "боец вышел за арену")
			assert(hero.hp <= hero.max and hero.stun < 2, "странное здоровье или оглушение")
		end
		if bout.phase == "end" then
			assert(math.max(bout.wins[1], bout.wins[2]) == Bout.WINS, "бой кончился раньше времени")
			return bout.champion, rounds
		end
	end
	error("бой не кончается")
end

local function median(list: { number }): number
	table.sort(list)
	return list[#list // 2 + 1]
end

-- Равные бойцы: раунд не мгновенный и не бесконечный, слабых и непобедимых видов нет.
local function checkFair()
	for _, level in if SHOW then { 5, 12, 20 } else { 5, 18 } do
		math.randomseed(SEED + level)
		local times, late, won, played = {}, 0, {}, {}
		for _, one in heroes do
			local line = {}
			for _, two in heroes do
				local score = 0
				for _ = 1, if SHOW then 6 else 4 do -- меньше нельзя: доля побед скачет от случая
					local champion, rounds = fight(side(one, level, 1, 0.55), side(two, level, 1, 0.55))
					score += if champion == 1 then 1 else 0
					played[one], played[two] = (played[one] or 0) + 1, (played[two] or 0) + 1
					local winner = if champion == 1 then one else two
					won[winner] = (won[winner] or 0) + 1
					for _, time in rounds do
						table.insert(times, time)
						late += if time > Bout.LONG - 0.5 then 1 else 0
					end
				end
				table.insert(line, string.format("%3d", score))
			end
			if SHOW then
				print(string.format("%-14s", one), table.concat(line, " "))
			end
		end
		local middle = median(times)
		print(string.format("Уровень %d: раунд обычно %.0f с, самый короткий %.0f с, до конца времени %.0f%%", level, middle, times[1], late / #times * 100))
		for _, species in heroes do
			local share = (won[species] or 0) / played[species]
			print(string.format("  %-14s побед %.0f%%", species, share * 100))
			assert(share > 0.15 and share < 0.85, `{species}: бои нечестные`)
		end
		assert(middle > 28 and middle < 55, "раунд слишком короткий или длинный")
	end
end

-- Редкий сильнее обычного, старший чуть сильнее младшего, но шанс есть у обоих.
local function checkRank()
	math.randomseed(SEED)
	local function share(a, b, times: number): number
		local won = 0
		for index = 1, times do
			local species = heroes[index % #heroes + 1]
			won += if fight(side(species, a[1], a[2], 0.55), side(species, b[1], b[2], 0.55)) == 1 then 1 else 0
		end
		return won / times
	end
	local times = if SHOW then 90 else 45
	for rank = 2, #Hunt.RARITY do
		print(string.format("Редкость %d против обычного: побед %.0f%%", rank, share({ 8, rank }, { 8, 1 }, times) * 100))
	end
	local older = share({ 20, 1 }, { 3, 1 }, times)
	print(string.format("Уровень 20 против 3: побед %.0f%%", older * 100))
	assert(older < 0.97, "младшему не победить")
	for _, pair in { { 20, 3, 20 }, { 4, 6, 6 }, { 1, 1, 5 } } do
		local bout = Bout.new(place, { side("AshWolf", pair[1], 1), side("AshWolf", pair[2], 1) })
		local a, b = bout.heroes[1], bout.heroes[2]
		assert(a.level == pair[3] and b.level == pair[3], "уровень в бою должен быть один на двоих")
		assert((a.max > b.max) == (pair[1] > pair[2]) and math.max(a.max / b.max, b.max / a.max) < 1.06, "старший сильнее, но чуть-чуть")
	end
end

-- Компьютер трёх сложностей: лёгкого побеждает и новичок, трудный равен сильному игроку. Вместо людей роботы, которые медлят и ошибаются.
local function checkBots()
	math.randomseed(SEED)
	local novice = { skill = 0.05, late = 0.42, burst = { 2, 4 }, rest = { 0.8, 1.6 }, slip = 0.3 }
	local strong = { skill = 0.5, late = 0.24, burst = { 5, 9 }, rest = { 0.3, 0.6 }, slip = 0.05 }
	local function share(man, bot): number
		local won, times = 0, if SHOW then 90 else 36
		for index = 1, times do
			local own, other = side(heroes[index % #heroes + 1], 6, 1), side(heroes[math.random(#heroes)], 6, 1)
			own.bot, other.bot = man, bot
			won += if fight(own, other) == 1 then 1 else 0
		end
		return won / times * 100
	end
	local easy, normal, hard = share(novice, Bout.BOTS[1]), share(novice, Bout.BOTS[2]), share(novice, Bout.BOTS[3])
	local best = share(strong, Bout.BOTS[3])
	print(string.format("Компьютер: новичок побеждает лёгкого в %.0f%%, обычного в %.0f%%, трудного в %.0f%%; сильный игрок трудного в %.0f%%", easy, normal, hard, best))
	assert(easy > 65 and easy > normal and normal > hard, "сложности перепутались или лёгкий слишком силён")
	assert(best > 25 and best < 75, "трудный должен быть равен сильному игроку")
end

-- Бой через связь: оба игрока видят своего бойца сразу, сервер узнаёт о нажатиях позже. lag: сколько секунд идёт письмо.
local function checkNet(one: string, two: string, lag: number, shake: number)
	math.randomseed(SEED)
	local sides = { side(one, 9, 2), side(two, 9, 1) }
	local bout = Bout.new(place, sides)
	local views = { Bout.join(place, sides, 1), Bout.join(place, sides, 2) }
	local brains = {}
	for index, view in views do -- робот смотрит на бой глазами игрока
		brains[index] = Bout.brain(setmetatable({ heroes = if index == 1 then { view.world.you, view.world.foe } else { view.world.foe, view.world.you } }, {
			__index = function(_, key)
				return if key == "phase" then view.phase else place
			end,
		}) :: any, index, 0.55)
	end
	local now, posts = 0, {}
	local function post(act: () -> (), sure: boolean?) -- sure: письма идут по порядку
		local at = now + lag + math.random() * shake
		if sure then
			at = math.max(at, posts.last or 0)
			posts.last = at
		end
		table.insert(posts, { at = at, act = act })
	end
	Bout.begin(bout)
	local far, worst, frames, jumps, seen, told = 0, 0, 0, 0, { {}, {} }, { {}, {} }
	local before = {}
	local due, after = { 0, 0 }, 0
	for step = 1, 60 * 400 do
		now += 1 / 60
		for index = #posts, 1, -1 do -- что дошло
			posts[index].go = posts[index].at <= now
		end
		local ripe = {}
		for index = #posts, 1, -1 do
			if posts[index].go then
				table.insert(ripe, table.remove(posts, index))
			end
		end
		table.sort(ripe, function(a, b)
			return a.at < b.at
		end)
		for _, letter in ripe do
			letter.act()
		end
		local events = Bout.tick(bout, 1 / 60)
		for index, view in views do
			local news = Bout.news(bout, events, index)
			if #news > 0 then
				for _, item in news do
					told[index][item.kind] = (told[index][item.kind] or 0) + 1
				end
				post(function()
					Bout.heard(view, news)
				end, true)
			end
			if step % 2 == 0 then
				local snap = Bout.wrap(Bout.snap(bout, index))
				assert(buffer.len(snap) < 900, "снимок не влезет в письмо")
				if math.random() > 0.03 then -- часть снимков теряется
					post(function()
						Bout.snapped(view, Bout.unwrap(snap) :: any)
					end)
				end
			end
			-- кадр игрока: у одного их 60 в секунду, у другого 30
			due[index] += 1 / 60
			local long = if index == 1 then 1 / 60 else 1 / 30
			if due[index] >= long - 1e-6 then
				due[index] = 0
				for _, event in Bout.play(view, brains[index](long), long) do
					seen[index][event.kind] = (seen[index][event.kind] or 0) + 1
				end
				local you = view.world.you
				local away = math.sqrt((view.x - Ring.X) ^ 2 + (view.z - Ring.Z) ^ 2) -- в письме числа чуть округлены
				assert(you.x == you.x and away < Ring.FIGHT + 0.01, "боец на экране вышел за арену")
				if view.phase == "fight" then
					local off = math.sqrt(view.offX ^ 2 + view.offZ ^ 2)
					far += off
					frames += 1
					worst = math.max(worst, off)
					local last = before[index]
					if last and math.sqrt((you.x - last[1]) ^ 2 + (you.z - last[2]) ^ 2) > long * 130 + 0.5 then
						jumps += 1
					end
				end
				before[index] = { you.x, you.z }
				local list = Bout.pack(view)
				if list then
					local sent = Bout.wrap(list)
					post(function()
						Bout.receive(bout, index, Bout.unpack(Bout.unwrap(sent)))
					end, true)
				end
			end
		end
		after += if bout.phase == "end" then 1 else 0
		if after > 60 then -- последние письма дошли
			break
		end
	end
	print(string.format("%s и %s, письмо идёт %d мс: расхождение в среднем %.2f стада, худшее %.1f, рывков %d, бой %.0f с", one, two, lag * 1000, far / frames, worst, jumps, bout.world.time))
	assert(bout.phase == "end", "бой по сети не кончился")
	for index, view in views do
		assert(view.phase == "end" and view.wins[1] == bout.wins[index] and view.wins[2] == bout.wins[3 - index], "счёт у игрока не такой, как на сервере")
		assert(seen[index].hurt == told[index].hurt and seen[index].die == told[index].die, "игрок увидел не все раны")
		assert((seen[index].skill or 0) > 20, "приёмы не видны")
	end
	assert(far / frames < 0.6 and jumps < frames * 0.004, "бойца дёргает")
end

-- Серверу могут прислать что угодно.
local function checkJunk()
	for _, junk in { nil, 5, "x", {}, { 1 }, { 0, 0, 0, 0, 0, 0, "a" }, { 0 / 0, 1, 1, 1, 1, 1, 1 }, { 1, 1, 1, 1, 1, 1, math.huge } } :: { any } do
		assert(#Bout.unpack(junk) == 0)
	end
	assert(Bout.unwrap("x") == nil and Bout.unwrap(buffer.create(3)) == nil)
	local frames = Bout.unpack({ 9, 1, 500, 0, 0, 0, 255 })
	assert(#frames == 1 and frames[1].dt == 0.05 and frames[1].az == 1 and frames[1].bite)
	-- кадров больше, чем прошло времени: лишние не ускоряют
	local bout = Bout.new(place, { side("AshWolf", 9, 1), side("StoneGolem", 9, 1) })
	Bout.begin(bout)
	while bout.phase ~= "fight" do
		Bout.tick(bout, DT)
	end
	local from = bout.heroes[1].z
	for _ = 1, 30 do
		local many = {}
		for index = 1, 30 do
			many[index] = { dt = 0.05, mx = 0, mz = -1, ax = 0, az = -1 }
		end
		Bout.receive(bout, 1, many)
		Bout.tick(bout, DT)
	end
	local went = from - bout.heroes[1].z
	assert(went < Hunt.speed(9) * 1.6 + 1, `обманщик пробежал {went} за секунду`)
	-- вышел из игры: победа другому
	Bout.quit(bout, 2)
	local last = Bout.tick(bout, DT)
	assert(bout.champion == 1 and last[1].phase == "end" and last[1].quit == 2)
	print("Мусор от игрока не мешает, быстрее времени не побежать, выход засчитан")
end

-- На арене ничего не мешает биться: предметы стоят за чертой, пол ровный и над водой, старая земля осталась прежней.
local function checkRing()
	for _, rock in Rocks(Layout, Ring.id) do
		local away = math.sqrt((rock.x - Ring.X) ^ 2 + (rock.z - Ring.Z) ^ 2) - rock.r
		assert(away > Ring.FIGHT + 1, `{Layout.props[rock.prop].kind} стоит там, где бьются: {math.round(away)} от середины`)
	end
	for angle = 0, 350, 10 do
		for away = 0, Ring.FIGHT, 5 do
			local x, z = Ring.X + math.sin(math.rad(angle)) * away, Ring.Z + math.cos(math.rad(angle)) * away
			assert(math.abs(Land.height(x, z) - Ring.FLOOR - 0.4) < 0.01 and Land.ground(x, z) > Land.water, "пол арены неровный")
		end
	end
	for _, start in place.starts do
		assert(Ring.free(start[1], start[2]), "боец появляется за чертой")
	end
	assert(not Ring.here(0), "арена налезла на другие острова")
	print("Арена в порядке: пол ровный, за чертой ничего не мешает")
end

checkRing()
checkJunk()
checkNet("AshWolf", "RiverDrake", 0.05, 0.02)
checkNet("StoneGolem", "StormGriffin", 0.12, 0.05)
checkNet("RiverDrake", "FrostBear", 0.02, 0)

checkBots()
checkFair()
checkRank()
