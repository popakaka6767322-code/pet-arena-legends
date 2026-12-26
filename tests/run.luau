-- Запуск: luau tests/run.luau
local Data = require("../src/shared/Data")
local Match = require("../src/shared/Match")
local Pets = require("../src/shared/Pets")
local Boss = require("../src/shared/Boss")
local Battle = require("../src/shared/Battle")
local Tower = require("../src/shared/Tower")
local Daily = require("../src/shared/Daily")
local Season = require("../src/shared/Season")
local Shop = require("../src/shared/Shop")
local Trade = require("../src/shared/Trade")
local Crystals = require("../src/shared/Crystals")
local Picture = require("../src/shared/Picture")
local Lock = require("../src/server/Lock")
local Land = require("../src/shared/Land")
local Layout = require("../src/shared/Layout")

local function eq(actual, expected, what: string)
	assert(actual == expected, `{what}: ожидалось {expected}, получено {actual}`)
end
local function half()
	return 0.5 -- разброс урона ровно 1
end
local function duel(mine, wild, random)
	return Battle.new({ mine }, wild, random or half)
end
local function act(battle, slot: number, wildSlot: number)
	local original = Battle.wildAction
	Battle.wildAction = function()
		return { kind = "ability", index = wildSlot }
	end
	local events = Battle.resolve(battle, { kind = "ability", index = slot })
	Battle.wildAction = original
	return events
end

-- Данные
for name, s in Data.species do
	local points = s.health / 60 + s.power / 12 + s.speed / 22
	assert(points > 2.3 and points < 2.7, name .. ": сумма очков")
	eq(#s.abilities, 6, name .. ": способности")
	for _, ability in s.abilities do
		assert(ability.fx, name .. ": у способности нет вида")
	end
end
-- Особый удар идёт столько, сколько длится его показ: сервер ждёт по этому числу
for _, name in { "AshWolf", "SeaSerpent" } do
	local longest = 0
	local pet = Pets.new(name, 1, 100)
	pet.abilities = { 6 }
	for _, event in act(duel(pet, Pets.new("StoneGolem", 1, 100)), 1, 1) do
		longest = math.max(longest, event.seconds)
	end
	eq(longest, 5, name .. ": длина особого удара")
end
-- Существа с текстурами: в Skins должны лежать все сетки и картинки, куски не длиннее предела Roblox
for name in Data.species do
	local model = require(`../src/shared/Creatures/{name}`) :: any
	if model.skin then
		local text, index = "", 1
		while true do
			local ok, piece = pcall(require, `../src/skins/{name}/{index}`)
			if not ok then
				break
			end
			assert(#piece < 199000, name .. ": слишком длинный кусок")
			text ..= piece
			index += 1
		end
		local pieces = string.split(text, "|")
		eq(#pieces, #model.meshes + 1, name .. ": сетки и картинки")
		for _, piece in pieces do
			eq(#piece % 4, 0, name .. ": текст картинок обрезан")
		end
	end
end
do -- книга-лавка: все листы на месте, и каждая картинка лежит внутри своего
	local text, index = "", 1
	while true do
		local ok, piece = pcall(require, `../src/skins/Tome/{index}`)
		if not ok then
			break
		end
		assert(#piece < 199000, "книга: слишком длинный кусок")
		text ..= piece
		index += 1
	end
	local sheets, art = string.split(text, "|"), require("../src/client/TomeArt") :: any
	for _, sheet in sheets do
		eq(#sheet % 4, 0, "книга: текст картинок обрезан")
	end
	local function fits(name: string, cell)
		assert(sheets[cell[1]] and cell[2] + cell[4] <= 1024 and cell[3] + cell[5] <= 1024, "книга: нет места картинки " .. name)
	end
	for name, cell in art do
		if type(cell[1]) == "table" then
			for _, frame in cell do
				fits(name, frame)
			end
		else
			fits(name, cell)
		end
	end
	eq(#art.fly, 21, "книга: кадры полёта и раскрытия")
	eq(#art.turn, 12, "книга: кадры перелистывания")
end
do -- один блок 8×8: общая яркость и две самые плавные волны, вниз и вправо
	local packed = buffer.create(4)
	buffer.writeu8(packed, 0, 3) -- записаны три частоты
	buffer.writei8(packed, 1, 32)
	local function draw(down: number, across: number, size: number)
		buffer.writei8(packed, 2, down)
		buffer.writei8(packed, 3, across)
		local pixels, after = Picture.decode(packed, 0, 8, size, { { quality = 2, axis = vector.one } }, function() end)
		eq(after, 4, "картинка: конец данных")
		return function(x: number, y: number): number
			local color = buffer.readu32(pixels, (y * size + x) * 4)
			eq(color // 65536, 0xFF00 + color % 256, "картинка: серый без прозрачности")
			return color % 256
		end
	end
	local flat, down, across = draw(0, 0, 8), draw(9, 0, 8), draw(0, 9, 8)
	local small = draw(9, 0, 4) -- для телефона: вдвое меньше точек, цвет средний между соседними
	for y = 0, 3 do
		assert(math.abs(small(1, y) - (down(1, y * 2) + down(1, y * 2 + 1)) / 2) < 2, "картинка: мелкая похожа на большую")
	end
	for point = 0, 63 do
		eq(flat(point % 8, point // 8), 160, "картинка: ровный серый") -- 128 + 32 * 4 * 2 / 8
		eq(down(point % 8, point // 8), across(point // 8, point % 8), "картинка: волны одинаковы")
	end
	assert(down(0, 0) > 185 and down(7, 7) < 135, "картинка: волна сверху вниз")
end
for level, row in { [1] = { 67, 12, 10 }, [10] = { 97, 17, 15 }, [25] = { 147, 26, 22 }, [50] = { 231, 41, 35 }, [100] = { 399, 71, 60 } } do
	local s = Pets.stats({ species = "CelestialStag", rarity = 2, level = level })
	eq(s.health, row[1], `здоровье {level}`)
	eq(s.power, row[2], `сила {level}`)
	eq(s.speed, row[3], `скорость {level}`)
end
eq(Data.familyMultiplier("Water", "Fire"), 1.5, "вода бьёт огонь")
eq(Data.familyMultiplier("Fire", "Water"), 0.67, "огонь по воде")
eq(Data.familyMultiplier("Light", "Shadow"), 1.5, "свет по тени")
eq(Data.familyMultiplier("Shadow", "Light"), 1.5, "тень по свету")
eq(Data.familyMultiplier("Fire", "Earth"), 1, "нейтрально")

-- Урон, порядок по скорости, горение: 3 тика
local b = duel(Pets.new("AshWolf", 2, 1), Pets.new("SeaSerpent", 2, 1))
local fire, water = Battle.active(b, 1), Battle.active(b, 2)
eq(act(b, 2, 1)[1].show.actor, 1, "быстрый ходит первым")
eq(water.health, water.maxHealth - math.round(13 * 0.7 * 0.67) - 4, "Жар и первый тик")
eq(fire.health, fire.maxHealth - 15, "Брызги с преимуществом")
fire.health = fire.maxHealth
act(b, 1, 1)
act(b, 1, 1)
eq(water.effects.burn, nil, "горение кончилось после трёх тиков")

-- Перезарядка 2: два хода недоступна, щит впитывает урон
b = duel(Pets.new("StoneGolem", 2, 1), Pets.new("CelestialStag", 2, 1))
act(b, 2, 1)
eq(Battle.isValid(b, 1, "ability", 2), false, "перезарядка, ход 1")
act(b, 1, 1)
eq(Battle.isValid(b, 1, "ability", 2), false, "перезарядка, ход 2")
eq(Battle.active(b, 1).health, Battle.active(b, 1).maxHealth - 10, "первый удар до щита, второй в щит")
act(b, 1, 1)
eq(Battle.isValid(b, 1, "ability", 2), true, "перезарядка прошла")

-- Уклонение, оглушение без повторов
local whirl = Pets.new("StormGriffin", 2, 75)
whirl.abilities = { 1, 4, 6 }
b = duel(whirl, Pets.new("CelestialStag", 2, 75))
act(b, 2, 1)
eq(Battle.active(b, 1).health, Battle.active(b, 1).maxHealth, "уклонился")
eq(Battle.active(b, 1).effects.dodge, nil, "уклонение потрачено")
act(b, 3, 1)
eq(Battle.active(b, 1).health, Battle.active(b, 1).maxHealth, "оглушённый не ходит")
eq(Battle.active(b, 2).stunImmune, true, "второй раз подряд нельзя")

-- Ловушка и замена
b = Battle.new({ Pets.new("AshWolf", 2, 1), Pets.new("SeaSerpent", 2, 1) }, Pets.new("CelestialStag", 2, 1), half)
eq(Battle.trapChance(b), 0, "здоровый не ловится")
Battle.active(b, 2).health = Battle.active(b, 2).maxHealth / 10
assert(math.abs(Battle.trapChance(b) - 0.72) < 1e-9, "шанс при 10% здоровья")
Battle.active(b, 1).health = 0
eq(Battle.mustReplace(b), true, "нужна замена")
eq(Battle.isValid(b, 1, "trap"), false, "сначала замена")
eq(Battle.defaultAction(b, 1).kind, "switch", "замена по таймеру")
Battle.resolve(b, { kind = "switch", index = 2 })
eq(Battle.active(b, 1).health, Battle.active(b, 1).maxHealth, "замена не тратит ход")
Battle.resolve(b, { kind = "trap" })
eq(b.caught, true, "поймали")
for _, bad in { { "ability", 9 }, { "ability", "x" }, { "ability", 0 / 0 }, { "switch", 2 }, { "switch" }, { "hack", 1 }, {} } do
	eq(Battle.isValid(b, 1, bad[1], bad[2]), false, "мусор от клиента")
end

-- Дуэли: любые отряды доходят до победы, пока один меняет бойца, другой ждёт
for index = 1, 1500 do
	local function squad()
		local pets = {}
		for slot = 1, 3 do
			local pet = Pets.new(Data.starters[math.random(#Data.starters)], math.random(4), 60 + math.random(20))
			table.insert(pets, pet)
		end
		return pets
	end
	local duel = Battle.duel(squad(), squad())
	local turns = 0
	while not Battle.winner(duel) do
		turns += 1
		assert(turns < 500, "дуэль зациклилась")
		local moves = {}
		for side = 1, 2 do
			if Battle.expects(duel, side) then
				moves[side] = Battle.defaultAction(duel, side)
				if index % 2 == 0 and turns % 3 == 0 and Battle.isValid(duel, side, "switch", 1 + turns % 3) then
					moves[side] = { kind = "switch", index = 1 + turns % 3 }
				end
			end
		end
		assert(moves[1] or moves[2], "в дуэли никто не ходит")
		Battle.resolve(duel, moves[1], moves[2])
	end
end
eq(Pets.ratingStake(1000, 1000), 16, "равные соперники")
eq(Pets.ratingStake(1400, 1000) < Pets.ratingStake(1000, 1400), true, "победа над сильным ценнее")

-- Замок записи: пока сервер A держит игрока, сервер B не может ни прочитать, ни затереть
local record = Lock.claim({ coins = 1 }, "A", 1000)
eq(record.lock.server, "A", "замок взят")
eq(Lock.claim(table.clone(record), "B", 1100), nil, "чужой живой замок")
eq(Lock.claim(table.clone(record), "A", 1100) ~= nil, true, "свой замок")
eq(Lock.write(record, { coins = 2 }, "B", 1100), nil, "чужую запись не затереть")
eq(Lock.write(record, { coins = 2 }, "A", 1100).lock.at, 1100, "автосохранение продлевает замок")
local released = Lock.write(record, { coins = 3 }, "A", 1200, true)
eq(released.lock, nil, "игрок ушёл, замок снят")
eq(Lock.write(released, { coins = 9 }, "A", 1201), nil, "опоздавшее автосохранение ничего не портит")
eq(Lock.claim(released, "B", 1201).coins, 3, "следующий сервер видит последнее сохранение")
eq(Lock.claim({ lock = { server = "A", at = 0 } }, "B", Lock.seconds + 1) ~= nil, true, "замок упавшего сервера истекает")

-- Обмен
local function owner(count: number, species: string)
	local result = Pets.newProfile()
	for index = 1, count do
		Pets.add(result, Pets.new(species, 1, index))
	end
	return result
end
local left, right = owner(4, "AshWolf"), owner(2, "SeaSerpent")
local deal = Trade.new(left, right, true)
eq(Trade.agree(deal, 1, deal.version), false, "пустой обмен не подтвердить")
eq(Trade.toggle(deal, 1, 99), false, "чужое существо не предложить")
eq(Trade.toggle(deal, 1, nil), false, "мусор от клиента")
for id = 1, 3 do
	eq(Trade.toggle(deal, 1, id), true, "до трёх существ")
end
eq(Trade.toggle(deal, 1, 4), false, "четвёртое не влезает")
eq(Trade.toggle(deal, 2, 2), true, "ответное существо")
eq(Trade.toggle(deal, 2, 1), false, "последнее существо не отдать")
local old = deal.version
eq(Trade.agree(deal, 1, old), true, "согласие")
Trade.toggle(deal, 2, 2)
Trade.toggle(deal, 2, 1)
eq(deal.ready[1], false, "правка снимает согласие")
eq(Trade.agree(deal, 1, old), false, "согласие на старую версию не принимается")
Trade.agree(deal, 1, deal.version)
eq(Trade.problem(deal) ~= nil, true, "нужны оба согласия")
Trade.agree(deal, 2, deal.version)
eq(Trade.problem(deal), nil, "обмен готов")
Trade.swap(deal)
eq(#left.pets, 2, "отдал трёх, получил одного")
eq(#right.pets, 4, "отдал одного, получил трёх")
eq(left.known.SeaSerpent, true, "полученный попал в книгу")
for _, one in { left, right } do
	local seen = {}
	for _, pet in one.pets do
		eq(seen[pet.id], nil, "id не повторяются")
		seen[pet.id] = true
	end
	eq(#one.team > 0, true, "отряд не пустой")
	for _, id in one.team do
		eq(seen[id], true, "в отряде только свои")
	end
end

-- Магазин
local buyer = owner(1, "AshWolf")
eq(Shop.buyTrap(buyer, "Silver"), false, "без монет не купить")
buyer.coins = 10000
eq(Shop.buyTrap(buyer, "Silver"), true, "ловушка куплена")
eq(buyer.traps.Silver, 1, "ловушка в запасе")
eq(buyer.coins, 9960, "монеты списаны")
eq(Shop.buyTrap(buyer, "нет такой") or Shop.aura(buyer, 5) or Shop.paint(buyer, 1, "x") or Shop.paint(buyer, 7, "Gold"), false, "мусор от клиента")
eq(Shop.aura(buyer, "Embers") and buyer.aura, "Embers", "аура куплена и надета")
eq(buyer.coins, 9460, "аура оплачена")
Shop.aura(buyer, "Embers")
eq(buyer.aura, nil, "аура снята")
Shop.aura(buyer, "Embers")
eq(buyer.coins, 9460, "второй раз платить не надо")
eq(Shop.paint(buyer, 1, "Gold") and buyer.pets[1].paint, "Gold", "окрас лёг")
eq(Shop.paint(buyer, 1, "Gold"), false, "тот же окрас второй раз не купить")
eq(Shop.paint(buyer, 1, nil) and buyer.pets[1].paint, nil, "окрас смыт")

-- Покупки за Robux
eq(Shop.aura(buyer, "Royal"), false, "особую ауру за монеты не купить")
Shop.setPasses(buyer, { Court = true, Storage = true })
eq(Shop.aura(buyer, "Royal") and buyer.aura, "Royal", "пропуск открывает ауру")
eq(Pets.limit(buyer), 400, "пропуск добавляет места")
Shop.setPasses(buyer, {})
eq(buyer.aura, nil, "без пропуска аура снята")
eq(Pets.limit(buyer), 200, "места снова обычные")
Shop.aura(buyer, "Embers")
Shop.setPasses(buyer, {})
eq(buyer.aura, "Embers", "аура за монеты остаётся")
-- Пробуждение
local sleeper, coins = buyer.pets[1], buyer.coins
sleeper.level, buyer.coins = 29, 99999
eq(Shop.awaken(buyer, sleeper.id), false, "рано по уровню")
sleeper.level, buyer.coins = 30, 999
eq(Shop.awaken(buyer, sleeper.id) or Shop.awaken(buyer, nil) or Shop.awaken(buyer, "x"), false, "мало монет или мусор")
buyer.coins = 6000
local before = Pets.stats(sleeper)
eq(Pets.open(sleeper, 6), false, "особая способность ещё закрыта")
eq(Shop.awaken(buyer, sleeper.id) and sleeper.stage, 1, "первое пробуждение")
eq(buyer.coins, 5000, "монеты за пробуждение")
eq(Pets.open(sleeper, 6) and not Pets.open(sleeper, 5), true, "открылась только особая способность")
eq(Pets.stats(sleeper).health > before.health and Pets.stats(sleeper).speed == before.speed, true, "здоровья больше, скорость та же")
eq(Shop.awaken(buyer, sleeper.id), false, "второе с 75 уровня")
sleeper.level = 75
eq(Shop.awaken(buyer, sleeper.id) and sleeper.stage, 2, "второе пробуждение")
sleeper.level = 100
eq(Shop.awaken(buyer, sleeper.id), false, "третьего нет")
eq(Battle.new({ sleeper }, sleeper).sides[1].pets[1].stage, 2, "соперник видит пробуждение")
local function special(stage: number?): number -- урон особой способности без случайности уровня и редкости
	local a, b = Pets.new("AshWolf", 2, 80), Pets.new("AshWolf", 2, 80)
	a.stage, a.abilities = stage, { 6 }
	local battle = Battle.new({ a }, b)
	math.randomseed(5)
	Battle.resolve(battle, { kind = "ability", index = 1 })
	return battle.sides[2].pets[1].maxHealth - battle.sides[2].pets[1].health
end
local more = special(2) / special(nil) -- поджог в конце хода растёт только с Силой
eq(more > 1.35 and more < 1.45, true, "вторая ступень усиливает особую способность")
sleeper.stage, sleeper.level, buyer.coins = nil, 1, coins
-- Общий босс
local lord = Boss.new(1, 2)
local weak, strong = owner(1, "SeaSerpent"), owner(4, "Behemoth")
eq(lord.health, 2 * Data.boss.health, "здоровья больше, когда игроков больше")
local fights = {}
for id, profile in { weak, strong } do
	local band = {}
	for _, pet in profile.pets do
		pet.level = if id == 1 then 3 else 80
		table.insert(band, pet)
	end
	local foe, options = Boss.foe(lord, band)
	eq(foe.level, if id == 1 then 3 else 80, "босс уровня отряда")
	fights[id] = Battle.new(band, foe, nil, options)
end
local function hurt(id: number, part: number) -- игрок снял боссу долю здоровья
	Boss.sync(lord, fights[id])
	local foe = fights[id].sides[2].pets[1]
	foe.health = math.max(0, math.floor(foe.health - foe.maxHealth * part + 0.5))
	Boss.land(lord, fights[id], id)
end
hurt(1, 0.25)
hurt(2, 0.25)
eq(math.round(lord.left * 100), 50, "здоровье общее")
eq(math.round(lord.hits[1] * 100) == 25 and math.round(lord.hits[2] * 100) == 25, true, "вклад считается в долях, уровень не важен")
fights[1].sides[2].pets[1].health += 5
Boss.land(lord, fights[1], 1)
eq(math.round(lord.left * 100), 50, "лечение босса не прибавляет общего здоровья")
local later = Battle.new(strong.pets, (Boss.foe(lord, strong.pets)), nil, select(2, Boss.foe(lord, strong.pets)))
eq(later.sides[2].pets[1].health, math.ceil(later.sides[2].pets[1].maxHealth * lord.left), "новый бой с тем, что осталось")
eq(Boss.reward(lord, weak, 3), nil, "кто не бил, без награды")
local _, few = Boss.reward(lord, weak, 1)
hurt(2, 1)
eq(lord.left, 0, "повержен")
eq(Boss.best(lord), 2, "сильнее бил второй")
local said, many = Boss.reward(lord, weak, 1)
eq(many > few and weak.bosses, 1, "победа считается и дороже ухода")
weak.bosses = Data.boss.wins - 1
local owned = #weak.pets
said = Boss.reward(lord, weak, 1)
eq(#weak.pets == owned + 1 and weak.pets[#weak.pets].species == lord.species and weak.bosses, 0, "за третью победу дарят босса")
strong.bosses = Data.boss.wins - 1
while #strong.pets < Pets.limit(strong) do
	Pets.add(strong, Pets.new("AshWolf", 1, 1))
end
Boss.reward(lord, strong, 2)
eq(strong.bosses, Data.boss.wins, "нет места: победы не пропали")
for _, species in Data.boss.species do
	for _, slot in Data.boss.abilities do
		assert(Data.species[species].abilities[slot].power, `{species}: способность босса бьёт`)
	end
end
-- Сияющие
local star = Pets.new("AshWolf", 1, 5)
eq(Pets.look(star), nil, "обычное существо своего цвета")
star.shiny = true
Pets.add(buyer, star)
eq(buyer.shiny.AshWolf and Pets.look(star), "Shiny", "сияющее отмечено в книге и блестит")
star.paint = "Gold"
eq(Pets.look(star), "Gold", "купленный окрас важнее сияния")
eq(Battle.new({ star }, star).sides[2].pets[1].shiny, true, "сияние видно в бою")
eq(Shop.paint(buyer, star.id, nil) and Pets.look(star), "Shiny", "без окраса сияние вернулось")
Pets.release(buyer, star.id)
for name in Data.species do
	eq(#(Crystals[name] or {}), 9, "кристаллы есть у каждого: " .. name)
end

local flask = Shop.find(Data.robux, "Flask")
local realProduct = flask.product
flask.product = 77
eq(Shop.receive(buyer, 78, "a"), false, "чужой товар")
eq(Shop.receive(buyer, 77, "a") and Shop.receive(buyer, 77, "a"), true, "квитанция пришла дважды")
eq(buyer.flasks, 1, "а флакон один")
for index = 1, 150 do
	Shop.receive(buyer, 77, "x" .. index)
end
eq(#buyer.receipts, 100, "квитанции не копятся без конца")
flask.product = realProduct
buyer.flasks = 1
local painted, wealth = buyer.pets[1], buyer.coins
eq(Shop.paint(buyer, 1, "Astral", true) and painted.paint, "Astral", "окрас за флакон")
eq(buyer.flasks, 0, "флакон потрачен")
eq(Shop.paint(buyer, 1, "Frost", true) and painted.paint, "Frost", "тот же флакон на другой цвет")
eq(buyer.flasks, 0, "лишний флакон не появился")
eq(Shop.paint(buyer, 1, "Gold", false) and buyer.flasks, 1, "краска за монеты возвращает флакон")
eq(buyer.coins, wealth - 3000, "и стоит монет")
Shop.paint(buyer, 1, nil)
eq(buyer.flasks, 1, "за краску за монеты флакон не дают")
Shop.paint(buyer, 1, "Astral", true)
Pets.add(buyer, Pets.new("AshWolf", 1, 1))
eq(Shop.paint(buyer, buyer.pets[2].id, "Astral", true), false, "флаконов больше нет")
buyer.team = { buyer.pets[2].id }
Pets.release(buyer, 1)
eq(buyer.flasks, 1, "отпустили существо, флакон вернулся")
local fan, partner = owner(2, "AshWolf"), owner(2, "SeaSerpent")
fan.pets[1].paint = "Gold"
eq(Trade.toggle(Trade.new(fan, partner, false), 1, 1), false, "перекрашенного нельзя")
eq(Trade.toggle(Trade.new(fan, partner, false), 1, 2), true, "обычного можно")
eq(Trade.toggle(Trade.new(fan, partner, true), 1, 1), true, "где разрешено, можно всех")

-- Ловушки получше
local hunt = Battle.new({ Pets.new("AshWolf", 1, 50) }, Pets.new("ShadowPanther", 1, 50))
hunt.sides[2].pets[1].health = hunt.sides[2].pets[1].maxHealth / 2
eq(Battle.trapChance(hunt) < Battle.trapChance(hunt, 1) and Battle.trapChance(hunt, 1) < Battle.trapChance(hunt, 2), true, "чем дороже ловушка, тем выше шанс")
eq(Battle.trapChance(hunt, 2) <= Data.trapBestChance, true, "предел шанса")
eq(Battle.isValid(hunt, 1, "trap", 2) and not Battle.isValid(hunt, 1, "trap", 9), true, "номер ловушки проверяется")
hunt.sides[2].pets[1].rarity = 3
eq(Battle.isValid(hunt, 1, "trap", 1), false, "на эпических не действует")
eq(Battle.isValid(hunt, 1, "trap", nil), true, "обычную бросать можно всегда")

-- Задания дня
local days = Pets.newProfile()
Daily.refresh(days, 4)
eq(days.daily, nil, "до обучения заданий нет")
days.tutorial = true
Daily.refresh(days, 4)
local prey = days.daily.tasks[2].species
for round = 1, 5 do
	eq(Daily.gift(days), nil, "подарок только за все задания")
	local finished = Daily.count(days, { win = true, hunt = true, catch = round > 3 }, prey)
	eq(#finished, if round == 3 then 1 elseif round == 5 then 2 else 0, "выполненные задания")
end
eq(Daily.gift(days).rarity, 3, "подарок за день")
eq(Daily.gift(days), nil, "второго подарка нет")
Daily.refresh(days, 4)
eq(days.daily.gift, true, "в тот же день задания не меняются")
Daily.refresh(days, 5)
eq(days.daily.tasks[1].have, 0, "новый день, новые задания")
for _, task in days.daily.tasks do
	eq(Daily.describe(task):find("{"), nil, "описание задания без пропусков")
end

-- Коллекция
local profile = Pets.newProfile()
for floor = 1, 230 do
	local foe, options = Tower.foe(floor)
	eq(foe.level, math.min(floor, 100), "уровень этажа")
	eq(#foe.abilities > 0 and options.health >= 1.2, true, "соперник этажа готов к бою")
	eq(Tower.reward(floor) ~= nil, floor % 10 == 0, "подарок на каждом десятом этаже")
end
Pets.chooseStarter(profile, "CelestialStag")
eq(#profile.pets, 0, "олень не стартовый")
Pets.chooseStarter(profile, "AshWolf")
Pets.chooseStarter(profile, "SeaSerpent")
eq(#profile.pets, 1, "стартовый один")
Pets.toggleTeam(profile, 1)
eq(#profile.team, 1, "последнего из команды не убрать")
for _ = 1, 3 do
	Pets.add(profile, Pets.new("CelestialStag", 1, 1))
end
eq(#profile.team, 3, "команда заполняется до трёх")
eq(profile.known.CelestialStag, true, "пойманный попал в книгу")
Pets.toggleTeam(profile, 4)
eq(#profile.team, 3, "четвёртый не влезает")
local ember = Pets.find(profile, 1)
Pets.toggleAbility(profile, 1, 6)
eq(#ember.abilities, 2, "закрытую способность не взять")
Pets.toggleAbility(profile, 1, 2)
Pets.toggleAbility(profile, 1, 1)
eq(#ember.abilities, 1, "последнюю атаку не убрать")
Pets.gainXp(ember, 1e9)
eq(ember.level, 100, "предел уровня")
eq(#ember.abilities, 3, "набор дополнился")
while Pets.add(profile, Pets.new("CelestialStag", 1, 1)) do
end
eq(#profile.pets, Data.maxPets, "предел коллекции")

-- Отпустить можно только того, кто не в отряде
local before = #profile.pets
Pets.release(profile, profile.team[1])
Pets.release(profile, "x")
eq(#profile.pets, before, "из отряда не отпустить")
Pets.release(profile, profile.pets[#profile.pets].id)
eq(#profile.pets, before - 1, "отпустили")

-- Локации и хранитель
eq(Pets.unlocked(profile, "GreenHills"), false, "до обучения закрыто")
profile.tutorial = true
eq(Pets.unlocked(profile, "GreenHills"), true, "первая локация")
eq(Pets.unlocked(profile, "Нет такой"), false, "неизвестная локация")
local homes = {}
for index, location in Data.locations do
	local following = Data.locations[index + 1]
	if following then
		eq(Pets.unlocked(profile, following.id), false, following.id .. ": закрыта до хранителя")
		eq(following.min, location.max, following.id .. ": уровни идут подряд")
	end
	profile.guardians[location.id] = true
	if following then
		eq(Pets.unlocked(profile, following.id), true, following.id .. ": открыта победой")
	end
	for _, name in table.move(location.rares, 1, #location.rares, #location.wild + 2, { location.guardian.species, table.unpack(location.wild) }) do
		assert(Data.species[name], `{location.id}: нет вида {name}`)
		assert(not homes[name] and not Data.species[name].starter, name .. ": живёт в двух местах")
		homes[name] = location.id
	end
end
for _, name in Data.starters do
	homes[name] = "Square"
end
for _, event in Data.events do
	assert(Data.species[event.species] and not homes[event.species], `{event.id}: существо события живёт только в нём`)
	homes[event.species] = event.id
end
for name in Data.species do
	assert(homes[name], name .. ": негде встретить")
end

-- Сезонное событие
local function on(year: number, month: number, day: number): number
	return os.time({ year = year, month = month, day = day, hour = 12 })
end
local function dates(year: number, month: number, day: number): string
	local event, start = Season.now(on(year, month, day))
	return if event then `{event.id} {start}` else "нет"
end
eq(dates(2026, 12, 14), "нет", "накануне праздника")
eq(dates(2026, 12, 15), "Winter 2026", "первый день")
eq(dates(2027, 1, 1), "Winter 2026", "новый год, тот же праздник")
eq(dates(2027, 2, 28), "Winter 2026", "последний день")
eq(dates(2027, 3, 1), "нет", "праздник кончился")
local guest = owner(1, "AshWolf")
eq(Season.win(guest, on(2026, 11, 1)), nil, "вне праздника ничего")
eq(guest.season, nil, "вне праздника счёта нет")
guest.pets[1].level = 37
local need = Data.events[1].need
for _ = 1, need - 1 do
	eq(Season.win(guest, on(2026, 12, 31)), nil, "рано")
end
local present = Season.win(guest, on(2027, 1, 2))
eq(`{present.species} {present.level} {present.rarity}`, "Moroz 37 4", "подарок праздника по уровню отряда")
for _ = 1, need + 1 do
	eq(Season.win(guest, on(2027, 1, 3)), nil, "второго за сезон нет")
end
Season.refresh(guest, on(2027, 5, 1))
eq(guest.season.given, true, "после праздника ничего не сбрасывается")
Season.refresh(guest, on(2027, 12, 20))
eq(`{guest.season.wins} {guest.season.given}`, "0 false", "через год заново")
local crowded = owner(Pets.limit(guest), "AshWolf")
crowded.season = { id = "Winter", year = 2026, wins = need - 1, given = false }
local nothing, full = Season.win(crowded, on(2027, 2, 28))
eq(nothing == nil and full, true, "коллекция полна, подарок ждёт")
table.remove(crowded.pets)
eq(Season.win(crowded, on(2027, 3, 5)).species, "Moroz", "место появилось, подарок пришёл и после праздника")

b = Battle.new({ Pets.new("AshWolf", 2, 9) }, Pets.new("MossBoar", 2, 10), half, { health = 2, noTrap = true })
eq(Battle.active(b, 2).health, Battle.active(b, 2).maxHealth, "хранитель начинает здоровым")
eq(Battle.active(b, 2).maxHealth, 2 * Pets.stats(Pets.new("MossBoar", 2, 10)).health, "здоровье хранителя")
eq(Battle.isValid(b, 1, "trap"), false, "хранителя не поймать")
b = Battle.new({ Pets.new("AshWolf", 2, 1) }, Pets.new("GoblinRaider", 1, 1), half, { sureTrap = true })
eq(Battle.trapChance(b), 0, "целого не поймать и в обучении")
Battle.active(b, 2).health -= 1
eq(Battle.trapChance(b), 1, "в обучении ловушка срабатывает всегда")

-- Подбор соперников
eq(Match.level({ Pets.new("AshWolf", 1, 40), Pets.new("AshWolf", 1, 1) }), 40, "уровень отряда по сильнейшему")
eq(table.concat({ Match.range(5, 0), Match.range(5, 30), Match.range(90, 0), Match.range(90, 30) }, " "), "1 2 5 10", "диапазон уровней")
local function pairsOf(...)
	local names = {}
	for _, pair in Match.pairs({ ... }) do
		table.insert(names, pair[1].name .. pair[2].name)
	end
	return table.concat(names, " ")
end
local function seeker(name: string, level: number, waited: number, rating: number?)
	return { name = name, level = level, waited = waited, rating = rating or 1000 }
end
eq(pairsOf(seeker("a", 10, 5)), "", "один ждёт")
eq(pairsOf(seeker("a", 10, 5), seeker("b", 11, 9)), "ba", "соседние уровни")
eq(pairsOf(seeker("a", 10, 99), seeker("b", 12, 9)), "", "новичку в очереди такая разница пока велика")
eq(pairsOf(seeker("a", 10, 99), seeker("b", 12, 31)), "ab", "оба ждали, диапазон шире")
eq(pairsOf(seeker("a", 50, 9), seeker("b", 53, 8), seeker("c", 51, 7)), "ac", "ближе по уровню")
eq(pairsOf(seeker("a", 50, 9), seeker("b", 50, 8, 1300), seeker("c", 50, 7, 1010), seeker("d", 50, 6)), "ad bc", "ближе по рейтингу, никто не взят дважды")

-- Случайные бои до конца: не зависают, здоровье в границах
math.randomseed(1)
local order = {}
for name in Data.species do
	table.insert(order, name)
end
table.sort(order)
local rounds, wins, count = 0, 0, 6000
for i = 1, count do
	local level = math.random(1, 100)
	local function pet()
		local p = Pets.new(order[math.random(#order)], Pets.rollRarity(math.random), level)
		local open = {}
		for index, ability in Data.species[p.species].abilities do
			if index > 1 and ability.level <= level then
				table.insert(open, index)
			end
		end
		p.abilities = { 1 }
		while #p.abilities < 3 and #open > 0 do
			table.insert(p.abilities, table.remove(open, math.random(#open)))
		end
		return p
	end
	local battle = Battle.new({ pet(), pet(), pet() }, pet())
	local turns = 0
	while Battle.winner(battle) == nil do
		turns += 1
		assert(turns < 500, "бой не кончается")
		local action = if Battle.mustReplace(battle) then Battle.defaultAction(battle, 1) else nil
		while action == nil do
			local kind = if math.random() < 0.9 then "ability" else "switch"
			local index = math.random(3)
			if Battle.isValid(battle, 1, kind, index) then
				action = { kind = kind, index = index }
			end
		end
		assert(#Battle.resolve(battle, action) > 0, "ход без событий")
		for _, side in battle.sides do
			for _, p in side.pets do
				assert(p.health >= 0 and p.health <= p.maxHealth and p.health % 1 == 0, "здоровье вне границ")
			end
		end
	end
	rounds += turns
	wins += if Battle.winner(battle) == 1 then 1 else 0
end
-- От места появления видны все алтари: на линии взгляда нет ничего крупного.
do
	local eye = Land.islands.Square.arrival
	for _, altar in Layout.altars do
		local dx, dz = altar.x - eye[1], altar.z - (eye[2] + 14) -- камера позади игрока
		for _, prop in Layout.props do
			local solid = Layout.solid[prop.kind]
			if prop.island == "Square" and solid and prop.kind ~= "Altar" then
				local reach = math.max(solid[1][1], solid[1][3]) / 2 * prop.scale
				local px, pz = prop.x - eye[1], prop.z - (eye[2] + 14)
				local part = (px * dx + pz * dz) / (dx * dx + dz * dz)
				if reach > 2 and part > 0 and part < 1 then
					local off = math.sqrt((px - dx * part) ^ 2 + (pz - dz * part) ^ 2)
					assert(off > reach + 2, `{prop.kind} заслоняет алтарь: {altar.species}`)
				end
			end
		end
	end
end

print(`Всё в порядке. {count} случайных боёв: в среднем {rounds / count} ходов, побед {100 * wins // count}%`)
