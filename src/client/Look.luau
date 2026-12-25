-- Рисованные рамки и значки интерфейса. Картинки лежат сжатыми в Art.luau, здесь их собираем один раз при входе в игру.
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(script.Parent.Art)
local Creature = require(script.Parent.Creature)
local Skin = require(script.Parent.Skin)
local Picture = require(ReplicatedStorage.Shared.Picture)

local function open(info): Content
	local data = EncodingService:DecompressBuffer(Creature.decode(info.data), Enum.CompressionAlgorithm.Zstd)
	local count = info.side * info.side
	local pixels = Picture.decode(data, count, info.side, 8, Skin.COLOR, Skin.rest)
	for index = 0, count - 1 do -- сначала записана прозрачность всех точек, за ней цвет
		buffer.writeu8(pixels, index * 4 + 3, buffer.readu8(data, index))
	end
	return Skin.image(pixels, info.side)
end

-- [имя] = картинка. Если Roblox не дал их собрать, таблица пустая и Ui рисует простые рамки.
local Look: { [string]: Content } = {}
local ok, problem = pcall(function()
	local ready = {}
	for name, info in Art do
		if type(info) == "table" and info.data then
			ready[name] = open(info)
		end
	end
	Look = ready
end)
if not ok then
	warn("Рамки интерфейса не собрались, рисую простые.", problem)
end

return Look
