-- Существа и предметы на экране: сетка с костями, собранная из данных модуля, и движения.
-- Если Roblox не разрешил собрать сетку, вместо неё фигура из шаров и блоков с теми же движениями.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Creature = {}
Creature.__index = Creature

local LOOPS = { Idle = true, Walk = true, Run = true }
local FADE = 0.18
local FAR = 220 -- дальше этого не двигаем: всё равно не видно

local BASE64 = buffer.create(256)
for index = 1, 64 do
	buffer.writeu8(BASE64, string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", index), index - 1)
end

local function decode(text: string): buffer
	local source = buffer.fromstring(text)
	local size = #text // 4 * 3
	local result = buffer.create(size)
	for index = 0, #text // 4 - 1 do
		local a, b = buffer.readu8(source, index * 4), buffer.readu8(source, index * 4 + 1)
		local c, d = buffer.readu8(source, index * 4 + 2), buffer.readu8(source, index * 4 + 3)
		local bits = bit32.bor(
			bit32.lshift(buffer.readu8(BASE64, a), 18),
			bit32.lshift(buffer.readu8(BASE64, b), 12),
			bit32.lshift(buffer.readu8(BASE64, c), 6),
			buffer.readu8(BASE64, d)
		)
		buffer.writeu8(result, index * 3, bit32.rshift(bits, 16))
		buffer.writeu8(result, index * 3 + 1, bit32.band(bit32.rshift(bits, 8), 255))
		buffer.writeu8(result, index * 3 + 2, bit32.band(bits, 255))
	end
	return result
end
Creature.decode = decode

-- Кадры движения: у каждой кости поворот, у корня и подвижных костей ещё и сдвиг.
local function readClip(clip, bones: number, moving: { number })
	local data = decode(clip.data)
	local frames, at = {}, 0
	for frame = 1, clip.frames do
		local pose = table.create(bones)
		for bone = 1, bones do
			local x, y = buffer.readi16(data, at) / 32767, buffer.readi16(data, at + 2) / 32767
			local z, w = buffer.readi16(data, at + 4) / 32767, buffer.readi16(data, at + 6) / 32767
			pose[bone] = CFrame.new(0, 0, 0, x, y, z, w)
			at += 8
		end
		frames[frame] = pose
	end
	local shifted = { 1 }
	for _, bone in moving do
		table.insert(shifted, bone)
	end
	for frame = 1, clip.frames do
		for _, bone in shifted do
			local x, y = buffer.readi16(data, at) / 2000, buffer.readi16(data, at + 2) / 2000
			frames[frame][bone] = CFrame.new(x, y, buffer.readi16(data, at + 4) / 2000) * frames[frame][bone]
			at += 6
		end
	end
	return { frames = frames, seconds = clip.seconds }
end

local function look(part: BasePart, color: string, glow: boolean)
	part.Color = Color3.fromHex(color)
	part.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
end

-- Память под изменяемые сетки на телефоне очень мала, поэтому готовую сетку «запекаем», а рабочую копию удаляем.
-- Если запечь не вышло, часть показывает саму рабочую копию.
local function bake(mesh: EditableMesh): Content?
	local ok, baked = pcall(function(): Content?
		local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
		return if result == (Enum :: any).CreateContentResult.Success then content else nil
	end)
	return if ok then baked else nil
end

local function buildMesh(data, info): MeshPart
	local source = decode(info.data)
	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "кончилась память под сетки")
	local center = Vector3.new(table.unpack(info.center))
	local offsets, boneIds = {}, {}
	local skinned = #data.bones > 1 -- у построек костей нет
	for index, bone in if skinned then data.bones else {} do
		local offset = Vector3.new(bone[3], bone[4], bone[5])
		offsets[index] = if bone[2] == 0 then offset - center else offsets[bone[2]] + offset
		boneIds[index] = mesh:AddBone({
			Name = bone[1],
			ParentId = if bone[2] == 0 then nil else boneIds[bone[2]],
			CFrame = CFrame.new(offsets[index]),
			Virtual = false,
		})
	end

	local colorsAt = info.verts * 6
	local bonesAt = colorsAt + info.verts * 3
	local weightsAt = bonesAt + info.verts * 4
	local facesAt = weightsAt + info.verts * 4
	local vertices, colors = table.create(info.verts), table.create(info.verts)
	for index = 0, info.verts - 1 do
		local vertex = mesh:AddVertex(
			Vector3.new(
				buffer.readi16(source, index * 6),
				buffer.readi16(source, index * 6 + 2),
				buffer.readi16(source, index * 6 + 4)
			) / 2000
		)
		vertices[index] = vertex
		if not info.glow then
			local at = colorsAt + index * 3
			local color =
				Color3.fromRGB(buffer.readu8(source, at), buffer.readu8(source, at + 1), buffer.readu8(source, at + 2))
			colors[index] = mesh:AddColor(color, 1)
		end
		local ids, weights = {}, {}
		for slot = 0, 3 do
			local weight = buffer.readu8(source, weightsAt + index * 4 + slot)
			if weight > 0 then
				table.insert(ids, boneIds[buffer.readu8(source, bonesAt + index * 4 + slot) + 1])
				table.insert(weights, weight / 255)
			end
		end
		if skinned then
			mesh:SetVertexBones(vertex, ids)
			mesh:SetVertexBoneWeights(vertex, weights)
		end
	end
	for index = 0, info.tris - 1 do
		local a = buffer.readu16(source, facesAt + index * 6)
		local b = buffer.readu16(source, facesAt + index * 6 + 2)
		local c = buffer.readu16(source, facesAt + index * 6 + 4)
		local face = mesh:AddTriangle(vertices[a], vertices[b], vertices[c])
		if not info.glow then
			mesh:SetFaceColors(face, { colors[a], colors[b], colors[c] })
		end
		if index >= info.flat then
			local normal = mesh:AddNormal()
			mesh:SetFaceNormals(face, { normal, normal, normal })
		end
	end
	mesh:RemoveUnused()

	local baked = bake(mesh)
	local part = AssetService:CreateMeshPartAsync(
		baked or Content.fromObject(mesh),
		{ CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
	)
	if baked then
		mesh:Destroy()
	end
	look(part, if info.glow then info.color else "FFFFFF", info.glow)
	part.Name = info.name
	part.Size = Vector3.new(table.unpack(info.size))
	part.PivotOffset = CFrame.new(-center) -- позиция части задаётся от точки между лапами
	if skinned and not part:FindFirstChildWhichIsA("Bone", true) then
		local made: { Instance } = {}
		for index, bone in data.bones do
			local instance = Instance.new("Bone")
			instance.Name = bone[1]
			local offset = Vector3.new(bone[3], bone[4], bone[5])
			instance.CFrame = CFrame.new(if bone[2] == 0 then offset - center else offset)
			instance.Parent = if bone[2] == 0 then part else made[bone[2]]
			made[index] = instance
		end
	end
	return part
end

local function buildShapes(data): Model
	local model = Instance.new("Model")
	for index, shape in data.shapes do
		local part = Instance.new("Part")
		part.Name = tostring(index)
		part.Size = Vector3.new(shape[12], shape[13], shape[14])
		look(part, shape[4], shape[2])
		if not shape[3] then
			local sphere = Instance.new("SpecialMesh") -- обычный шар в Roblox нельзя вытянуть
			sphere.MeshType = Enum.MeshType.Sphere
			sphere.Parent = part
		end
		part.Parent = model
	end
	return model
end

local building = false -- сетки собираем по одной, чтобы не занять всю память разом
local library = {} -- [имя] = заготовка, общая для всех одинаковых существ или предметов

local function load(name: string)
	local entry = library[name]
	if entry then
		while not entry.ready do
			task.wait()
		end
		return entry
	end
	entry = { ready = false } :: any
	library[name] = entry
	local shared = ReplicatedStorage.Shared
	local data = require(shared.Creatures:FindFirstChild(name) or shared.Props:FindFirstChild(name)) :: any
	entry.data, entry.clips = data, {}
	local moves = shared.Moves:FindFirstChild(name) -- у предметов движений нет
	for clip, info in if moves then require(moves) :: any else {} do
		entry.clips[clip] = readClip(info, #data.bones, data.moving)
	end
	local template = Instance.new("Model")
	while building do
		task.wait()
	end
	building = true
	local ok, problem = pcall(function()
		for _, info in data.meshes do
			buildMesh(data, info).Parent = template
		end
	end)
	building = false
	if not ok then
		warn(`{name}: сетка не собралась, показываю простую фигуру.`, problem)
		template = buildShapes(data)
	end
	template.Name = name
	entry.template, entry.skinned, entry.ready = template, ok, true
	return entry
end

-- Неподвижная копия на заданном месте: предмет карты или существо для картинки в меню.
function Creature.still(name: string, at: CFrame, tint: Color3?): Model
	local entry = load(name)
	local model = entry.template:Clone()
	for _, part in model:GetChildren() do
		if entry.skinned then
			part:PivotTo(at)
		else
			local shape = entry.data.shapes[tonumber(part.Name) :: number]
			local bone, offset = shape[1] + 1, Vector3.zero
			while bone > 0 do
				local info = entry.data.bones[bone]
				offset += Vector3.new(info[3], info[4], info[5])
				bone = info[2]
			end
			part.CFrame = at
				* CFrame.new(offset)
				* CFrame.new(shape[5], shape[6], shape[7], shape[8], shape[9], shape[10], shape[11])
		end
		if tint and part.Material == Enum.Material.Neon then
			part.Color = tint
		end
	end
	return model
end

function Creature.data(name: string)
	return load(name).data
end

local all = {}

function Creature.new(species: string, at: CFrame, parent: Instance)
	local self = setmetatable({
		species = species,
		cframe = at,
		clip = "Idle",
		time = math.random() * 3,
		speed = 1,
		fade = 1,
		pose = {},
		from = nil :: any,
		entry = nil :: any,
		model = nil :: any,
		dead = false,
		hidden = false,
		parent = parent,
	}, Creature)
	task.spawn(function()
		local entry = load(species)
		if self.dead then
			return
		end
		local model = entry.template:Clone()
		self.parts, self.bones = {}, {}
		for _, part in model:GetChildren() do
			if entry.skinned then
				table.insert(self.parts, part)
				local bones = {}
				for index, bone in entry.data.bones do
					bones[index] = part:FindFirstChild(bone[1], true)
				end
				table.insert(self.bones, bones)
			else
				self.parts[tonumber(part.Name) :: number] = part
			end
		end
		self.entry, self.model = entry, model
		self:step(0)
		model.Parent = if self.hidden then nil else parent
	end)
	all[self] = true
	return self
end

function Creature.play(self, clip: string, speed: number?)
	if self.clip == clip and LOOPS[clip] then
		return
	end
	self.from = table.clone(self.pose)
	self.fade = 0
	self.clip, self.time, self.speed = clip, 0, speed or 1
end

-- Сколько длится движение, секунд. Нет такого движения: длина обычной атаки.
function Creature.length(self, clip: string): number
	local clips = self.entry and self.entry.clips
	return if clips then (clips[clip] or clips.Attack).seconds else 1
end

function Creature.height(self): number
	return if self.entry then self.entry.data.height else 5
end

function Creature.hide(self, hidden: boolean)
	self.hidden = hidden
	if self.model then
		self.model.Parent = if hidden then nil else self.parent
	end
end

-- Середина тела: сюда летят снаряды и отсюда вылетают заклинания.
function Creature.middle(self): Vector3
	return self.cframe.Position + Vector3.yAxis * self:height() * 0.5
end

function Creature.destroy(self)
	self.dead = true
	all[self] = nil
	if self.model then
		self.model:Destroy()
	end
end

-- Поворот и сдвиг каждой кости относительно её родителя.
local function sample(self)
	local clip = self.entry.clips[self.clip] or self.entry.clips.Attack
	local time = self.time / clip.seconds
	if LOOPS[self.clip] then
		time %= 1
	elseif time >= 1 then
		time = 1
		if self.clip ~= "Faint" then
			self:play("Idle")
			sample(self)
			return
		end
	end
	local at = time * (#clip.frames - 1)
	local first = math.min(math.floor(at) + 1, #clip.frames - 1)
	local a, b, mix = clip.frames[first], clip.frames[first + 1], at - first + 1
	local blend = self.fade * self.fade * (3 - 2 * self.fade)
	local pose = self.pose
	for bone = 1, #a do
		local value = a[bone]:Lerp(b[bone], mix)
		if blend < 1 and self.from[bone] then
			value = self.from[bone]:Lerp(value, blend)
		end
		pose[bone] = value
	end
end

function Creature.step(self, dt: number)
	if not self.entry then
		return
	end
	self.time += dt * self.speed
	self.fade = math.min(1, self.fade + dt / FADE)
	sample(self)
	if self.entry.skinned then
		for index, part in self.parts do
			part:PivotTo(self.cframe)
			for bone, instance in self.bones[index] do
				instance.Transform = self.pose[bone]
			end
		end
		return
	end
	local world, places = {}, {}
	for index, bone in self.entry.data.bones do
		local parent = if bone[2] == 0 then self.cframe else world[bone[2]]
		world[index] = parent * CFrame.new(bone[3], bone[4], bone[5]) * self.pose[index]
	end
	for index, shape in self.entry.data.shapes do
		places[index] = world[shape[1] + 1]
			* CFrame.new(shape[5], shape[6], shape[7], shape[8], shape[9], shape[10], shape[11])
	end
	Workspace:BulkMoveTo(self.parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

RunService.PreRender:Connect(function(dt)
	local camera = Workspace.CurrentCamera.CFrame.Position
	for creature in all do
		if not creature.hidden and (creature.cframe.Position - camera).Magnitude < FAR then
			creature:step(dt)
		end
	end
end)

return Creature
