-- Существа и предметы на экране: сетка с костями, собранная из данных модуля, и движения.
-- Если Roblox не разрешил собрать сетку, вместо неё фигура из шаров и блоков с теми же движениями.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Crystals = require(ReplicatedStorage.Shared.Crystals)
local Data = require(ReplicatedStorage.Shared.Data)
local Shop = require(ReplicatedStorage.Shared.Shop)
local Skin = require(script.Parent.Skin)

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
	-- «=» в конце означает лишние нули: распаковщик сжатых данных может на них споткнуться
	local extra = if string.sub(text, -2) == "==" then 2 elseif string.sub(text, -1) == "=" then 1 else 0
	local exact = buffer.create(size - extra)
	buffer.copy(exact, 0, result, 0, size - extra)
	return exact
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

local function brightness(color: Color3): number
	return color.R * 0.3 + color.G * 0.59 + color.B * 0.11
end

local function repaint(color: Color3, paint, middle: number): Color3
	return if paint.turn then Skin.turn(color, paint.turn) else Skin.shade(brightness(color), paint, middle):Lerp(color, paint.keep)
end

-- Снег на предметах: чем ровнее место смотрит вверх, тем оно белее.
local SNOW = { white = Color3.fromRGB(240, 246, 255) }
local PAINTS = { Snow = SNOW, Square = { dark = "2B2638", mid = "7F788E", light = "ECE6F4", glow = "B45CFF", keep = 0.22 } } -- не из магазина: снег и каменный пол площади

-- Окрас по имени. Shiny: сияющее существо, его цвет зависит от стихии.
local function coat(name: string, paintId: string?)
	if paintId == "Shiny" then
		local family = Data.families[Data.species[name].family]
		return { turn = family.shine, glow = Skin.turn(Color3.fromHex(family.color), family.shine):ToHex() }
	end
	return paintId and (PAINTS[paintId] or Shop.find(Data.paints, paintId))
end

local function snowed(color: Color3, normal: Vector3): Color3
	local up = if normal.Magnitude > 0 then normal.Unit.Y else 0
	return color:Lerp(SNOW.white, math.clamp((up - 0.35) / 0.4, 0, 1) * 0.92)
end

-- Простая сетка (предметы и часть существ): цвет хранится прямо в точках.
local function readPlain(info)
	local source, count = decode(info.data), info.verts
	local bonesAt = count * 9
	local form = { places = {}, shades = {}, faces = {}, ids = {}, weights = {} }
	for index = 0, count - 1 do
		local x, y = buffer.readi16(source, index * 6), buffer.readi16(source, index * 6 + 2)
		form.places[index + 1] = Vector3.new(x, y, buffer.readi16(source, index * 6 + 4)) / 2000
		local at = count * 6 + index * 3
		form.shades[index + 1] =
			Color3.fromRGB(buffer.readu8(source, at), buffer.readu8(source, at + 1), buffer.readu8(source, at + 2))
	end
	for slot = 0, count * 4 - 1 do
		form.ids[slot + 1] = buffer.readu8(source, bonesAt + slot) + 1
		form.weights[slot + 1] = buffer.readu8(source, bonesAt + count * 4 + slot) / 255
	end
	for corner = 0, info.tris * 3 - 1 do
		form.faces[corner + 1] = buffer.readu16(source, count * 17 + corner * 2) + 1
	end
	return form
end

local function buildMesh(data, info, paint, form): MeshPart
	local mesh = Skin.claim(function()
		return AssetService:CreateEditableMesh()
	end)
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

	local places, faces, shades = form.places, form.faces, form.shades
	local snowy = paint == SNOW and shades ~= nil
	local function triangle(index: number)
		local a, b, c = faces[index * 3 - 2], faces[index * 3 - 1], faces[index * 3]
		return a, b, c, if snowy then (places[b] - places[a]):Cross(places[c] - places[a]) else Vector3.zero
	end
	local normals = table.create(info.verts, Vector3.zero)
	for index = 1, if snowy then info.tris else 0 do
		local a, b, c, normal = triangle(index)
		normals[a] += normal
		normals[b] += normal
		normals[c] += normal
	end
	local middle = 0
	for _, shade in shades or {} do
		middle += brightness(shade) / info.verts
	end
	local vertices, colors, corners = table.create(info.verts), {}, {}
	for index, place in places do
		Skin.rest()
		vertices[index] = mesh:AddVertex(place)
		if skinned then
			local ids, weights = {}, {}
			for slot = index * 4 - 3, index * 4 do
				if form.weights[slot] > 0 then
					table.insert(ids, boneIds[form.ids[slot]])
					table.insert(weights, form.weights[slot])
				end
			end
			mesh:SetVertexBones(vertices[index], ids)
			mesh:SetVertexBoneWeights(vertices[index], weights)
		end
	end
	-- Цвет: у простых сеток по точкам, у существ с картинками по углам треугольников, и то лишь если картинки не собрались.
	for index, shade in if info.glow or form.surface or form.texture then {} else shades or form.colors do
		if paint == SNOW and shades then
			shade = snowed(shade, normals[index])
		elseif paint and shades then
			shade = repaint(shade, paint, middle)
		end
		colors[index] = mesh:AddColor(shade, 1)
	end
	for index, place in form.uvs or {} do
		corners[index] = mesh:AddUV(place)
	end
	for index = 1, info.tris do
		Skin.rest()
		local a, b, c, slope = triangle(index)
		local face = mesh:AddTriangle(vertices[a], vertices[b], vertices[c])
		local slots = form.corners
		if slots then
			a, b, c = slots[index * 3 - 2], slots[index * 3 - 1], slots[index * 3]
			mesh:SetFaceUVs(face, { corners[a], corners[b], corners[c] })
		end
		if colors[a] then
			local shown = { colors[a], colors[b], colors[c] }
			if paint == SNOW and index > info.flat then -- у гранёных предметов снег лежит по граням
				for corner, vertex in { a, b, c } do
					shown[corner] = mesh:AddColor(snowed(shades[vertex], slope), 1)
				end
			end
			mesh:SetFaceColors(face, shown)
		end
		if index > info.flat then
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
	local neon = info.glow and not form.surface and not form.texture
	look(part, if not neon then "FFFFFF" elseif paint and paint.glow then paint.glow else info.color, neon)
	if form.surface then
		form.surface:Clone().Parent = part
	elseif form.texture then
		part.TextureContent = form.texture
		part.Material = Enum.Material.Sand -- карты блеска тут нет, а гладкий пластик бликует, как мокрый
	end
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

local function buildShapes(data, paint): Model
	local model = Instance.new("Model")
	for index, shape in data.shapes do
		local part = Instance.new("Part")
		part.Name = tostring(index)
		part.Size = Vector3.new(shape[12], shape[13], shape[14])
		look(part, shape[4], shape[2])
		if paint == SNOW then
			part.Color = part.Color:Lerp(SNOW.white, if shape[2] then 0 else 0.4)
		elseif paint then
			part.Color = if shape[2] then Color3.fromHex(paint.glow) else repaint(part.Color, paint, 0.4)
		end
		if not shape[3] then
			local sphere = Instance.new("SpecialMesh") -- обычный шар в Roblox нельзя вытянуть
			sphere.MeshType = Enum.MeshType.Sphere
			sphere.Parent = part
		end
		part.Parent = model
	end
	return model
end

-- Пока настоящее существо собирается, на его месте двигается дымчатый силуэт из тех же шаров и блоков.
local function buildGhost(data): Model
	local model = buildShapes(data)
	for _, part in model:GetChildren() do
		look(part, "6E83A3", false)
		part.Transparency = 0.8
		part.CastShadow = false
	end
	return model
end

local LANES = 3 -- столько существ собираем сразу: пока Roblox запекает одно, считаем другое. Больше не влезет в память: сетка в сборке занимает около 10 МБ
local building, built, began = 0, 0, os.clock()
-- [имя и окрас] = заготовка, общая для всех одинаковых существ или предметов
local library = {}
local KEEP = 90 -- столько секунд храним заготовку существа, которого нигде не видно

-- Вид на каждой ступени пробуждения, третий у босса: свечение тела, число кристаллов и их высота в долях роста.
local LOOKS = { { glow = 3.2, crystals = 4, tall = 0.2 }, { glow = 4.4, crystals = 9, tall = 0.27 }, { glow = 5, crystals = 9, tall = 0.32 } }
local SPIRE = "FxSpire" -- деталь, из которой кристаллы

-- Во сколько раз пробуждённое существо крупнее обычного.
function Creature.scale(stage: number?): number
	return if stage then (Data.awakenings[stage] or Data.boss).size else 1
end

local function stretch(at: CFrame, size: number): CFrame
	return at + at.Position * (size - 1)
end

local function enlarge(model: Model, times: number)
	for _, inside in model:GetDescendants() do
		if inside:IsA("BasePart") then
			inside.Size *= times
			inside.PivotOffset = stretch(inside.PivotOffset, times)
		elseif inside:IsA("Bone") then
			inside.CFrame = stretch(inside.CFrame, times)
		end
	end
end

-- Копия заготовки для показа. Пока жива хоть одна, заготовку не выбрасываем.
local function copy(entry, stage: number?): Model
	local model = entry.template:Clone()
	if stage then
		enlarge(model, Creature.scale(stage))
		for _, inside in model:GetDescendants() do
			if inside:IsA("SurfaceAppearance") then
				inside.EmissiveStrength = LOOKS[stage].glow
			end
		end
	end
	if entry.pictures and #entry.pictures > 0 then -- живые картинки иногда рисуются до того, как готова маска свечения: весь зверь белый, пока яркость не тронешь
		for _, late in { 0.6, 3 } do
			task.delay(late, function()
				for _, inside in model:GetDescendants() do
					if inside:IsA("SurfaceAppearance") then
						inside.EmissiveStrength += 0.01
					end
				end
			end)
		end
	end
	entry.users += 1
	model.Destroying:Once(function()
		entry.users -= 1
		entry.seen = os.clock()
	end)
	return model
end

-- Освобождает память от существ, которых давно не видно.
local function forget()
	for key, entry in library do
		if entry.data.walk and entry.ready and entry.users == 0 and os.clock() - entry.seen > KEEP then
			entry.template:Destroy()
			Skin.free(entry.pictures)
			library[key] = nil
		end
	end
end

-- Описание существа или предмета: размеры, кости, сама сетка в виде текста.
function Creature.data(name: string)
	local shared = ReplicatedStorage.Shared
	return require(shared.Creatures:FindFirstChild(name) or shared.Props:FindFirstChild(name)) :: any
end

-- Очередь на сборку: сперва существа рядом с игроком, потом предметы карты, картинки для меню и в конце то, что понадобится позже.
local NEAR, ITEM, MENU, LATER = 1, 2, 3, 4

local function mustWait(entry): boolean
	if building >= LANES then
		return true
	end
	for _, other in library do
		if not other.started and other.rank < entry.rank then
			return true
		end
	end
	return false
end

-- Меняет силуэт в заготовке на настоящую сетку.
local function finish(entry, name: string, paint)
	local data = entry.data
	local got, text = true, nil
	while entry.rank == LATER and mustWait(entry) do -- и сеть не занимаем, пока качается нужное сейчас
		task.wait()
	end
	if data.skin then
		got, text = pcall(Skin.fetch, name)
	end
	while mustWait(entry) do
		task.wait()
	end
	building += 1
	entry.started = true
	local template = Instance.new("Model")
	local ok, problem = pcall(function()
		assert(got, text)
		local forms = nil
		if data.skin then
			forms, entry.pictures = Skin.open(text, data, paint, decode)
		end
		for index, info in data.meshes do
			buildMesh(data, info, paint, if forms then forms[index] else readPlain(info)).Parent = template
		end
	end)
	building -= 1
	built += 1
	if not ok then
		warn(`{name}: сетка не собралась, показываю простую фигуру.`, problem)
		template = buildShapes(data, paint)
	end
	template.Name = name
	entry.template, entry.skinned, entry.ready, entry.seen = template, ok, true, os.clock()
	for _, other in library do
		if not other.ready then
			return
		end
	end
	if RunService:IsStudio() then -- в окне Output видно, за сколько собралось всё нужное
		print(`Собрано моделей: {built}, прошло {math.round(os.clock() - began)} с`)
	end
end

-- Заготовка. Пока ready ещё false, в ней силуэт, а у перекрашенного родной вид, если он уже собран.
local function load(name: string, paintId: string?, rank: number)
	local key = name .. (paintId or "")
	local entry, data = library[key], Creature.data(name)
	if rank ~= LATER and not data.walk then -- походка есть только у существ
		rank = ITEM
	end
	if not entry then
		forget()
		local plain = library[name]
		local same = plain ~= nil and plain.ready
		if same then
			plain.seen = os.clock() -- её покрытие ещё на экране
		end
		entry = {
			name = name,
			ready = false,
			started = false,
			users = 0,
			seen = os.clock(),
			rank = rank,
			data = data,
			clips = {},
			pictures = {},
			template = if same then plain.template:Clone() else buildGhost(data),
			skinned = same and plain.skinned,
		} :: any
		library[key] = entry
		for _, file in { name, name .. "Scene" } do -- у предметов движений нет, длинные движения для сценок лежат отдельно
			local moves = ReplicatedStorage.Shared.Moves:FindFirstChild(file)
			for clip, info in if moves then require(moves) :: any else {} do
				entry.clips[clip] = readClip(info, #data.bones, data.moving)
			end
		end
		task.spawn(finish, entry, name, coat(name, paintId))
	end
	entry.rank, entry.seen = math.min(entry.rank, rank), os.clock()
	return entry
end

local function wait(entry)
	while not entry.ready do
		task.wait()
	end
end

-- Место кости от точки между лапами, пока существо стоит неподвижно. bone 0: сама точка.
local function rest(data, bone: number): Vector3
	local offset = Vector3.zero
	while bone > 0 do
		local info = data.bones[bone]
		offset += Vector3.new(info[3], info[4], info[5])
		bone = info[2]
	end
	return offset
end

-- Собирает заранее то, что скоро понадобится. Очереди не мешает: берётся за дело, когда собрано всё нужное сейчас.
function Creature.warm(name: string, paint: string?)
	load(name, paint, LATER)
end

-- Цвет для Neon. В Roblox он в несколько раз ярче заданного: без затемнения оранжевый выходит жёлтым, а фиолетовый розовым.
function Creature.neon(color: Color3): Color3
	return color:Lerp(Color3.new(), 0.45)
end

-- Части предмета россыпью, для эффектов. Не ждёт: пока сетки нет, отдаёт nil, а сборку начинает.
function Creature.pieces(name: string): { MeshPart }?
	local entry = load(name, nil, ITEM)
	return if entry.ready and entry.skinned then entry.template:Clone():GetChildren() else nil
end

-- Кристаллы своей стихии на теле пробуждённого: часть, номер кости и место от неё.
local function grow(model: Model, entry, stage: number?, paint: string?)
	local grown = {}
	local look, size, info = LOOKS[stage :: any], Creature.scale(stage), Creature.data(SPIRE)
	local dye = coat(entry.name, paint)
	for index = 1, if look and entry.ready then look.crystals else 0 do
		local spot = Crystals[entry.name][index]
		local place, way = Vector3.new(spot[2], spot[3], spot[4]), Vector3.new(spot[5], spot[6], spot[7])
		local tall = entry.data.height * size * look.tall * spot[8] / info.height
		local from = (place - rest(entry.data, spot[1])) * size
		local at = CFrame.lookAt(from, from + way)
			* CFrame.Angles(-math.pi / 2, index * 2.4, 0) -- у детали остриё сверху
		local glow = Color3.fromHex(if dye then dye.glow else Data.families[Data.species[entry.name].family].color)
		for number, part in (Creature.pieces(SPIRE) or {}) :: { MeshPart } do
			local mesh = info.meshes[number]
			part.Color = if mesh.glow then Creature.neon(glow) else glow:Lerp(Color3.new(), 0.5)
			part.Size *= tall
			part.PivotOffset = CFrame.new()
			part.Parent = model
			table.insert(grown, { part = part, bone = spot[1], at = at * CFrame.new(Vector3.new(table.unpack(mesh.center)) * tall) })
		end
	end
	return grown
end

local function pose(entry, at: CFrame, tint: Color3?, stage: number?, paint: string?): Model
	local model, size = copy(entry, stage), Creature.scale(stage)
	for _, part in model:GetChildren() do
		if entry.skinned then
			part:PivotTo(at)
		else
			local shape = entry.data.shapes[tonumber(part.Name) :: number]
			local place = CFrame.new(shape[5], shape[6], shape[7], shape[8], shape[9], shape[10], shape[11])
			part.CFrame = at * stretch(place + rest(entry.data, shape[1] + 1), size)
		end
		local surface = part:FindFirstChildWhichIsA("SurfaceAppearance")
		if tint and surface then
			surface.EmissiveTint, surface.EmissiveStrength = tint, 4 -- сама картинка здесь серая, поэтому сильнее обычного
		elseif tint and part.Material == Enum.Material.Neon then
			part.Color = tint
		end
	end
	for _, crystal in grow(model, entry, stage, paint) do
		crystal.part.CFrame = at * CFrame.new(rest(entry.data, crystal.bone) * size) * crystal.at
	end
	return model
end

-- Неподвижная копия на заданном месте: предмет карты или существо для картинки в меню.
-- paint: окрас из магазина или из PAINTS. early получает силуэт, если настоящее ещё не собрано. stage: пробуждение.
function Creature.still(name: string, at: CFrame, tint: Color3?, paint: string?, early: ((Model) -> ())?, stage: number?): Model
	local entry = load(name, paint, MENU)
	if early and not entry.ready then
		early(pose(entry, at, nil, stage))
	end
	wait(entry)
	if stage then
		wait(load(SPIRE, nil, ITEM))
	end
	return pose(entry, at, tint, stage, paint)
end

local all = {}

-- Показывает то, что сейчас в заготовке: силуэт или готовое существо.
local function dress(self, entry)
	if self.model then
		self.model:Destroy()
	end
	local model = copy(entry, self.stage)
	if self.size ~= Creature.scale(self.stage) then
		enlarge(model, self.size)
	end
	self.entry, self.model, self.skinned = entry, model, entry.skinned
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
	self.grown = grow(model, entry, self.stage, self.paint)
	self:step(0)
	model.Parent = if self.hidden then nil else self.parent
end

function Creature.new(species: string, at: CFrame, parent: Instance, paint: string?, stage: number?)
	local self = setmetatable({
		species = species,
		paint = paint,
		stage = stage,
		size = Creature.scale(stage),
		grown = {} :: any,
		cframe = at,
		clip = "Idle",
		time = math.random() * 3,
		speed = 1,
		fade = 1,
		pose = {},
		from = nil :: any,
		gait = nil :: any, -- чем заняты лапы, пока тело бьёт
		strode = nil :: any,
		entry = nil :: any,
		model = nil :: any,
		aura = nil :: any, -- часть с частицами из Effects.aura
		dead = false,
		hidden = false,
		parent = parent,
	}, Creature)
	local entry = load(species, paint, NEAR)
	local spire = if stage then load(SPIRE, nil, ITEM) else entry
	dress(self, entry)
	if not entry.ready or not spire.ready then
		task.spawn(function()
			wait(entry)
			wait(spire)
			if not self.dead then
				dress(self, entry)
			end
		end)
	end
	all[self] = true
	return self
end

function Creature.play(self, clip: string, speed: number?)
	if self.clip == clip and LOOPS[clip] then
		return
	end
	local from, fade = self.from, self.fade
	self.from = table.clone(self.pose)
	self.fade = 0
	local time, gait = 0, self.gait
	if not LOOPS[clip] then
		if LOOPS[self.clip] then
			self.strode = { clip = self.clip, time = self.time, at = os.clock(), from = from, fade = fade } -- бить начал на бегу
		end
	else
		if gait and gait.clip == clip then
			time = gait.time -- лапы и так бежали: продолжают с той же ноги
		end
		self.gait = nil
	end
	self.clip, self.time, self.speed = clip, time, speed or 1
end

-- Бег поверх удара: тело бьёт, а лапы идут своей походкой. Звать каждый кадр, пока длится удар.
-- clip: Walk или Run, nil: остановился. keep: лапа, которая занята ударом и не бежит, например "FUpR".
function Creature.stride(self, clip: string?, speed: number?, keep: string?)
	local gait = self.gait
	if not clip then
		if gait then
			gait.want = 0
		end
		return
	end
	if not gait then
		local was = self.strode
		local same = was ~= nil and was.clip ~= "Idle" and os.clock() - was.at < 0.1
		gait = { clip = if same then was.clip else clip, time = if same then was.time else 0, weight = if same then 1 else 0, pose = {}, from = if same then was.from or {} else {}, fade = if same then was.fade else 1 }
		self.gait = gait
	end
	if gait.clip ~= clip then -- с бега на шаг: та же нога, переход плавный
		gait.time *= self:length(clip) / self:length(gait.clip)
		gait.clip, gait.from, gait.fade = clip, table.clone(gait.pose), 0
	end
	gait.want, gait.speed, gait.keep = 1, speed or 1, keep
end

-- Где сейчас точка тела. at отсчитывается от кости, пока та не повёрнута.
function Creature.spot(self, name: string, at: Vector3?): Vector3
	local bones, index, place = self.entry.data.bones, 0, CFrame.new(at or Vector3.zero)
	for number, bone in bones do
		if bone[1] == name then
			index = number
		end
	end
	while index > 0 do
		local bone = bones[index]
		place = CFrame.new(bone[3], bone[4], bone[5]) * (self.pose[index] or CFrame.identity) * place
		index = bone[2]
	end
	return self.cframe * (place.Position * self.size)
end

-- Сколько длится движение, секунд. Нет такого движения: длина обычной атаки.
function Creature.length(self, clip: string): number
	local clips = self.entry and self.entry.clips
	return if clips then (clips[clip] or clips.Attack).seconds else 1
end

function Creature.height(self): number
	return Creature.data(self.species).height * self.size
end

-- От середины до морды.
function Creature.front(self): number
	return Creature.data(self.species).front * self.size
end

function Creature.hide(self, hidden: boolean)
	self.hidden = hidden
	if self.model then
		self.model.Parent = if hidden then nil else self.parent
	end
	if self.aura then
		self.aura.Parent = if hidden then nil else self.parent
	end
end

-- Другой размер, пока существо живёт: в пробе trials/wolf волк растёт. Кристаллы пробуждения при этом не растут.
function Creature.resize(self, size: number)
	enlarge(self.model, size / self.size)
	self.size = size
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
	if self.aura then
		self.aura:Destroy()
	end
end

-- Поза в доле time от начала движения. from, fade: из какой позы в неё переходит и насколько уже перешло.
local function mixed(pose, clip, time: number, from, fade: number)
	local at = time * (#clip.frames - 1)
	local first = math.min(math.floor(at) + 1, #clip.frames - 1)
	local a, b, mix = clip.frames[first], clip.frames[first + 1], at - first + 1
	local blend = fade * fade * (3 - 2 * fade)
	for bone = 1, #a do
		local value = a[bone]:Lerp(b[bone], mix)
		if blend < 1 and from[bone] then
			value = from[bone]:Lerp(value, blend)
		end
		pose[bone] = value
	end
end

-- Места костей от точки между лапами.
local function placesOf(bones, pose): { CFrame }
	local world = {}
	for index, bone in bones do
		local parent = if bone[2] == 0 then CFrame.identity else world[bone[2]]
		world[index] = parent * CFrame.new(bone[3], bone[4], bone[5]) * pose[index]
	end
	return world
end

-- Доворачивает кость так, чтобы её ось axis легла вдоль way.
local function aimed(turn: CFrame, axis: Vector3, way: Vector3): CFrame
	local now = turn * axis
	local around = now:Cross(way)
	return if around.Magnitude < 1e-5 then turn else CFrame.fromAxisAngle(around.Unit, now:Angle(way)) * turn
end

local LEGS = { FUpL = true, FUpR = true, BUpL = true, BUpR = true } -- за бедром по порядку идут голень, стопа и пальцы
-- Ставит лапы туда, где они в походке, а тело оставляет как в ударе: колено и локоть находим по длине костей.
local function tread(self, dt: number)
	local gait, bones, pose = self.gait, self.entry.data.bones, self.pose
	gait.weight = math.clamp(gait.weight + dt * (if gait.want > 0 then 8 else -8), 0, 1)
	if gait.want == 0 and gait.weight == 0 then
		self.gait = nil
		return
	end
	gait.time += dt * gait.speed
	gait.fade = math.min(1, gait.fade + dt / FADE)
	local clip = self.entry.clips[gait.clip]
	mixed(gait.pose, clip, gait.time / clip.seconds % 1, gait.from, gait.fade)
	local share = gait.weight * gait.weight * (3 - 2 * gait.weight)
	pose[1] = CFrame.new(gait.pose[1].Position * share) * pose[1] -- тело покачивается в такт шагам
	local now, goal = placesOf(bones, pose), placesOf(bones, gait.pose)
	for thigh, bone in bones do
		if not LEGS[bone[1]] or bone[1] == gait.keep then
			continue
		end
		local shin, foot, toes = thigh + 1, thigh + 2, thigh + 3
		local upper, lower = Vector3.new(bones[shin][3], bones[shin][4], bones[shin][5]), Vector3.new(bones[foot][3], bones[foot][4], bones[foot][5])
		local a, b, hip = upper.Magnitude, lower.Magnitude, now[thigh].Position
		local way = now[foot].Position:Lerp(goal[foot].Position, share) - hip
		local far = math.clamp(way.Magnitude, math.abs(a - b) + 0.01, a + b - 0.01)
		way = way.Unit
		local knee = (now[shin].Position - hip):Lerp(goal[shin].Position - goal[thigh].Position, share)
		local along = (a * a + far * far - b * b) / (2 * far)
		local joint = way * along + (knee - way * knee:Dot(way)).Unit * math.sqrt(math.max(0, a * a - along * along))
		local first = aimed(now[thigh].Rotation:Lerp(goal[thigh].Rotation, share), upper, joint)
		local second = aimed(now[shin].Rotation:Lerp(goal[shin].Rotation, share), lower, way * far - joint)
		pose[thigh] = now[bone[2]].Rotation:Inverse() * first
		pose[shin] = first:Inverse() * second
		pose[foot] = second:Inverse() * now[foot].Rotation:Lerp(goal[foot].Rotation, share)
		pose[toes] = pose[toes]:Lerp(gait.pose[toes], share)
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
	mixed(self.pose, clip, time, self.from, self.fade)
end

function Creature.step(self, dt: number)
	self.time += dt * self.speed
	self.fade = math.min(1, self.fade + dt / FADE)
	sample(self)
	if self.gait then
		tread(self, dt)
	end
	if self.aura then
		self.aura.CFrame = CFrame.new(self:middle())
	end
	local size = self.size
	if self.skinned then
		for index, part in self.parts do
			part:PivotTo(self.cframe)
			for bone, instance in self.bones[index] do
				instance.Transform = stretch(self.pose[bone], size)
			end
		end
		if #self.grown == 0 then
			return
		end
	end
	-- дальше места костей от точки между лапами: по ним стоят шары запасной фигуры и кристаллы
	local world, parts, places = placesOf(self.entry.data.bones, self.pose), {}, {}
	for index, shape in if self.skinned then {} else self.entry.data.shapes do
		parts[index] = self.parts[index]
		places[index] = self.cframe
			* stretch(world[shape[1] + 1] * CFrame.new(shape[5], shape[6], shape[7], shape[8], shape[9], shape[10], shape[11]), size)
	end
	for _, crystal in self.grown do
		table.insert(parts, crystal.part)
		table.insert(places, self.cframe * stretch(world[crystal.bone], size) * crystal.at)
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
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
