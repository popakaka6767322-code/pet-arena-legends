-- Проба «Живой бой»: сервер ждёт не ход, а итог боя, который игрок провёл в реальном времени.
-- shortcut: итогу верим на слово. Для настоящей игры правила из Duel.luau надо считать на сервере.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Battle = require(ReplicatedStorage.Shared.Battle)

function Battle.isValid(_battle, _side: number, kind, index): boolean
	return kind == "live" and type(index) == "table" and type(index.mine) == "table"
end

function Battle.resolve(battle, action, _second)
	local result, own, foe = action.index, battle.sides[1], battle.sides[2].pets[1]
	battle.caught = result.caught == true
	foe.health = math.clamp(math.floor(tonumber(result.foe) or foe.health), 0, foe.health)
	for index, pet in own.pets do
		pet.health = math.clamp(math.floor(tonumber(result.mine[index]) or pet.health), 0, pet.maxHealth)
	end
	if own.pets[result.active] then
		own.active = result.active
	end
	return {}
end

-- Время на ход здесь не кончается: тот, кто хотел сходить за игрока, больше не проснётся.
function Battle.defaultAction(_battle, _side: number): any
	return coroutine.yield()
end
