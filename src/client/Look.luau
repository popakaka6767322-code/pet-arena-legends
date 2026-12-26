-- Рисованные рамки и значки интерфейса. Картинки лежат сжатыми в Art.luau, здесь их собираем один раз при входе в игру.
local Art = require(script.Parent.Art)
local Creature = require(script.Parent.Creature)
local Skin = require(script.Parent.Skin)

-- [имя] = картинка. Если Roblox не дал их собрать, таблица пустая и Ui рисует простые рамки.
local Look: { [string]: Content } = {}
local ok, problem = pcall(function()
	local ready = {}
	for name, info in Art do
		if type(info) == "table" and info.data then
			ready[name] = Skin.art(Creature.decode(info.data), info.side)
		end
	end
	Look = ready
end)
if not ok then
	warn("Рамки интерфейса не собрались, рисую простые.", problem)
end

return Look
