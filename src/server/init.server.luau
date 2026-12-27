local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Data = require(ReplicatedStorage.Shared.Data)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Daily = require(ReplicatedStorage.Shared.Daily)
local Battle = require(ReplicatedStorage.Shared.Battle)
local Boss = require(ReplicatedStorage.Shared.Boss)
local Match = require(ReplicatedStorage.Shared.Match)
local Season = require(ReplicatedStorage.Shared.Season)
local Shop = require(ReplicatedStorage.Shared.Shop)
local Tower = require(ReplicatedStorage.Shared.Tower)
local Trade = require(ReplicatedStorage.Shared.Trade)
local Store = require(script.Store)
local World = require(script.World)

local BattleEvent = ReplicatedStorage.BattleEvent
local ProfileEvent = ReplicatedStorage.ProfileEvent
local TradeEvent = ReplicatedStorage.TradeEvent

local TURN_SECONDS = 20
local ASK_SECONDS = 20 -- сколько действует вызов на дуэль или обмен
local SEEK_SECONDS = 2 -- как часто подбираем пары
local REST_SECONDS = 8 -- после боя: прочитать итог, прежде чем найдётся соперник
local AUTOSAVE_SECONDS = 120
local TOP_SECONDS = 120 -- как часто обновляется доска лучших
local TOP_PLACES = 10
local DAY_SECONDS = 24 * 60 * 60

local SKIN_LIMIT = 700 -- столько раз за игру можно попросить текстуры: каждое существо в каждом окрасе с запасом

local sessions = {} -- [Player] = { profile, saves, battle?, wild, spawn?, turn, rest, paidTrade?, seek?, duel?, side?, trade? }
local asks = {} -- [кого позвали] = { from, at, kind }
local pendingSaves = 0

-- Коллекция

local function sendProfile(player, session)
	local board = player:FindFirstChild("leaderstats") -- таблица игроков Roblox показывает эту папку сама
	if not board then
		board = Instance.new("Folder")
		board.Name = "leaderstats"
		for _, name in { "Рейтинг", "Башня", "Существа" } do
			local value = Instance.new("IntValue")
			value.Name = name
			value.Parent = board
		end
		board.Parent = player
	end
	board["Рейтинг"].Value = session.profile.rating
	board["Башня"].Value = session.profile.tower
	board["Существа"].Value = #session.profile.pets
	local first = Pets.find(session.profile, session.profile.team[1])
	Daily.refresh(session.profile, os.time() // DAY_SECONDS)
	Season.refresh(session.profile, os.time())
	player:SetAttribute("Companion", first and first.species) -- кто идёт рядом, видят все
	player:SetAttribute("Paint", first and Pets.look(first))
	player:SetAttribute("Stage", first and first.stage)
	player:SetAttribute("Aura", session.profile.aura)
	ProfileEvent:FireClient(player, session.profile, session.saves)
end

-- Короткое сообщение игроку поверх игры.
local function say(player, text: string)
	ProfileEvent:FireClient(player, nil, nil, text)
end

-- false: сейчас сохранить не вышло. release: игрок уходит
local function save(player, session, release: boolean?): boolean
	if not session.saves then
		return true
	end
	pendingSaves += 1
	local saved, lost = Store.save(player.UserId, session.profile, release)
	pendingSaves -= 1
	if lost and sessions[player] == session then
		player:Kick("Вы вошли в игру на другом сервере. Ваши существа целы.")
	end
	return saved
end

-- Пропуска и правила для этого игрока. Roblox не ответил: верим прошлому разу, а обмен купленным закрыт.
local function checkRights(player, session)
	local owned = table.clone(session.profile.passes)
	for _, item in Data.robux do
		if item.pass and item.product > 0 then
			local success, has = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, item.product)
			end)
			if success then
				owned[item.id] = has or nil
			end
		end
	end
	local success, policy = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	session.paidTrade = success and policy.IsPaidItemTradingAllowed == true
	if sessions[player] == session then
		Shop.setPasses(session.profile, owned)
		sendProfile(player, session)
	end
end

local function join(player)
	local profile, saves = Store.load(player.UserId)
	if not profile then
		player:Kick("Не удалось загрузить ваших существ. Они целы, зайдите ещё раз через минуту.")
	elseif player.Parent then
		sessions[player] = { profile = profile, saves = saves, turn = 0, rest = 0, shone = {}, id = player.UserId }
		sendProfile(player, sessions[player])
		checkRights(player, sessions[player])
	elseif saves then
		Store.save(player.UserId, profile, true) -- ушёл, пока мы загружали: отпускаем запись
	end
end

local finishDuel, endTrade, answer, seek

local function leave(player)
	local session = sessions[player]
	if session and session.duel then
		finishDuel(session.duel, 3 - session.side, {})
	end
	if session and session.trade then
		endTrade(session.trade, `{player.DisplayName} уходит, обмен отменён`)
	end
	sessions[player], asks[player] = nil, nil
	if session then
		save(player, session, true)
	end
end

-- Пропуск куплен в игре. shortcut: верим событию, взломанный клиент может его подделать, но при входе checkRights
-- переспросит Roblox. Хватает, пока пропуска дают только место и ауры.
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, product, bought)
	local session = sessions[player]
	for _, item in Data.robux do
		if session and bought and item.pass and item.product == product then
			session.profile.passes[item.id] = true
			sendProfile(player, session)
			say(player, `Спасибо! «{item.name}» теперь ваша`)
		end
	end
end)

-- Квитанция за товар. Приходит после покупки, а незакрытая ещё и при каждом входе в игру.
-- Закрываем её, только когда покупка записана в сохранение: иначе деньги списаны, а товар пропал.
function MarketplaceService.ProcessReceipt(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	while player and player.Parent and not sessions[player] do
		task.wait(0.5) -- коллекция ещё загружается
	end
	local session = player and sessions[player]
	if session and Shop.receive(session.profile, receipt.ProductId, receipt.PurchaseId) then
		sendProfile(player, session)
		if save(player, session) then
			say(player, `Спасибо за покупку! Флаконов краски: {session.profile.flasks}. Они в магазине, на вкладке «Окрасы»`)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

ProfileEvent.OnServerEvent:Connect(function(player, kind, a, b, c)
	local session = sessions[player]
	if not session or session.battle or session.trade then
		return
	end
	if kind == "starter" then
		Pets.chooseStarter(session.profile, a)
	elseif kind == "team" then
		Pets.toggleTeam(session.profile, a)
	elseif kind == "ability" then
		Pets.toggleAbility(session.profile, a, b)
	elseif kind == "release" then
		Pets.release(session.profile, a)
	elseif kind == "trap" then
		Shop.buyTrap(session.profile, a)
	elseif kind == "aura" then
		Shop.aura(session.profile, a)
	elseif kind == "paint" then
		Shop.paint(session.profile, a, b, c == true)
	elseif kind == "awaken" then
		Shop.awaken(session.profile, a)
	elseif kind == "answer" then
		answer(player, a == true)
		return
	elseif kind == "seek" then
		seek(player, session, a == true)
		return
	elseif kind == "quiet" then
		session.profile.quiet = a == true -- музыка выключена
	end
	sendProfile(player, session)
end)

-- Бой

local function setFrozen(player, frozen: boolean)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root and not Workspace:GetAttribute("Live") then -- в пробе trials/live игрок бегает по арене
		root.Anchored = frozen
	end
end

local function earn(profile, xp: number, coins: number, lines: { string })
	profile.coins += coins
	table.insert(lines, `Опыт отряду: +{xp}, монеты: +{coins}`)
	for _, id in profile.team do
		local pet = Pets.find(profile, id)
		local gained = Pets.gainXp(pet, xp)
		if gained > 0 then
			local next = Data.awakenings[(pet.stage or 0) + 1]
			local ripe = next and pet.level >= next.level and pet.level - gained < next.level
			table.insert(lines, `{Data.species[pet.species].name}: уровень {pet.level}!{if ripe then " Можно пробудить в окне «Существа»" else ""}`)
		end
	end
end

-- Опыт и монеты за бой и задания дня
local function train(session, xp: number, coins: number, lines: { string })
	local profile, wild = session.profile, session.wild
	local kinds = { win = true, hunt = true, catch = session.battle.caught, tower = session.spawn and session.spawn.floor }
	for _, task in Daily.count(profile, kinds, wild.species) do
		table.insert(lines, `Задание дня выполнено: {Daily.describe(task)}`)
		local level = Pets.find(profile, profile.team[1]).level
		xp += 3 * Pets.xpForWin(level)
		coins += 5 * Pets.coinsForWin(level)
	end
	earn(profile, xp, coins, lines)
	local gift = Daily.gift(profile)
	if gift then
		Pets.add(profile, gift)
		table.insert(lines, `Все задания дня! Подарок: {Data.species[gift.species].name}, ур. {gift.level}`)
	end
	local guest, full = Season.win(profile, os.time())
	if guest then
		Pets.add(profile, guest)
		table.insert(lines, `Подарок праздника: {Data.species[guest.species].name}, ур. {guest.level}, редкость {Data.rarities[guest.rarity].name}!`)
	elseif full then
		table.insert(lines, "Подарок праздника ждёт: освободите место в коллекции")
	end
end

local function rewards(session, fled: boolean): { string }
	local battle, profile, spawn = session.battle, session.profile, session.spawn
	if fled then
		return { "Вы вышли из боя" }
	elseif spawn and spawn.boss then -- отряд пал, а за победу над боссом награждает endBoss
		local part = math.round((spawn.boss.hits[session.id] or 0) * 100)
		return { "Отряд пал", `Вы сняли боссу {part}% здоровья`, "Отряд уже отдохнул: возвращайтесь, пока босс здесь" }
	elseif not battle.caught and Battle.winner(battle) == 2 then
		return { "Поражение", "Отряд уже отдохнул, попробуйте ещё раз" }
	end

	local lines = { if battle.caught then "Существо поймано!" else "Победа!" }
	local floor = spawn and spawn.floor
	local xp = Pets.xpForWin(session.wild.level) * (if floor then 2 else 1)
	local coins = Pets.coinsForWin(session.wild.level) * (if floor then 2 else 1)
	if spawn and spawn.guardian and not profile.guardians[spawn.location] then
		coins *= 10 -- первая победа над хранителем
	end
	train(session, xp, coins, lines)
	if floor then
		lines[1] = `Башня: этаж {floor} пройден!`
		profile.tower = floor
		local gift = Tower.reward(floor)
		if gift then
			Pets.add(profile, gift) -- место проверено на входе
			table.insert(lines, `Подарок: {Data.species[gift.species].name}, ур. {gift.level}, редкость {Data.rarities[gift.rarity].name}`)
		end
		return lines
	end
	if spawn and spawn.guardian then
		local location, index = Data.location(spawn.location)
		local following = Data.locations[index + 1]
		lines[1] = `Хранитель повержен: {location.name}`
		if not profile.guardians[location.id] then
			profile.guardians[location.id] = true
			table.insert(
				lines,
				if following then `Открыт портал: {following.name}` else "Теперь испытайте себя в башне на площади"
			)
		end
		return lines
	end
	local name = Data.species[session.wild.species].name
	if session.wild.shiny then
		session.shone[session.wild.shiny] = true -- одно сияние: одно существо каждому игроку
		session.wild.shiny = true
		lines[1] = "Вы поймали сияющее существо!"
	end
	table.insert(lines, if Pets.add(profile, session.wild) then `{name} теперь ваш боец, редкость {Data.rarities[session.wild.rarity].name}` else "В коллекции нет места")
	if not spawn then
		profile.tutorial = true
		table.insert(lines, "Портал в Зелёные холмы открыт!")
	end
	return lines
end

local act

local function sendTurn(player, session, events, result: { string }?)
	session.turn += 1
	local traps = {}
	for index, trap in Data.traps do
		traps[index] = {
			count = session.profile.traps[trap.id] or 0,
			chance = Battle.trapChance(session.battle, index),
			works = Battle.trapWorks(session.battle, index),
		}
	end
	BattleEvent:FireClient(player, {
		turn = session.turn,
		seconds = TURN_SECONDS,
		traps = traps,
		tutorial = session.spawn == nil,
		floor = session.spawn and session.spawn.floor,
		guardian = session.spawn ~= nil and session.spawn.guardian == true,
		boss = session.spawn ~= nil and session.spawn.boss ~= nil,
		location = if session.spawn then session.spawn.location else "Square",
		events = events,
		sides = session.battle.sides,
		noTrap = session.battle.noTrap,
		trapChance = Battle.trapChance(session.battle),
		mustReplace = Battle.mustReplace(session.battle),
		result = result,
		won = session.battle.caught or Battle.winner(session.battle) == 1,
	})
	local showing = 0
	for _, event in events do
		showing += event.seconds
	end
	if result then
		session.battle = nil
		session.rest = os.clock() + showing + REST_SECONDS
		setFrozen(player, false)
		sendProfile(player, session)
		return
	end
	local turn = session.turn
	task.delay(TURN_SECONDS + showing + 2, function()
		if sessions[player] == session and session.battle and session.turn == turn then
			act(player, session, Battle.defaultAction(session.battle, 1))
		end
	end)
end

local boss = nil -- из Boss.new, пока он на площади
local lair -- его точка в мире

-- Босс повержен или ушёл. Награда всем, кто бил, даже если их бой уже кончился. killer: чей удар последний.
local function endBoss(killer: Player?, events)
	local ended, best = boss, nil
	boss = nil
	lair:Destroy()
	local id, most = Boss.best(ended)
	for player, session in table.clone(sessions) do
		best = if session.id == id then player.DisplayName else best
	end
	for player, session in table.clone(sessions) do
		local lines: { string }, xp, coins, gift = Boss.reward(ended, session.profile, session.id)
		if lines then
			if best then
				table.insert(lines, `Больше всех снял {best}: {math.round(most * 100)}%`)
			end
			earn(session.profile, xp, coins, lines)
		end
		if session.battle and not session.duel and session.spawn and session.spawn.boss == ended then
			Boss.sync(ended, session.battle)
			sendTurn(player, session, if player == killer then events else {}, lines or { "Босс ушёл за врата" })
		elseif lines then
			say(player, table.concat(lines, ". ", 1, 3)) -- в короткое сообщение влезает только главное
			if not session.battle then
				sendProfile(player, session)
			end
		end
		if gift then
			task.spawn(save, player, session)
		end
	end
end

function act(player, session, action)
	local battle, foe = session.battle, session.spawn and session.spawn.boss
	if foe then
		Boss.sync(foe, battle)
	end
	local events = Battle.resolve(battle, action)
	if foe then
		Boss.land(foe, battle, session.id)
		lair:SetAttribute("Left", foe.left)
		if foe.left <= 0 then
			endBoss(player, events)
			return
		end
	end
	local over = battle.caught or Battle.winner(battle) ~= nil
	sendTurn(player, session, events, if over then rewards(session, false) else nil)
end

local function teamOf(session)
	local team = {}
	for _, id in session.profile.team do
		table.insert(team, Pets.find(session.profile, id))
	end
	return team
end

local function freeSession(player)
	local session = sessions[player]
	return if session and not session.battle and not session.trade then session else nil
end

-- Дуэль: { battle, players, actions, turn }. Ход считается, когда решили оба или вышло время.

-- Каждый игрок видит себя стороной 1.
local function mirror(events)
	local result = {}
	for index, event in events do
		local show = table.clone(event.show)
		for _, key in { "actor", "on", "enters" } do
			show[key] = show[key] and 3 - show[key]
		end
		result[index] = {
			text = event.text,
			show = show,
			seconds = event.seconds,
			active = { event.active[2], event.active[1] },
			health = { event.health[2], event.health[1] },
		}
	end
	return result
end

local function sendDuel(duel, events, winner: number?, results: { { string } }?)
	local battle = duel.battle
	for side, player in duel.players do
		local session = sessions[player]
		session.turn += 1
		BattleEvent:FireClient(player, {
			turn = session.turn,
			seconds = TURN_SECONDS,
			duel = duel.players[3 - side].DisplayName,
			location = "Square",
			events = if side == 1 then events else mirror(events),
			sides = if side == 1 then battle.sides else { battle.sides[2], battle.sides[1] },
			noTrap = true,
			trapChance = 0,
			mustReplace = Battle.mustReplace(battle, side),
			wait = not Battle.expects(battle, side),
			result = results and results[side],
			won = winner == side,
		})
	end
end

local resolveDuel

local function nextTurn(duel, events)
	duel.actions = {}
	duel.turn += 1
	sendDuel(duel, events)
	local showing, turn = 0, duel.turn
	for _, event in events do
		showing += event.seconds
	end
	task.delay(TURN_SECONDS + showing + 2, function()
		if duel.over or duel.turn ~= turn then
			return
		end
		for side = 1, 2 do
			if Battle.expects(duel.battle, side) and not duel.actions[side] then
				duel.actions[side] = Battle.defaultAction(duel.battle, side)
			end
		end
		resolveDuel(duel)
	end)
end

function resolveDuel(duel)
	local events = Battle.resolve(duel.battle, duel.actions[1], duel.actions[2])
	local winner = Battle.winner(duel.battle)
	if winner then
		finishDuel(duel, winner, events)
	else
		nextTurn(duel, events)
	end
end

function finishDuel(duel, winner: number, events)
	duel.over = true
	local best, other = sessions[duel.players[winner]], sessions[duel.players[3 - winner]]
	local stake = Pets.ratingStake(best.profile.rating, other.profile.rating)
	best.profile.rating += stake
	other.profile.rating = math.max(0, other.profile.rating - stake)
	local results = {}
	results[winner] = { "Победа в дуэли!", `Рейтинг: {best.profile.rating} (+{stake})` }
	results[3 - winner] = { "Дуэль проиграна", `Рейтинг: {other.profile.rating} (-{stake})` }
	sendDuel(duel, events, winner, results)
	local rest = os.clock() + REST_SECONDS
	for _, event in events do
		rest += event.seconds
	end
	for _, player in duel.players do
		local session = sessions[player]
		session.battle, session.duel, session.side, session.rest = nil, nil, nil, rest
		setFrozen(player, false)
		sendProfile(player, session)
	end
end

local function startDuel(first, second)
	local players = { first, second }
	local battle = Battle.duel(teamOf(sessions[first]), teamOf(sessions[second]))
	local duel = { battle = battle, players = players, actions = {}, turn = 0, over = false }
	for side, player in players do
		local session = sessions[player]
		session.battle, session.duel, session.side, session.seek = battle, duel, side, nil
		player:SetAttribute("Seek", nil)
		battle.sides[side].aura = session.profile.aura
		setFrozen(player, true)
	end
	nextTurn(duel, {})
end

-- Поиск соперника по уровню. Пока он идёт, можно гулять, ловить и обмениваться.
-- shortcut: ищем только среди игроков этого сервера. Когда игроков станет много: общая очередь в MemoryStoreService
-- и перенос пары на отдельный сервер.
function seek(player, session, wanted: boolean)
	if wanted and not session.profile.tutorial then
		say(player, "Арена откроется после боя с наставником")
	elseif wanted and #session.profile.team < Data.teamSize then
		say(player, `Для арены нужен полный отряд: {Data.teamSize} существа`)
	else
		session.seek = if wanted then session.seek or os.clock() else nil
		player:SetAttribute("Seek", wanted or nil)
	end
end

task.spawn(function()
	while true do
		task.wait(SEEK_SECONDS)
		local now, waiting = os.clock(), {}
		for player, session in sessions do
			if session.seek and now > session.rest and freeSession(player) and #session.profile.team == Data.teamSize then
				table.insert(waiting, {
					player = player,
					level = Match.level(teamOf(session)),
					waited = now - session.seek,
					rating = session.profile.rating,
				})
			end
		end
		for _, pair in Match.pairs(waiting) do
			startDuel(pair[1].player, pair[2].player)
		end
	end
end)

local function duelAction(session, action)
	local duel, side = session.duel, session.side
	if not duel.actions[side] and Battle.expects(duel.battle, side) and Battle.isValid(duel.battle, side, action.kind, action.index) then
		duel.actions[side] = action
		for other = 1, 2 do
			if Battle.expects(duel.battle, other) and not duel.actions[other] then
				return
			end
		end
		resolveDuel(duel)
	end
end

-- Обмен: { deal, players, over, final }. Правила в Trade.

local function sendTrade(trade, count: number?)
	local deal = trade.deal
	local offered = {}
	for side = 1, 2 do
		offered[side] = {}
		for _, id in deal.offers[side] do
			table.insert(offered[side], Pets.find(deal.profiles[side], id))
		end
	end
	for side, player in trade.players do
		TradeEvent:FireClient(player, {
			partner = trade.players[3 - side].DisplayName,
			mine = offered[side],
			theirs = offered[3 - side],
			ready = { deal.ready[side], deal.ready[3 - side] },
			version = deal.version,
			count = count,
		})
	end
end

function endTrade(trade, words: string)
	trade.over = true
	for _, player in trade.players do
		local session = sessions[player]
		if session then
			session.trade = nil
			TradeEvent:FireClient(player, nil)
			sendProfile(player, session)
			say(player, words)
		end
	end
end

-- Согласились оба: отсчёт, проверка сохранений и сам обмен.
-- shortcut: две записи DataStore нельзя изменить разом. Если сервер упадёт в секунду между двумя сохранениями,
-- существо удвоится или пропадёт. Понадобится строже, если такое встретится: общая запись о каждой сделке.
local function settleTrade(trade)
	local deal, version = trade.deal, trade.deal.version
	sendTrade(trade, Trade.seconds)
	task.wait(Trade.seconds)
	if trade.over or deal.version ~= version then
		return
	end
	trade.final = true -- дальше не изменить и не отменить
	for _, player in trade.players do -- обе записи должны быть нашими, а Roblox должен сейчас сохранять
		local saved = save(player, sessions[player])
		if trade.over then
			return
		elseif not saved then
			endTrade(trade, "Roblox сейчас не сохраняет игру, обмен отменён")
			return
		end
	end
	local problem = Trade.problem(deal)
	if problem then
		endTrade(trade, `Обмен отменён: {problem}`)
		return
	end
	Trade.swap(deal)
	endTrade(trade, "Обмен состоялся!")
	for _, player in trade.players do
		task.spawn(save, player, sessions[player])
	end
end

TradeEvent.OnServerEvent:Connect(function(player, kind, value)
	local session = sessions[player]
	local trade = session and session.trade
	if not trade or trade.final then
		return
	end
	local deal, side = trade.deal, table.find(trade.players, player) :: number
	if kind == "cancel" then
		endTrade(trade, `{player.DisplayName} отменяет обмен`)
	elseif kind == "toggle" then
		local pet = Pets.find(session.profile, value)
		if Trade.toggle(deal, side, value) then
			sendTrade(trade)
		elseif pet and pet.paint and not deal.painted then
			say(player, "По правилам Roblox в этом обмене нельзя отдать перекрашенных. Верните существу родной цвет в магазине")
		else
			say(player, `Можно отдать до {Trade.most} существ, и хотя бы одно должно остаться у вас`)
		end
	elseif kind == "agree" and Trade.agree(deal, side, value) then
		if deal.ready[1] and deal.ready[2] then
			task.spawn(settleTrade, trade)
		else
			sendTrade(trade)
		end
	end
end)

local function challenge(player, target, kind: string)
	local mine, theirs = freeSession(player), freeSession(target)
	local ask = asks[player]
	if player == target or not mine then
		return
	elseif not mine.profile.tutorial then
		say(player, "Дуэли и обмен откроются после боя с наставником")
	elseif not theirs or not theirs.profile.tutorial then
		say(player, `{target.DisplayName} сейчас не может ответить`)
	elseif ask and ask.from == target and ask.kind == kind and os.clock() - ask.at < ASK_SECONDS then
		answer(player, true) -- встречный вызов и есть согласие
	elseif asks[target] and os.clock() - asks[target].at < ASK_SECONDS then
		say(player, `{target.DisplayName} уже думает над другим предложением`)
	else
		asks[target] = { from = player, at = os.clock(), kind = kind }
		say(player, `Предложение отправлено: {target.DisplayName}`)
		ProfileEvent:FireClient(target, nil, nil, nil, { kind = kind, name = player.DisplayName, rating = mine.profile.rating, seconds = ASK_SECONDS })
	end
end

function answer(player, agreed: boolean)
	local ask = asks[player]
	asks[player] = nil
	if not ask or os.clock() - ask.at > ASK_SECONDS + 2 then
		return
	end
	local mine, theirs = freeSession(player), freeSession(ask.from)
	if not agreed then
		if theirs then
			say(ask.from, `{player.DisplayName} отказывается`)
		end
	elseif not mine or not theirs then
		say(player, "Другой игрок уже занят")
	elseif ask.kind == "Trade" then
		local trade = { deal = Trade.new(theirs.profile, mine.profile, theirs.paidTrade and mine.paidTrade), players = { ask.from, player }, over = false, final = false }
		theirs.trade, mine.trade = trade, trade
		sendTrade(trade)
	else
		startDuel(ask.from, player)
	end
end

BattleEvent.OnServerEvent:Connect(function(player, turn, kind, index)
	local session = sessions[player]
	if not session or not session.battle or session.turn ~= turn then
		return
	end
	if session.duel then
		if kind == "flee" then
			finishDuel(session.duel, 3 - session.side, {})
		else
			duelAction(session, { kind = kind, index = index })
		end
	elseif kind == "flee" then
		sendTurn(player, session, {}, rewards(session, true))
	elseif Battle.isValid(session.battle, 1, kind, index) then
		if kind == "trap" and index then
			local traps, id = session.profile.traps, Data.traps[index].id
			if (traps[id] or 0) < 1 then
				return
			end
			traps[id] -= 1
		end
		act(player, session, { kind = kind, index = index })
	end
end)

local function startBattle(player, session, wild, spawn, options)
	session.wild, session.spawn = wild, spawn
	session.battle = Battle.new(teamOf(session), wild, nil, options)
	session.battle.sides[1].aura = session.profile.aura
	setFrozen(player, true)
	sendTurn(player, session, {})
end

local function fightBoss(player)
	local session = freeSession(player)
	if not session or not boss then
		return
	elseif not session.profile.tutorial then
		say(player, "Сначала поговорите с наставником у фонтана")
		return
	end
	local foe, options = Boss.foe(boss, teamOf(session))
	startBattle(player, session, foe, { location = "Square", boss = boss }, options)
end

local function tell(text: string)
	for player in sessions do
		say(player, text)
	end
end

task.spawn(function()
	local turn = math.random(#Data.boss.species) -- чтобы на разных серверах боссы были разные
	while true do
		task.wait(Data.boss.every - Data.boss.lasts - 60)
		tell("Чёрные врата на площади дрожат: через минуту выйдет босс. Собирайтесь вместе!")
		task.wait(60)
		local players = 0
		for _, session in sessions do
			players += if session.profile.tutorial then 1 else 0
		end
		turn += 1
		local came, since = Boss.new(turn, players), os.clock()
		lair = World.boss(came.species, Workspace:GetServerTimeNow() + Data.boss.lasts, fightBoss)
		boss = came
		tell(`Босс на площади: {Data.species[came.species].name}! Здоровье у него одно на всех, бейте вместе`)
		while boss == came and os.clock() - since < Data.boss.lasts do
			task.wait(1)
		end
		if boss == came then
			endBoss(nil, {})
		end
	end
end)

-- Доска лучших призывателей: клиент рисует её по строке из атрибута Workspace.

local names = {} -- [игрок] = имя, Roblox спрашиваем один раз

local function nameOf(id: number): string
	if not names[id] then
		local success, name = pcall(function()
			return Players:GetNameFromUserIdAsync(id)
		end)
		names[id] = if success then name else nil
	end
	return names[id] or "Призыватель"
end

task.spawn(function()
	local tops = { rating = {}, tower = {} }
	while true do
		for kind in tops do
			local rows = Store.top(kind, TOP_PLACES)
			if rows then
				tops[kind] = {}
				for place, row in rows do
					tops[kind][place] = { nameOf(row.id), row.value }
				end
			end
		end
		Workspace:SetAttribute("Top", HttpService:JSONEncode(tops))
		task.wait(TOP_SECONDS)
	end
end)

task.spawn(World.build, {
	fight = function(player, spawn, shine: number?)
		local session = freeSession(player)
		if not session or not Pets.unlocked(session.profile, spawn.location) then
			return
		end
		local rarity = if spawn.guardian then 2 else Pets.rollRarity(math.random)
		local wild = Pets.new(spawn.species, rarity, spawn.level)
		wild.shiny = if shine and not session.shone[shine] then shine else nil
		if wild.shiny and #session.profile.pets > Pets.limit(session.profile) - 3 then -- ещё место нужно под возможные подарки
			say(player, "Это сияющее существо! Сначала освободите в коллекции хотя бы три места")
			return
		end
		local options = nil
		if spawn.guardian then
			local guardian = Data.location(spawn.location).guardian
			wild.abilities = table.clone(guardian.abilities)
			options = { health = guardian.health, noTrap = true }
		end
		startBattle(player, session, wild, spawn, options)
	end,

	mentor = function(player)
		local session = freeSession(player)
		if not session then
			return
		elseif #session.profile.pets == 0 then
			say(player, "Наставник: «Сначала выберите первого бойца у одного из четырёх алтарей»")
		elseif not session.profile.tutorial then
			local lesson = Data.tutorial
			local wild = Pets.new(lesson.species, 1, lesson.level)
			startBattle(player, session, wild, nil, { health = lesson.health, sureTrap = true })
		else
			for index, location in Data.locations do
				if not session.profile.guardians[location.id] then
					local guardian = Data.species[location.guardian.species].name
					local reward = if Data.locations[index + 1] then ", и откроется следующий портал" else ""
					say(player, `Наставник: «{location.name}, хранитель {guardian}. Победите его{reward}»`)
					return
				end
			end
			say(player, "Наставник: «Все хранители повержены. Башня испытаний ждёт, вершины у неё нет»")
		end
	end,

	tower = function(player)
		local session = freeSession(player)
		if not session then
			return
		elseif not session.profile.tutorial then
			say(player, "Башня закрыта. Сначала поговорите с наставником у фонтана")
			return
		end
		local floor = session.profile.tower + 1
		if Tower.reward(floor) and #session.profile.pets >= Pets.limit(session.profile) then
			say(player, "За этот этаж дарят существо, а в коллекции нет места. Отпустите кого-нибудь")
			return
		end
		local foe, options = Tower.foe(floor)
		startBattle(player, session, foe, { location = "Tower", floor = floor }, options)
	end,

	portal = function(player, portal)
		local session = freeSession(player)
		if not session then
			return
		elseif portal.to == "Square" or (portal.to and Pets.unlocked(session.profile, portal.to)) then
			World.teleport(player, portal.to)
		elseif not portal.to then
			say(player, "Этот портал ещё спит")
		elseif not session.profile.tutorial then
			say(player, "Портал закрыт. Сначала поговорите с наставником у фонтана")
		else
			local _, index = Data.location(portal.to)
			say(player, `Портал закрыт. Победите хранителя: {Data.locations[index - 1].name}`)
		end
	end,
})

-- Игроки

local function welcome(player)
	task.spawn(World.challenge, player, function(from, kind)
		challenge(from, player, kind)
	end)
	join(player)
end

-- Сетки и текстуры существ весят больше всей остальной игры, поэтому игрок получает их по одной, когда существо понадобилось.
local skins, served = {}, {}
ReplicatedStorage.SkinFunction.OnServerInvoke = function(player, name)
	local folder = if type(name) == "string" then ServerStorage.Skins:FindFirstChild(name) else nil
	served[player] = (served[player] or 0) + 1
	if not folder or served[player] > SKIN_LIMIT then
		return nil
	end
	if not skins[name] then
		local text = {}
		for index = 1, #folder:GetChildren() do
			text[index] = require(folder:FindFirstChild(tostring(index))) :: any
		end
		skins[name] = table.concat(text)
	end
	return skins[name]
end

Players.PlayerAdded:Connect(welcome)
Players.PlayerRemoving:Connect(leave)
Players.PlayerRemoving:Connect(function(player)
	served[player] = nil
end)
for _, player in Players:GetPlayers() do
	task.spawn(welcome, player)
end

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_SECONDS)
		for player, session in table.clone(sessions) do
			-- пока сохраняли остальных, игрок мог выйти: старая запись затёрла бы новую
			if sessions[player] == session then
				save(player, session)
			end
		end
	end
end)

game:BindToClose(function()
	for player, session in table.clone(sessions) do
		session.duel = nil -- сервер закрывается: дуэль без победителя
		task.spawn(leave, player)
	end
	while pendingSaves > 0 do
		task.wait()
	end
end)
