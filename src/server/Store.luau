-- Сохранение коллекции в DataStore.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Pets = require(game:GetService("ReplicatedStorage").Shared.Pets)
local Lock = require(script.Parent.Lock)

local Store = {}

local WAIT_SECONDS, WAIT_TIMES = 5, 12 -- сколько ждём, пока прошлый сервер сохранит игрока

-- В неопубликованном плейсе GetDataStore бросает ошибку.
local ok, store = pcall(function()
	return DataStoreService:GetDataStore("Profiles_v2")
end)

local releasing = {} -- [userId] = true: этот же сервер ещё сохраняет ушедшего игрока

local function retry(call)
	local success, result
	for attempt = 1, 3 do
		success, result = pcall(call)
		if success then
			return true, result
		end
		task.wait(attempt)
	end
	return false, result
end

-- Записи, сделанные до появления книги, башни, рейтинга и монет.
local function upgrade(profile)
	if not profile.known then
		profile.known = {}
		for _, pet in profile.pets do
			profile.known[pet.species] = true
		end
	end
	for key, value in Pets.newProfile() do
		if profile[key] == nil then
			profile[key] = value
		end
	end
	return profile
end

-- profile, saves. profile == nil: загрузить не удалось, пускать игрока нельзя, иначе затрём его данные.
function Store.load(userId: number)
	while releasing[userId] do
		task.wait()
	end
	local success, result = false, store
	for _ = 1, if ok then WAIT_TIMES else 0 do
		local taken = false
		success, result = retry(function()
			return store:UpdateAsync(`player_{userId}`, function(stored)
				local record = Lock.claim(stored or Pets.newProfile(), game.JobId, os.time())
				taken = record == nil
				return record, { userId }
			end)
		end)
		if not success then
			break
		elseif not taken then
			result.lock = nil
			return upgrade(result), true
		end
		success, result = false, "запись держит другой сервер"
		task.wait(WAIT_SECONDS)
	end
	warn("Коллекция не загрузилась:", result)
	if RunService:IsStudio() then
		return Pets.newProfile(), false
	end
	return nil, false
end

-- Таблицы лучших всей игры: рейтинг дуэлей и этажи башни. Пишем, только когда число изменилось.
local TOPS = { rating = "TopRating_v1", tower = "TopTower_v1" }
local written = {} -- [таблица .. игрок] = что записано с этого сервера

local function rank(userId: number, profile)
	for kind, name in TOPS do
		local key = kind .. userId
		if profile[kind] ~= (written[key] or Pets.newProfile()[kind]) then
			local success = pcall(function()
				DataStoreService:GetOrderedDataStore(name):SetAsync(tostring(userId), profile[kind])
			end)
			written[key] = if success then profile[kind] else written[key]
		end
	end
end

-- Первые count мест: { id, value }. nil: Roblox не ответил.
function Store.top(kind: string, count: number)
	local success, page = pcall(function()
		return DataStoreService:GetOrderedDataStore(TOPS[kind]):GetSortedAsync(false, count):GetCurrentPage()
	end)
	if not success then
		return nil
	end
	local rows = {}
	for place, entry in page do
		rows[place] = { id = tonumber(entry.key) :: number, value = entry.value }
	end
	return rows
end

-- saved, lost. lost: запись забрал другой сервер, играть здесь дальше нельзя.
function Store.save(userId: number, profile, release: boolean?): (boolean, boolean)
	releasing[userId] = release or releasing[userId]
	local lost = false
	local success, result = retry(function()
		return store:UpdateAsync(`player_{userId}`, function(stored)
			local record = Lock.write(stored, profile, game.JobId, os.time(), release)
			lost = record == nil
			return record, { userId }
		end)
	end)
	if release then
		releasing[userId] = nil
	end
	if not success then
		warn(`Коллекция игрока {userId} не сохранилась:`, result)
	end
	if success and not lost then
		rank(userId, profile)
	end
	return success and not lost, lost
end

return Store
