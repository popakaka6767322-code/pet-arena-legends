-- Бои питомцев на сервере: кто ждёт соперника, кто с кем бьётся. Сам бой считает Bout.luau, здесь только люди и письма.
-- Игрок шлёт в Duel: find ищу соперника, cancel передумал, bot бой с компьютером (номер сложности), ready я на арене, keys что нажато, quit сдаюсь.
-- Сервер шлёт в Duel: open бой найден, news что случилось, а в DuelSnap: где бойцы (такое письмо может потеряться).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Hunt = require(script.Parent.Hunt) :: any
local Bout = (require(script.Parent.Bout) :: any)(Hunt)
local place = (require(ReplicatedStorage.Ring) :: any).place()

local remote, snaps = ReplicatedStorage.Duel, ReplicatedStorage.DuelSnap
local SLOW = 20 -- столько секунд один игрок ждёт другого, у которого арена ещё не готова
local RATE = 1 / 30 -- так часто рассказываем, где бойцы

local Duels = {}
local waiting = nil :: Player?
local matches = {} :: { [Player]: any }
local all, numbers = {} :: { any }, 0

local function wait(player: Player?)
	waiting = player
	remote:SetAttribute("Waits", player and player.DisplayName) -- эту строку все видят над порталом
	remote:SetAttribute("WaitsId", player and player.UserId)
end

-- Игрок ушёл на охоту или передумал.
function Duels.cancel(player: Player)
	if waiting == player then
		wait(nil)
	end
end

local function sideOf(player: Player): any
	local species = player:GetAttribute("Pal") :: any
	if not Hunt.heroes[species] then
		return nil
	end
	return {
		species = species,
		level = math.min(player:GetAttribute("PalLevel") :: number, Hunt.LAST),
		rank = math.min(player:GetAttribute("PalRank") :: number, #Hunt.RARITY),
		name = Hunt.heroes[species].name,
		owner = player.DisplayName,
	}
end

-- Компьютер выходит с другим видом, такого же уровня и редкости. how: строка из Bout.BOTS, насколько хорошо он играет.
local function robot(own, how): any
	local kinds = {}
	for species in Hunt.heroes do
		if species ~= own.species then
			table.insert(kinds, species)
		end
	end
	local species = kinds[math.random(#kinds)]
	return { species = species, level = own.level, rank = own.rank, name = Hunt.heroes[species].name, owner = `Компьютер: {how.short}`, bot = how }
end

local function open(players: { Player }, sides: { any })
	numbers += 1
	local match = { id = numbers, bout = Bout.new(place, sides), players = players, ready = {}, age = 0, told = 0 }
	table.insert(all, match)
	for index, player in players do
		Duels.cancel(player)
		matches[player] = match
		remote:FireClient(player, "open", match.id, sides, index)
	end
end

local function close(match)
	table.remove(all, table.find(all, match))
	for index, player in match.players do
		if matches[player] == match then
			matches[player] = nil
		end
		if #match.players == 2 and match.bout.champion == index and player.Parent then
			player:SetAttribute("Wins", (player:GetAttribute("Wins") or 0) + 1)
		end
	end
end

local function step(match, dt: number)
	local bout = match.bout
	if bout.phase == "wait" then
		match.age += dt
		local ready = match.age > SLOW and #match.players > 1 -- компьютер подождёт сколько нужно
		if not ready then
			ready = true
			for _, player in match.players do
				ready = ready and match.ready[player] == true
			end
		end
		if ready then
			Bout.begin(bout)
		end
	end
	local events = Bout.tick(bout, math.min(dt, 0.1))
	match.told += dt
	local now = match.told >= RATE
	if now then
		match.told = math.min(match.told - RATE, RATE)
	end
	for index, player in match.players do
		if not player.Parent then
			continue
		end
		local news = Bout.news(bout, events, index)
		if #news > 0 then
			remote:FireClient(player, "news", match.id, news)
		end
		if now and bout.phase ~= "wait" then
			snaps:FireClient(player, match.id, Bout.wrap(Bout.snap(bout, index)))
		end
	end
	if bout.phase == "end" then
		close(match)
	end
end

local asks = {} :: { [string]: (Player, any) -> () }
function asks.find(player)
	local own = sideOf(player)
	local character = player.Character
	if not own or matches[player] or (character and character:GetAttribute("Beast")) then
		return
	end
	local other = waiting
	if other and other ~= player and other.Parent and sideOf(other) then
		open({ other, player }, { sideOf(other), own })
	else
		wait(player)
	end
end
function asks.cancel(player)
	Duels.cancel(player)
end
function asks.bot(player, level)
	local own = sideOf(player)
	local how = Bout.BOTS[level]
	if own and how and not matches[player] then
		open({ player }, { own, robot(own, how) })
	end
end
function asks.ready(player)
	local match = matches[player]
	if match then
		match.ready[player] = true
	end
end
function asks.keys(player, letter)
	local match = matches[player]
	if match then
		Bout.receive(match.bout, table.find(match.players, player), Bout.unpack(Bout.unwrap(letter)))
	end
end
function asks.quit(player)
	local match = matches[player]
	if match then
		Bout.quit(match.bout, table.find(match.players, player))
	end
end

function Duels.start()
	remote.OnServerEvent:Connect(function(player, what, more)
		local act = type(what) == "string" and asks[what]
		if act then
			act(player, more)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		Duels.cancel(player)
		asks.quit(player)
	end)
	RunService.Heartbeat:Connect(function(dt)
		for index = #all, 1, -1 do
			step(all[index], dt)
		end
	end)
end

return Duels
