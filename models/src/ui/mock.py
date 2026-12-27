p='/tmp/claude-0/s/360014489529/scratchpad/mock2.luau'; s=open('/tmp/claude-0/s/360014489529/scratchpad/mock2_old.luau').read()
def r(a,b,n=1):
    global s; assert s.count(a)==n,(s.count(a),a[:80]); s=s.replace(a,b)
r('prop("ProximityPrompt", "Triggered");','prop("ProximityPrompt", "Triggered"); for _,n in {"PromptButtonHoldBegan","PromptButtonHoldEnded","TriggerEnded","PromptHidden"} do prop("ProximityPrompt",n) end prop("TextButton","InputBegan"); prop("TextButton","InputEnded"); ')
r('local pg = I.new("Folder")','''-- кнопки следят за своим видом: сравниваем раз в 0.05 с
GUISTATE={} local watched={} function guiState(b) return GUISTATE[b] or roblox.Enum.GuiState.Idle end
roblox.implementMethod("TextButton","GetPropertyChangedSignal",function(b,n) return {Connect=function(_,f) if n~="GuiState" then table.insert(watched,{b,n,b[n],f}) end end} end)
function poll() local keep={} for _,w in watched do if w[1].Parent then table.insert(keep,w) local now=w[1][w[2]] if now~=w[3] then w[3]=now w[4]() end elseif not w[5] then w[5]=true table.insert(keep,w) end end watched=keep end
task.spawn(function() while true do task.wait(.05) poll() end end)
SCREEN=roblox.Vector2.new(740,320) roblox.implementMethod("ScreenGui","GetPropertyChangedSignal",function() return {Connect=function() end} end)
roblox.implementMethod("ViewportFrame","GetPropertyChangedSignal",function() return {Connect=function() end} end)
roblox.implementMethod("Frame","GetPropertyChangedSignal",function() return {Connect=function() return {Disconnect=function() end} end} end) prop("Frame","Destroying") roblox.implementMethod("Camera","WorldToScreenPoint",function(_,p) assert(typeof(p)=="Vector3" or p.X) return roblox.Vector3.new(260,190,20),true end)
local pg = I.new("Folder")''')
r('AssetService = { CreateEditableMesh=function() error("нет сеток в проверке") end },','AssetService = { CreateEditableMesh=function() error("нет сеток в проверке") end, CreateEditableImage=function(_,o) return {Size=o.Size,WritePixelsBuffer=function(_,at,size,b) assert(buffer.len(b)==size.X*size.Y*4) end} end, CreateDataModelContentAsync=function() error("нет запекания в проверке") end },')
r('EncodingService = { DecompressBuffer=function() error("нет сжатия в проверке") end },','EncodingService = { DecompressBuffer=function(_,b) if NOART then error("нет сжатия в проверке") end return buffer.fromstring(require("@lune/serde").decompress("zstd",buffer.tostring(b))) end },')
r('ProximityPromptService = {},','ProximityPromptService = {PromptShown=lsig()},')
r('UserInputService = { TouchEnabled=true, KeyboardEnabled=false },','UserInputService = { TouchEnabled=true, KeyboardEnabled=false, GetStringForKeyCode=function(_,k) return k.Name end },')
r("local text=s.Source:gsub(","if s.Name=='Look' then s={Source=s.Source:gsub('ready%[name%] = (Skin%.art%b())','assert(%1==\"картинка\") ready[name] = Content.fromUri(\"ui://\"..name)'),Name='Look'} assert(s.Source:find('ui://')) end if s.Name=='Tome' then local n s={Source=s.Source:gsub('list%[index%] = (Skin%.art%b())',(if process.args[1]=='trade' then 'assert(%1==\"картинка\") ' else '')..'list[index] = Content.fromUri(\"ui://tome\"..index)'),Name='Tome',Parent=s.Parent} assert(s.Source:find('ui://')) end local text=s.Source:gsub('screen%.AbsoluteSize','SCREEN'):gsub('button%.GuiState','guiState(button)'):gsub('Enum%.CompressionAlgorithm%.Zstd','nil'):gsub(")
r('env.Instance={new=I.new};','env.Instance={new=I.new}; env.guiState=guiState; env.Content={fromObject=function() return "картинка" end,fromUri=roblox.Content.fromUri}')
r('local store = {} DOWN=false','FRAME=0 task.spawn(function() while true do FRAME+=1 task.wait() end end) local store = {} DOWN=false NOART=process.env.NOART~=nil')
r('ProximityPromptService = {PromptShown','ContentProvider = { PreloadAsync=function(_,l,f) task.wait(.05/SPEED) for _,x in l do f(x.SoundId,if isLoaded(x) then roblox.Enum.AssetFetchStatus.Success else roblox.Enum.AssetFetchStatus.Failure) end end }, ProximityPromptService = {PromptShown')
r("gsub('sound%.IsLoaded','isLoaded(sound)')","gsub('wanted%.IsLoaded','isLoaded(wanted)')")
r('env.Instance={new=I.new}; env.guiState','env.Instance={new=I.new}; env.time=function() return FRAME end env.guiState')
r('GetChildren() do if x.Name~="Sound" and','GetChildren() do if x.ClassName=="Sound" and x.Name~="Sound" and')
r('proxies.SoundService:GetChildren() do BADID[x.SoundId]=true','proxies.SoundService:GetChildren() do if x.ClassName=="Sound" then BADID[x.SoundId]=true end')
r('assert(#music-n==2,"перебор не остановился")','assert(#music==n,"заиграл битый трек")')
i=s.index('-- dump to HTML'); j=s.index('function dumpBoard(name)')
s=s[:i]+r'''-- dump to HTML
local json=require("@lune/serde")
function dump(name,g)
	poll()
	local out = {}
	local E=roblox.Enum
	local function rgb(c) return {math.round(c.R*255),math.round(c.G*255),math.round(c.B*255)} end
	local function col(c,a) local v=rgb(c) return ("rgba(%d,%d,%d,%.3f)"):format(v[1],v[2],v[3],a or 1) end
	local function grad(o) local u=o:FindFirstChildOfClass("UIGradient") if not u then return nil end local t={rot=u.Rotation,c={},a={}}
		for _,k in u.Color.Keypoints do table.insert(t.c,{k.Time,rgb(k.Value)}) end for _,k in u.Transparency.Keypoints do table.insert(t.a,{k.Time,1-k.Value}) end return t end
	local function kids(p,x,y,w,h,q)
		if p.ClassName=="ScrollingFrame" or p.Name=="клип" then q=if q then {math.max(q[1],x),math.max(q[2],y),math.min(q[3],x+w),math.min(q[4],y+h)} else {x,y,x+w,y+h} end
		local list = p:FindFirstChildOfClass("UIListLayout")
		local ch,nth={},{} for n,c in p:GetChildren() do nth[c]=n if c:IsA("GuiObject") and c.Visible then table.insert(ch,c) end end
		local grid=p:FindFirstChildOfClass("UIGridLayout")
		local function by(k) table.sort(ch,function(a,b) if a[k]~=b[k] then return a[k]<b[k] end return nth[a]<nth[b] end) end
		if grid then by("LayoutOrder") local cs,cp=grid.CellSize,grid.CellPadding local cw,chh=cs.X.Scale*w+cs.X.Offset,cs.Y.Scale*h+cs.Y.Offset local per=math.max(1,math.floor((w+cp.X.Offset)/(cw+cp.X.Offset)))
			for i,c in ch do c.Size=roblox.UDim2.fromOffset(cw,chh) c.Position=roblox.UDim2.fromOffset(((i-1)%per)*(cw+cp.X.Offset),((i-1)//per)*(chh+cp.Y.Offset)) end end
		by(if list then "LayoutOrder" else "ZIndex")
		local horiz = list and list.FillDirection==E.FillDirection.Horizontal
		local total, off = 0, 0
		if list then for i,c in ch do total += horiz and c.Size.X.Scale*w+c.Size.X.Offset or 0; if i>1 then total+=list.Padding.Scale*w+list.Padding.Offset end end
			if horiz and list.HorizontalAlignment==E.HorizontalAlignment.Center then off=(w-total)/2 end
			if horiz and total>w+.5 and p.ClassName~="ScrollingFrame" then print("OVERFLOW",name,p:GetFullName(),total,w) end end
		for _,c in ch do
			local cw,chh=c.Size.X.Scale*w+c.Size.X.Offset, c.Size.Y.Scale*h+c.Size.Y.Offset
			local lim=c:FindFirstChildOfClass("UISizeConstraint") if lim then cw,chh=math.min(cw,lim.MaxSize.X),math.min(chh,lim.MaxSize.Y) end
			local cx,cy
			if list then if horiz then cx,cy=x+off,y; off+=cw+list.Padding.Scale*w+list.Padding.Offset else cx,cy=x,y+off; off+=chh+list.Padding.Scale*h+list.Padding.Offset end
			else cx=x+c.Position.X.Scale*w+c.Position.X.Offset-c.AnchorPoint.X*cw; cy=y+c.Position.Y.Scale*h+c.Position.Y.Offset-c.AnchorPoint.Y*chh end
			if cw<=0 or chh<=0 then print("РАЗМЕР",name,c:GetFullName(),cw,chh) end
			local isT=(c:IsA("TextLabel") or c:IsA("TextButton")) and c.TextTransparency<1 and c.Text~=""
			local rad=c:FindFirstChildOfClass("UICorner"); local mx=c:FindFirstChildOfClass("UITextSizeConstraint") local st=c:FindFirstChildOfClass("UIStroke")
			local css=("left:%.1fpx;top:%.1fpx;width:%.1fpx;height:%.1fpx;border-radius:%dpx;"):format(cx,cy,cw,chh,rad and math.min(rad.CornerRadius.Offset,math.min(cw,chh)/2) or 0)
			if c.Rotation~=0 then css..=("transform:rotate(%.1fdeg);"):format(c.Rotation) end
			if q then local v=function(a) return if a>0 then a else -40 end css..=("clip-path:inset(%.1fpx %.1fpx %.1fpx %.1fpx);"):format(v(q[2]-cy),v(cx+cw-q[3]),v(cy+chh-q[4]),v(q[1]-cx)) end
			local data=""
			local gr=grad(c)
			if c:IsA("ImageLabel") and tostring(c.ImageContent):find("ui://") then
				local slice,ro,rs=c.SliceCenter,c.ImageRectOffset,c.ImageRectSize
				data=json.encode("json",{img=c.ImageContent.Uri:sub(6),mode=c.ScaleType.Name,corner=slice.Min.X,far=slice.Max.X,scale=c.SliceScale,rect={ro.X,ro.Y,rs.X,rs.Y},tint=rgb(c.ImageColor3),a=1-c.ImageTransparency,grad=gr,tile=c.TileSize.X.Offset})
			elseif c:IsA("ImageLabel") then data=json.encode("json",{img="нет"})
			elseif c:IsA("ViewportFrame") then data=json.encode("json",{pet=c.Name,tint=rgb(c.ImageColor3)})
			elseif gr then data=json.encode("json",{fill=rgb(c.BackgroundColor3),a=1-c.BackgroundTransparency,grad=gr})
			elseif c.BackgroundTransparency<1 then css..="background:"..col(c.BackgroundColor3,1-c.BackgroundTransparency)..";" end
			if st and st.ApplyStrokeMode==E.ApplyStrokeMode.Border then css..=("box-shadow:0 0 0 %.1fpx %s;"):format(st.Thickness,col(st.Color,1-st.Transparency)) end
			if isT then css..=("color:%s;opacity:%.2f;text-align:%s;"):format(col(c.TextColor3),1-c.TextTransparency,c.TextXAlignment.Name:lower())
				if st and st.ApplyStrokeMode~=E.ApplyStrokeMode.Border then css..=("-webkit-text-stroke:%.1fpx %s;"):format(st.Thickness*2,col(st.Color)) end
				if c.FontFace.Family:find("Merriweather") then css..="font-family:MW;" else print("ШРИФТ",name,c.Text,c.FontFace.Family) end end
			local scale=c:FindFirstChildOfClass("UIScale")
			if scale then local m=if c.Name=="Tome" then math.min(w/680,h/320) else scale.Scale
				if m>0 then cx,cy=cx+c.AnchorPoint.X*cw*(1-m),cy+c.AnchorPoint.Y*chh*(1-m) table.insert(out,("<div style='left:%.2fpx;top:%.2fpx;width:%.2fpx;height:%.2fpx;transform-origin:0 0;transform:scale(%.4f)'>"):format(cx,cy,cw,chh,m)) kids(c,0,0,cw,chh) table.insert(out,"</div>") end
				continue end
			table.insert(out,("<div class='%s' data-max='%d' data-p='%s' style='%s'>%s</div>"):format(isT and "t" or "",mx and mx.MaxTextSize or 0,data,css,isT and "<span>"..c.Text:gsub("<","&lt;"):gsub("\n","<br>").."</span>" or ""))
			kids(c,cx,cy,cw,chh,q)
		end
	end
	for _,s in (g and {{700,1425}} or {{740,320},{1280,680}}) do out={}; local k=if g then 1 else math.clamp(math.min(s[1]/960,s[2]/450),1,2.4)
		kids(g or gui.Root,0,0,s[1]/k,s[2]/k); fs.writeFile(("shots/%s-%d.html"):format(name,s[1]),("<body><div style='transform-origin:0 0;transform:scale(%.4f);width:%.1fpx;height:%.1fpx'>"):format(k,s[1]/k,s[2]/k)..table.concat(out).."</div></body>") end
end
'''+s[j:]
r('for _,c in d.Parent:GetChildren() do if c:IsA("TextLabel") then table.insert(L,c.Text) end end','for _,o in {d.Parent.Parent,d.Parent} do for _,c in o:GetChildren() do if c:IsA("TextLabel") then table.insert(L,c.Text) end end end',s.count('for _,c in d.Parent:GetChildren() do if c:IsA("TextLabel") then table.insert(L,c.Text) end end'))
r('"^Ловушка\\n(%d+)"','"^Ловушка (%d+)"',s.count('"^Ловушка\\n(%d+)"'))
r('print("4.",texts())','print("4.",texts()) local signs={} for _,m in W:FindFirstChild("Marks"):GetChildren() do local p=m.CFrame.Position table.insert(signs,("%d %d"):format(p.X,p.Z)) end print("знаки «!»:",table.concat(signs,", ")) assert(#signs==1 and signs[1]=="0 -64","нет знака над зелёным порталом")'); r('Здоровье %d+ → %d+','Здоровье %d+, станет %d+'); r('Connect = function(_, f) table.insert(l, f) end, Once','Connect = function(_, f) table.insert(l, f) return {Disconnect=function() local i=table.find(l,f) if i then table.remove(l,i) end end} end, Once'); r('"ход") wait_(8) print("остаток"','"ход") till(function() return id:GetAttribute("Left")<1 end,"удар") print("остаток"'); r('\nxpcall(function()','\nroblox.implementMethod("ProximityPrompt","InputHoldBegin",function(p) HELD=p end) roblox.implementMethod("ProximityPrompt","InputHoldEnd",function(p) HELD=nil end)\nfunction promptCheck(p) for _,kind in {"Touch","Keyboard","Gamepad"} do\n\tfor _,f in proxies.ProximityPromptService.PromptShown.l do task.spawn(f,p,roblox.Enum.ProximityPromptInputType[kind]) end wait_(2)\n\tlocal g=pg:FindFirstChild("Prompt") assert(g,"подсказка не показана") dump("prompt"..kind,g)\n\tlocal b=g:FindFirstChildOfClass("TextButton") sig(b,"InputBegan"):Fire({UserInputType=roblox.Enum.UserInputType.Touch,UserInputState=roblox.Enum.UserInputState.Begin}) assert(HELD==p,"подсказка не нажимается") sig(p,"PromptButtonHoldBegan"):Fire() sig(b,"InputEnded"):Fire({}) assert(HELD==nil) sig(p,"PromptButtonHoldEnded"):Fire() sig(p,"Triggered") sig(p,"PromptHidden"):Fire() wait_(3) assert(not pg:FindFirstChild("Prompt"),"подсказка не убралась") end print("подсказки в порядке") end\nxpcall(function()'); r('print("камера", camera','promptCheck(wild[1]) print("камера", camera'); r('^Музыка включена','^Музыка$'); r('Музыка выключена"),"не выкл','Без музыки"),"не выкл'); r('^Музыка выключена','^Без музыки')
r('local BOSS = process.args[1]=="boss" local STRONG = BOSS or','local BOSS = process.args[1]=="boss" local SCENE = process.args[1]=="scene" local STRONG = BOSS or SCENE or')
r('and not SHINE and not BOSS then sig(gates[2]','and not SHINE and not BOSS and not SCENE then sig(gates[2]')
r("if BOSS and s.Name=='Data' then","if SCENE and s.Name=='Creature' then local n text,n=text:gsub('return if entry.ready and entry.skinned then entry','if name:sub(1,2)==\"Fx\" then assert(Creature.data(name),name) local t={} for i,m in Creature.data(name).meshes do t[i]=Instance.new(\"MeshPart\") end return t end return if entry.ready and entry.skinned then entry') assert(n==1) end if BOSS and s.Name=='Data' then")
r('if AWAKE then store.player_1.coins=5400','if SCENE then PET=process.env.PET or "AshWolf" for _,d in game:GetDescendants() do if d.Name=="Data" and d:IsA("ModuleScript") then MOVES={} for name in d.Source:match("\\n\\t"..PET.." = (.-)\\n\\t}"):match("abilities = (.*)"):gmatch("{ name = %p([^%p]+)%p") do table.insert(MOVES,"^"..name:gsub("%p","%%%0")) end end end assert(#MOVES==6) store.player_1.pets[1].species=PET for _,x in store.player_1.pets do x.level=12 end end if AWAKE then store.player_1.coins=5400')
r('	if BOSS then\n','''	if SCENE then
		local L=game:GetService("Lighting") local function till(f,w,most) local t=os.clock() while not f() do task.wait(.005) if os.clock()-t>(most or 60)/SPEED then error("не дождались: "..w.." "..texts()) end end return (os.clock()-t)*SPEED end
		local foe=wild.MossBoar root.CFrame=foe.Parent.CFrame fire(foe) local shows=0
		for round=1,30 do
			till(function() return texts():find("Дальше") or click(MOVES[6]) or (function() for _,b in buttons() do if bound.Fight and (b.Text:find(MOVES[1]) or b.Text:find(MOVES[5])) then sig(b,"Activated"):Fire() return true end end end)() end,"ход")
			local t=os.clock() repeat task.wait(.005) until texts():find("Нажми, чтобы пропустить") or texts():find("Дальше") or os.clock()-t>3/SPEED
			if texts():find("Дальше") then break end
			if texts():find("Нажми, чтобы пропустить") then shows+=1 local light={L.Brightness,L.Ambient}
				wait_(1.4) assert(L.Brightness<1,"не стемнело") assert(not texts():find("Уйти"),"видны кнопки боя") dump("scene"..shows)
				if shows==2 then for _,b in gui:GetDescendants() do if b:IsA("TextButton") and b.Size==roblox.UDim2.fromScale(1,1) and b.ZIndex==50 then sig(b,"Activated"):Fire() end end end
				local left=till(function() return not texts():find("Нажми, чтобы пропустить") end,"конец сцены") print("сцена",shows,"шла ещё",left) assert(if shows==2 then left<.5 else left>1.5 and left<3.7,"длина сцены")
				wait_(.6) assert(L.Brightness>2,"свет не вернулся") assert(not texts():find("Нажми, чтобы пропустить"),"полосы остались") for _,d in L:GetChildren() do assert(not d:IsA("ColorCorrectionEffect") or d.Brightness>=0,"цвет не вернулся") end
			end
			if shows==2 then break end
		end
		print("показов",shows,PET) assert(shows>=1,"сцены не было") assert(shows==2,"пропуск не проверен")
	elseif BOSS then
''')
r('+1 return "AAAA" end)','+1 return if (...)=="Tome" then r else "AAAA" end)')
r(":gsub('root%.Position','root.CFrame.Position')",":gsub('root%.Position','root.CFrame.Position'):gsub('counter%.Position','counter.CFrame.Position')")
# книга-лавка прилетает и листается не сразу
r('assert(click("Магазин"),"нет магазина") wait_(.4)','assert(click("Магазин"),"нет магазина") wait_(4)')
r('assert(click("Магазин")) wait_(.3) NOINFO=true click("^Robux$") wait_(1)','NOINFO=true assert(click("Магазин")) wait_(4) click("^Robux$") wait_(3)')
r('click("Магазин") wait_(.3) click("^Robux$") wait_(.4)','click("Магазин") wait_(4) click("^Robux$") wait_(3)')
r('fire(triggers("Shop")[1]) wait_(.4)','fire(triggers("Shop")[1]) wait_(4)')
r('wait_(.5) dump("shop1")','wait_(4) dump("shop1")'); r('click("^Ауры$") wait_(.3)','click("^Ауры$") wait_(3)'); r('click("^Окрасы$") wait_(.4) click("^Морозный$")','click("^Окрасы$") wait_(3) click("^Морозный$")')
r('click("^Окрасы$") wait_(.4) dump("robux2")','click("^Окрасы$") wait_(3) dump("robux2")')
r('dump("shop4")','dump("shop4") do local n=0 while not gui:FindFirstChild("left",true) and n<300 do wait_(1) n+=1 end assert(n<300,"книга не оделась") wait_(1) dump("shop5") print("книга оделась открытой, ждали",n) end')
# съёмка книги: TOME=1 даёт обычную скорость, настоящие плавные переходы и снимок каждого кадра в shots/film
r('clock=function() return os.clock()*SPEED end','clock=function() return CLOCK+(os.clock()-SINCE)*SPEED end')
r('local I = roblox.Instance\n','local I = roblox.Instance\nCLOCK,SINCE=0,0 local function setSpeed(v) CLOCK+=(os.clock()-SINCE)*SPEED SINCE=os.clock() SPEED=v end\nTWEENS=nil function tweenAll(now) for n=#TWEENS,1,-1 do local w=TWEENS[n] local t=math.min((now-w.at)/math.max(w.info.Time,.001),1) if w.info.Repeat then t=(now-w.at)/w.info.Time%1 end local e=if w.info.Style=="Linear" then t else 1-(1-t)^2 pcall(function() for k,v in w.goal do local a=w.from[k] w.o[k]=if type(v)=="number" then a+(v-a)*e else a:Lerp(v,e) end end) if t==1 then table.remove(TWEENS,n) end end end\n')
r('return {Play=function() for k,v in g do o[k]=v end end}','return {Play=function() if TWEENS then local from={} for k in g do from[k]=o[k] end table.insert(TWEENS,{o=o,goal=g,from=from,at=CLOCK+(os.clock()-SINCE)*SPEED,info=i}) return end for k,v in g do o[k]=v end end}')
r('Create=function(_,o,_,g)','Create=function(_,o,i,g)')
r('env.TweenInfo={new=function(t) return {Time=t} end}','env.TweenInfo={new=function(t,s,_,n) return {Time=t,Style=s and s.Name,Repeat=n==-1} end}')
r('local BOSS = process.args[1]=="boss"','local TOME = process.args[1]=="tome" local BOSS = process.args[1]=="boss"')
r('local STRONG = BOSS or','local STRONG = BOSS or TOME or')
r('SCREEN=roblox.Vector2.new(740,320)','SCREEN=if process.args[1]=="tome" then roblox.Vector2.new(1280,680) else roblox.Vector2.new(740,320)')
r('return roblox.Vector3.new(260,190,20),true','return if process.args[1]=="tome" then roblox.Vector3.new(590,590,20) else roblox.Vector3.new(260,190,20),true')
r("local text=s.Source:gsub('screen%.AbsoluteSize'","local text=s.Source:gsub('Name = species,','Name = species .. (paint or \"\"),'):gsub('view%.AbsoluteSize','Vector2.new(120,150)'):gsub('screen%.AbsoluteSize'")
r('	if SCENE then\n',"""	if TOME then
		store.player_1.coins=5001 LASTP=nil for _,f in PR.l do task.spawn(f,player) end wait_(1) for _,f in PA.l do task.spawn(f,player) end wait_(12)
		local n,script=0,{{.5,function() fire(triggers("Shop")[1]) end},{2.7,"^Купить за 120"},{4.9,"^Ауры$"},{6.7,"^Купить за 500"},{8.9,"^Окрасы$"},{10.2,"^Багровый$"},{11,"^Купить за 1300"},{13.2,"^Robux$"},{14.8,"^Ловушки$"},{16,"^X$"},{17,nil}}
		TWEENS={} setSpeed(tonumber(process.env.SLOW or .2)) local start=CLOCK local function now() return CLOCK+(os.clock()-SINCE)*SPEED-start end
		for _,step in script do
			while n/30<step[1] do while now()<n/30 do task.wait(.002) end tweenAll(start+now()) dump(("film/%03d"):format(n)) n+=1 end
			if type(step[2])=="string" then assert(click(step[2]),"нет кнопки "..step[2].." "..texts()) elseif step[2] then step[2]() end
		end
		print("кадров",n,"опоздание",now()-n/30)
	elseif SCENE then
""")
open(p,'w').write(s)
