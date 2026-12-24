-- Кто сейчас держит запись игрока. Без замка игрок, зашедший на другой сервер раньше, чем сохранился прошлый,
-- мог бы отдать существо и получить его обратно из старой записи. Без Roblox API.
local Lock = {}

Lock.seconds = 300 -- замок упавшего сервера перестаёт действовать; живой сервер обновляет его при автосохранении

-- Запись с нашим замком или nil, если её держит другой живой сервер.
function Lock.claim(record, server: string, now: number)
	local lock = record.lock
	if lock and lock.server ~= server and now - lock.at < Lock.seconds then
		return nil
	end
	record.lock = { server = server, at = now }
	return record
end

-- Что записать вместо stored или nil, если запись уже не наша. release: игрок ушёл, замок снимаем.
function Lock.write(stored, profile, server: string, now: number, release: boolean?)
	if stored and not (stored.lock and stored.lock.server == server) then
		return nil
	end
	local record = table.clone(profile)
	record.lock = if release then nil else { server = server, at = now }
	return record
end

return Lock
