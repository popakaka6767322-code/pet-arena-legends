-- Сохранение коллекции в DataStore.
-- shortcut: сессия не блокируется, при быстром перезаходе на другой сервер можно потерять
-- последние минуты. До обмена питомцами нужна блокировка, иначе питомцев можно будет копировать.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Pets = require(game:GetService("ReplicatedStorage").Shared.Pets)

local Store = {}

-- В неопубликованном плейсе GetDataStore бросает ошибку.
local ok, store = pcall(function()
	return DataStoreService:GetDataStore("Profiles_v2")
end)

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

-- profile, saves. profile == nil: загрузить не удалось, пускать игрока нельзя, иначе затрём его данные.
function Store.load(userId: number)
	local success, result = false, store
	if ok then
		success, result = retry(function()
			return store:GetAsync(`player_{userId}`)
		end)
	end
	if success then
		local profile = result or Pets.newProfile()
		if not profile.known then -- запись сделана до появления книги существ
			profile.known = {}
			for _, pet in profile.pets do
				profile.known[pet.species] = true
			end
		end
		profile.tower = profile.tower or 0 -- так же и с башней, и с рейтингом
		profile.rating = profile.rating or 1000
		return profile, true
	end
	warn("Коллекция не загрузилась:", result)
	if RunService:IsStudio() then
		return Pets.newProfile(), false
	end
	return nil, false
end

function Store.save(userId: number, profile)
	local success, result = retry(function()
		store:SetAsync(`player_{userId}`, profile, { userId })
	end)
	if not success then
		warn(`Коллекция игрока {userId} не сохранилась:`, result)
	end
end

return Store
