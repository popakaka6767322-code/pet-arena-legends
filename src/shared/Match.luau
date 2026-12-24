-- Подбор соперников для дуэли по уровню отряда. Без Roblox API.
local Match = {}

Match.widen = 30 -- через столько секунд ожидания диапазон становится вдвое шире

-- Уровень отряда: самый сильный боец. Среднее можно занизить, взяв к нему двух слабых.
function Match.level(team): number
	local level = 0
	for _, pet in team do
		level = math.max(level, pet.level)
	end
	return level
end

-- На сколько уровней может отличаться соперник. На 5 уровне один лишний уровень решает столько же, сколько пять на 90:
-- в начале поиска слабый побеждает примерно в трети дуэлей, после расширения в одной из шести.
function Match.range(level: number, waited: number): number
	return (1 + level // 20) * (if waited >= Match.widen then 2 else 1)
end

-- waiting: { level, waited, rating } и что угодно ещё. Возвращает пары. Кто ждёт дольше, выбирает первым:
-- ближайшего по уровню, а среди равных ближайшего по рейтингу. Разница должна устроить обоих.
function Match.pairs(waiting)
	waiting = table.clone(waiting)
	table.sort(waiting, function(a, b)
		return a.waited > b.waited
	end)
	local result, taken = {}, {}
	for index, one in waiting do
		local best, distance = nil, math.huge
		for other = index + 1, if taken[one] then 0 else #waiting do
			local two = waiting[other]
			local gap = math.abs(one.level - two.level)
			local far = gap * 10000 + math.abs(one.rating - two.rating)
			if
				not taken[two]
				and gap <= math.min(Match.range(one.level, one.waited), Match.range(two.level, two.waited))
				and far < distance
			then
				best, distance = two, far
			end
		end
		if best then
			taken[best] = true
			table.insert(result, { one, best })
		end
	end
	return result
end

return Match
