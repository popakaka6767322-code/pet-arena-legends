-- Арена боёв питомцев на экране: пол, бортик, чаши с огнём и искры. Форма земли и что где стоит в trials/common/Ring.luau.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Glow = require(script.Parent.Glow)
local Paving = require(script.Parent.Paving)
local Stage = require(script.Parent.Stage)
local Ui = require(script.Parent.Ui)
local Ring = require(ReplicatedStorage.Ring)

local Arena = {}

local FLOOR, FOREVER = Ring.FLOOR, 1e7
local middle = CFrame.new(Ring.X, 0, Ring.Z)
local folder = Ui.make("Folder", { Name = "Arena" }, Workspace)
local paving = Paving(folder)
local stone, disk, walk = paving.stone, paving.disk, paving.walk

local PALE, DARK, WARM = Color3.fromRGB(150, 138, 132), Color3.fromRGB(70, 64, 76), Color3.fromRGB(128, 108, 98)
local RINGS = {
	{ 12.6, 18, 20, PALE, Enum.Material.Limestone },
	{ 18, 20, 32, DARK, Enum.Material.Slate },
	{ 20, 27, 26, WARM, Enum.Material.Limestone },
	{ 27, 34, 32, PALE, Enum.Material.Limestone },
	{ 35.2, 42, 38, WARM, Enum.Material.Limestone },
	{ 42, 49, 44, DARK, Enum.Material.Slate },
}
local HEAT = Color3.fromRGB(255, 104, 30)
local COLD = Color3.fromRGB(120, 62, 30)
local seams = {} -- щели между камнями, которые тлеют

local function pave()
	disk(middle, FLOOR + 0.1, Ring.PAVED - 0.5, Enum.Material.Basalt, Color3.fromRGB(40, 34, 42))
	paving.rings(middle, FLOOR, RINGS)
	for _, ring in { { 35.1, 34.1 }, { 12.5, 11.7 } } do -- тлеющее кольцо: яркий круг, а на нём тёмный чуть меньше
		table.insert(seams, disk(middle, FLOOR + 0.2, ring[1], Enum.Material.Neon, HEAT))
	end
	-- внутри первого кольца снова камни, иначе яркий круг был бы виден весь
	disk(middle, FLOOR + 0.24, 34.1, Enum.Material.Slate, Color3.fromRGB(52, 46, 56))
	paving.rings(middle, FLOOR + 0.16, { RINGS[1], RINGS[2], RINGS[3], RINGS[4] })
	table.insert(seams, disk(middle, FLOOR + 0.5, 12.4, Enum.Material.Neon, HEAT))
	disk(middle, FLOOR + 0.54, 11.8, Enum.Material.Slate, Color3.fromRGB(58, 52, 64))
	disk(middle, FLOOR + 0.56, 9.6, Enum.Material.Metal, Color3.fromRGB(196, 146, 70))
	disk(middle, FLOOR + 0.58, 9, Enum.Material.Limestone, Color3.fromRGB(122, 112, 112))
	walk(middle, FLOOR + 0.55, Ring.PAVED - 0.4)
	for index = 1, 60 do -- бортик, против арок разорван
		local angle = index * 2 * math.pi / 60
		if math.abs(math.sin(angle)) > 0.16 then
			stone(Vector3.new(5.5, 2.6, 2.4), middle * CFrame.Angles(0, angle, 0) * CFrame.new(0, FLOOR + 0.5 + 0.1 * math.sin(index * 5), Ring.PAVED + 0.6), Enum.Material.Slate, paving.shade(Color3.fromRGB(104, 94, 104)))
		end
	end
end

-- Огонь в чаше: язык пламени, угли вверх и свет.
local function burn(x: number, z: number)
	local at = CFrame.new(x, Stage.ground(x, z).Y + 6.4, z)
	Glow.spray("smoke", at, { rate = 13, seconds = FOREVER, life = { 0.45, 0.85 }, speed = { 5, 9 }, size = { 2.6, 2.2, 0.3 }, seen = { 0.1, 0.9, 0 }, color = { Color3.fromRGB(255, 226, 130), Color3.fromRGB(255, 140, 40), Color3.fromRGB(190, 40, 20) }, bright = 1.5, spread = 9, area = Vector3.new(2, 0.2, 2), spin = 60 })
	Glow.spray("ember", at * CFrame.new(0, 1, 0), { rate = 5, seconds = FOREVER, life = { 1.2, 2.4 }, speed = { 4, 10 }, size = { 0.5, 0.35, 0 }, color = Color3.fromRGB(255, 170, 70), bright = 1.6, spread = 22, pull = Vector3.new(1.5, 2, 0.5), drag = 0.6 })
	Glow.quad("dot", Color3.fromRGB(255, 130, 50), FOREVER, function(t)
		local flicker = 1 + 0.08 * math.sin(t * FOREVER * 9 + x) + 0.06 * math.sin(t * FOREVER * 23 + z)
		return Glow.facing(at.Position + Vector3.yAxis * 1.2), 11 * flicker, 11 * flicker, 0.5
	end)
end

-- Позвать один раз. Огни ждут, пока их картинки нарисуются.
function Arena.start()
	pave()
	task.spawn(function()
		local began = os.clock()
		while not Glow.ready() and os.clock() - began < 90 do
			task.wait(0.3)
		end
		for _, fire in Ring.FIRES do
			burn(fire[1], fire[2])
		end
	end)
end

-- Каждый кадр, пока игрок на арене. heat: насколько жарок бой, от 0 до 1.
local lit, sparks = 0, 0
function Arena.step(dt: number, heat: number)
	lit += (heat - lit) * math.min(1, dt * 1.5)
	local pulse = 0.35 + 0.65 * lit + 0.1 * math.sin(os.clock() * (1.5 + 3 * lit))
	for _, seam in seams do
		seam.Color = COLD:Lerp(HEAT, math.clamp(pulse, 0, 1))
	end
	sparks += dt * (4 + 14 * lit)
	if sparks > 2 and Glow.ready() then
		sparks = 0
		local angle = math.random() * 2 * math.pi
		Glow.spray("ember", middle * CFrame.Angles(0, angle, 0) * CFrame.new(0, FLOOR + 1, 34.6), { count = 3, life = { 1.4, 2.8 }, speed = { 3, 8 }, size = { 0.55, 0.4, 0 }, color = Color3.fromRGB(255, 150, 60), bright = 1.5, spread = 16, area = Vector3.new(12, 0.2, 1), pull = Vector3.yAxis * 1.5 })
	end
end

return Arena
