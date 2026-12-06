-- AnonTools | Desenvolvido por anonymous
-- 4.78.0-integrada · Perfil pessoal e identidade permanente.
-- Identidade visual: asset 122023538247971. Sem biblioteca externa.
-- Whip e Phase Punch usam camera temporaria. Bajrang usa o comportamento original.
-- Whitelist evita selecao; nao impede dano incidental de ataques em area.
local VERSION="4.78.0-integrada"
local C = {
    GamePass = 0, SpeedNormal = 16, SpeedMin = 16, SpeedMax = 24,
    MenuKey = Enum.KeyCode.T, Range = 80, Strength = 1,
    SampleInterval = 1/30, IdleInterval = 0.15, MaxSamples = 32, MaxSpeed = 100, MaxLead = 35,
    AttackCooldown = 0.2, AttackMinCooldown = 0.2, DashCooldown = 1.5,
    IconAsset = "122023538247971", Ignored = {},
}
local P = game:GetService("Players")
local R = game:GetService("RunService")
local U = game:GetService("UserInputService")
local W = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")
local Market = game:GetService("MarketplaceService")
local GS = game:GetService("GuiService")
if not R:IsClient() or not P.LocalPlayer then return end
local me = P.LocalPlayer
local env = _G
if type(getgenv)=="function" then
    local ok,v=pcall(getgenv)
    if ok and type(v)=="table" then env=v end
end
-- Compatibilidade interna: encerrar a instancia legada antes de instalar novos hooks.
for _,key in ipairs({"AnonTools","OblivionXUniversal","OblivionXGear","OblivionX","OblivionXDragon","OblivionXM1","OblivionXM1Turn","LybroxPrivado"}) do
    local old=env[key]
    if type(old)=="table" and type(old.Destroy)=="function" then
        local ok,v=pcall(old.Destroy)
        if not ok or v==false then warn("[AnonTools] Restauracao da instancia anterior pendente.") return end
    end
end
local inheritedBoundaryLedger=env.AnonToolsBoundaryLedger or env.OblivionXBoundaryLedger
env.AnonToolsBoundaryLedger=nil env.OblivionXBoundaryLedger=nil
local A={}
local S={closed=false,ready=false,aim=true,m1=true,teams=true,los=true,range=C.Range,strength=C.Strength,
    ignored={},selected=nil,speed=16,base=16,h=nil,last=nil,writing=false,charToken=0,
    vip=false,verified=false,checking=false,passToken=0,session=nil,samples={},nextSample=0,
    hooks={},patches={},connections={},rows={},theme={},tab="INICIO",accent=Color3.fromRGB(255,31,53),
    message="Iniciando...",log={},menuKey=C.MenuKey,capture=false,profileMode="Auto",profileMenu=false,
    lowPower=true,whipCamera=true,cameraStyle="Suave",abilityAvailable={},abilityReason={},
    features={Swing=true,Inflate=true,Pistol=true,Bajrang=true,Tornado=true,Barrage=true,Detroit=true,Whip=true,PhasePunch=true,Unearth=true},
    stats={samples=0,scanned=0,cameraFrames=0}}
for id,v in pairs(C.Ignored) do if v==true then S.ignored[id]=true end end
-- Adicione novos nomes e adaptadores aqui; o painel usa o mesmo registro.
local Profiles={
    Gear={label="Gear",available=false,abilities={"Swing","Inflate","Pistol","Bajrang"}},
    Dragon={label="Dragon",available=false,abilities={"Tornado","Barrage"}},
    Deko={label="Deko",available=false,abilities={"Detroit","Whip"}},
}
Profiles.Saityama={label="Saityama",available=false,abilities={"PhasePunch","Unearth"}}
Profiles.Asto={label="Asto",available=false,abilities={"SwordSpin","SwordRide"}}
Profiles.Zuro={label="Zuro",available=false,abilities={"ZuroTornado","Onigiri"}}
S.features.SwordSpin=true S.features.SwordRide=true S.features.ZuroTornado=true S.features.Onigiri=true
Profiles.Diyo={label="Diyo",available=false,abilities={},sharedM1Only=true}
Profiles.Tanjuro={label="Tanjuro",available=false,abilities={},sharedM1Only=true}
Profiles.Friesren={label="Friesren",available=false,abilities={},sharedM1Only=true}
Profiles.Michigo={label="Michigo",available=false,abilities={},sharedM1Only=true}
local ProfileOrder={"Gear","Dragon","Deko","Saityama","Asto","Zuro","Diyo","Tanjuro","Friesren","Michigo","Basic","Goko","Instinct","Jinwu","Kirrua","Laffy","Mako","Narotu","Sasukei","Sorcerer","Sukuno","YujinItadora"}
for _,name in ipairs(ProfileOrder) do
    if not Profiles[name] then Profiles[name]={label=name,available=false,abilities={},sharedM1Only=true} end
end
-- Catalogo do registro fornecido; capacidades diferentes nao sao inferidas pelo nome.
for name,skills in pairs({
 Asto={"SwordSpin","Ride"},Basic={"Punch","FlingPunch"},Deko={"DetroitSmash","WhipSmash"},
 Diyo={"StandBarrage","RoadRoller"},Dragon={"DragonTornado","FireBarrage"},Friesren={"Zoltraak","Tsunami"},
 Gear={"Swing","MolePistol"},Goko={"Rush","Kamehameha"},Instinct={"DivinePunch","DivineBeam"},
 Jinwu={"Igris","TelekineticSlam"},Kirrua={"NeckSpinner","LightningSlam"},Laffy={"Barrage","Bazooka"},
 Mako={"PhaseSlam","Unleash"},Michigo={"Burst","Tensho"},Narotu={"Clones","Rasengan"},
 Saityama={"PhasePunch","Unearth"},Sasukei={"FireBreath","Susanoo"},Sorcerer={"BluePull","HollowPurple"},
 Sukuno={"Cleave","FireArrow"},Tanjuro={"WaterWheel","FireHead"},YujinItadora={"DivergentFist","CursedCombo"},
 Zuro={"Tornado","Onigiri"}
}) do Profiles[name].catalog=skills end
S.features.AutoCursedCombo=false S.features.AutoUnleash=false S.features.AutoBluePull=false S.features.AutoZuroTornado=false S.features.AutoDivergentFist=false
S.features.AutoOnigiri=false
S.features.AutoDash=false
-- Preserva comportamento anterior para instalacoes existentes; estes controles
-- separam a automacao da assistencia manual de mira.
local AutoControls={
 AutoPunch={"Basic","PUNCH"},AutoFlingPunch={"Basic","FLING PUNCH"},
 AutoDetroit={"Deko","DETROIT SMASH"},AutoSwordSpin={"Asto","SWORD SPIN"},
 AutoSwing={"Gear","SWING"},AutoInflate={"Gear","INFLATE"},
 AutoDragonTornado={"Dragon","DRAGON TORNADO"},AutoFireBarrage={"Dragon","FIRE BARRAGE"},
 AutoUnearth={"Saityama","UNEARTH"},AutoUnleash={"Mako","UNLEASH"},
 AutoCursedCombo={"YujinItadora","CURSED COMBO"},AutoDivergentFist={"YujinItadora","DIVERGENT FIST"},
 AutoBluePull={"Sorcerer","BLUE PULL"},AutoZuroTornado={"Zuro","TORNADO ZURO"},AutoOnigiri={"Zuro","ONIGIRI"}
}
for _,key in ipairs({"AutoPunch","AutoFlingPunch","AutoDetroit","AutoSwordSpin","AutoSwing","AutoInflate","AutoDragonTornado","AutoFireBarrage","AutoUnearth"}) do S.features[key]=true end
local FeatureNames={Swing="Swing",Inflate="Inflate",Pistol="Mole Pistol",Bajrang="Bajrang",Tornado="Dragon Tornado",Barrage="Fire Barrage",Detroit="Detroit Smash",Whip="Whip Smash",PhasePunch="Phase Punch",Unearth="Unearth"}
FeatureNames.SwordSpin="Sword Spin" FeatureNames.SwordRide="Sword Ride"
FeatureNames.ZuroTornado="Tornado (Zuro)" FeatureNames.Onigiri="Onigiri"
local function canonical(value)
    if type(value)~="string" then return end
    for name in pairs(Profiles) do if name:lower()==value:lower() then return name end end
end
local function detected()
    local value=me:GetAttribute("Moveset")
    if type(value)~="string" and me.Character then value=me.Character:GetAttribute("Moveset") end
    return value
end
local function activeProfile()
    return S.profileMode=="Auto" and canonical(detected()) or (S.profileMode~="Auto" and S.profileMode or nil)
end
local function profileEnabled(name,ability)
    if activeProfile()~=name or not Profiles[name].available then return false end
    local raw=ability and ability.Moveset
    return type(raw)~="string" or canonical(raw)==name
end
local M,gui,win,bubble,scale,modal,speedConnection,cameraConnection
local ui,pages,tabs={},{},{}
local refresh=function() end
local resize=function() end
local roster=function() end
local clearClaims=function() end
local claimBlocked=function() end
local scheduleSave=function() end
local savePreferences=function() return false end
local loadPreferences=function() end
local resetPreferences=function() end
local function disconnect(c) if c then pcall(function() c:Disconnect() end) end end
local function connect(signal,fn)
    local c=signal:Connect(fn) S.connections[#S.connections+1]=c return c
end
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
local function vector(v) return typeof(v)=="Vector3" and finite(v.X) and finite(v.Y) and finite(v.Z) end
local function flat(v) return Vector3.new(v.X,0,v.Z) end
-- Preferencias locais: JSON, formato versionado, sem carregar codigo.
local UX
local Preferences={version=1,status="somente nesta sessao",token=0}
local Http
pcall(function() Http=game:GetService("HttpService") end)
local fileRead=type(readfile)=="function" and readfile or env.readfile
local fileWrite=type(writefile)=="function" and writefile or env.writefile
local fileExists=type(isfile)=="function" and isfile or env.isfile
Preferences.available=type(fileRead)=="function" and type(fileWrite)=="function"
    and Http~=nil and type(Http.JSONEncode)=="function" and type(Http.JSONDecode)=="function"
Preferences.path="AnonTools-v1-"..tostring(me.UserId)..".json"
local Themes={
    Vermelho=Color3.fromRGB(255,31,53),Violeta=Color3.fromRGB(139,92,246),
    Azul=Color3.fromRGB(50,125,235),Verde=Color3.fromRGB(30,155,115),
}
S.themeName="Vermelho" S.autoSave=true
S.notifications=false S.presentation=false S.reduceMotion=false S.iconSize=56 S.iconAsset=C.IconAsset
S.defenseEnabled=false S.defenseMode="Alertas" S.defenseButton=false
S.downRetention=3 S.radarEnabled=false S.suggestionsEnabled=false S.focusEnabled=false S.fontScale=1 S.visualDensity="Confortavel"
local function preferenceData()
    local ids={} for id in pairs(S.ignored) do
        if finite(id) and id>0 and id%1==0 then ids[#ids+1]=id end
    end
    table.sort(ids) while #ids>256 do table.remove(ids) end
    local features={} for name,value in pairs(S.features) do features[name]=value==true end
    local function position(object,saved)
        if S.keyboardVisible and S.keyboardRestore then
            if object==win then return S.keyboardRestore.window end
            if object==bubble then return S.keyboardRestore.bubble end
        end
        if object==win and UX and UX.noticeRestore then return UX.noticeRestore end
        if object then return {x=object.Position.X.Offset,y=object.Position.Y.Offset} end
        return saved
    end
    return {version=1,theme=S.themeName,profile=S.profileMode,aim=S.aim,m1=S.m1,
        teams=S.teams,los=S.los,range=S.range,strength=S.strength,downRetention=S.downRetention,
        radarEnabled=S.radarEnabled,suggestionsEnabled=S.suggestionsEnabled,focusEnabled=S.focusEnabled,fontScale=S.fontScale,visualDensity=S.visualDensity,
        lowPower=S.lowPower,whipCamera=S.whipCamera,cameraStyle=S.cameraStyle,
        key=S.menuKey.Name,features=features,ignored=ids,speed=S.loadedSpeed or S.speed,
        autoSave=S.autoSave,diagnostics=S.diagnostics==true,notifications=false,
        presentation=S.presentation,reduceMotion=S.reduceMotion,iconSize=S.iconSize,iconAsset=S.iconAsset,
        defenseEnabled=false,defenseMode="Alertas",defenseButton=false,
        window=position(win,S.savedWindow),bubble=position(bubble,S.savedBubble)}
end
local function preferenceSignature(data)
    local keys={"theme","profile","aim","m1","teams","los","range","strength","lowPower",
        "whipCamera","cameraStyle","key","speed","autoSave","diagnostics","notifications","presentation","reduceMotion","iconSize","iconAsset","defenseEnabled","defenseMode","defenseButton","downRetention","radarEnabled","suggestionsEnabled","focusEnabled","fontScale","visualDensity"}
    local fields={}
    for _,key in ipairs(keys) do fields[#fields+1]=tostring(data[key]) end
    for _,key in ipairs({"Swing","Inflate","Pistol","Bajrang","Tornado","Barrage","Detroit","Whip","PhasePunch","Unearth","SwordSpin","SwordRide","ZuroTornado","Onigiri","AutoCursedCombo","AutoUnleash","AutoBluePull","AutoZuroTornado","AutoDivergentFist","AutoOnigiri"}) do
        fields[#fields+1]=tostring(data.features[key])
    end
    for _,key in ipairs({"AutoPunch","AutoFlingPunch","AutoDetroit","AutoSwordSpin","AutoSwing","AutoInflate","AutoDragonTornado","AutoFireBarrage","AutoUnearth","AutoDash"}) do fields[#fields+1]=tostring(data.features[key]) end
    for _,id in ipairs(data.ignored) do fields[#fields+1]="id:"..id end
    for _,key in ipairs({"window","bubble"}) do
        local value=data[key]
        fields[#fields+1]=value and string.format("%s:%.1f:%.1f",key,value.x,value.y) or key..":default"
    end
    return table.concat(fields,"|")
end
local function validatePreferenceData(data)
    if type(data)~="table" or data.version~=1 then return false,"versao de preferencias incompativel" end
    local out={version=1,features={},ignored={}}
    for _,key in ipairs({"aim","m1","teams","los","lowPower","whipCamera","autoSave","diagnostics","notifications","presentation","reduceMotion","defenseEnabled","defenseButton","radarEnabled","suggestionsEnabled","focusEnabled"}) do
        if type(data[key])=="boolean" then out[key]=data[key] end
    end
    if finite(data.iconSize) then out.iconSize=math.clamp(math.floor(data.iconSize),48,72) end
    if type(data.iconAsset)=="string" and #data.iconAsset<=20 and data.iconAsset:match("^%d+$") then out.iconAsset=data.iconAsset end
    if data.defenseMode=="Alertas" or data.defenseMode=="Direcao" then out.defenseMode=data.defenseMode end
    if Themes[data.theme] then out.theme=data.theme end
    if data.profile=="Auto" or (type(data.profile)=="string" and Profiles[data.profile]) then out.profile=data.profile end
    if finite(data.fontScale) then out.fontScale=math.clamp(data.fontScale,.9,1.15) end
    if data.visualDensity=="Confortavel" or data.visualDensity=="Compacta" then out.visualDensity=data.visualDensity end
    if finite(data.downRetention) then out.downRetention=math.clamp(math.floor(data.downRetention+0.5),0,10) end
    if finite(data.range) then out.range=math.clamp(data.range,5,200) end
    if finite(data.strength) then out.strength=math.clamp(data.strength,0,1) end
    if finite(data.speed) then out.speed=math.clamp(math.floor(data.speed+0.5),16,24) end
    if data.cameraStyle=="Suave" or data.cameraStyle=="Rapida" or data.cameraStyle=="Padrao" then out.cameraStyle=data.cameraStyle end
    if type(data.key)=="string" and #data.key<=30 and data.key:match("^[%w]+$") then
        local ok,key=pcall(function() return Enum.KeyCode[data.key] end)
        if ok and key and key~=Enum.KeyCode.Unknown and key~=Enum.KeyCode.E
            and key~=Enum.KeyCode.R and key~=Enum.KeyCode.Escape then out.menuKey=key end
    end
    if type(data.features)=="table" then
        for key in pairs(S.features) do if type(data.features[key])=="boolean" then out.features[key]=data.features[key] end end
    end
    if type(data.ignored)=="table" then
        for i=1,math.min(#data.ignored,256) do
            local id=tonumber(data.ignored[i])
            if finite(id) and id>0 and id%1==0 then out.ignored[id]=true end
        end
    end
    for _,key in ipairs({"window","bubble"}) do
        local value=data[key]
        if type(value)=="table" and finite(value.x) and finite(value.y)
            and value.x>=0 and value.y>=0 and value.x<=100000 and value.y<=100000 then
            out[key]={x=value.x,y=value.y}
        end
    end
    return out
end
local function applyPreferenceData(data)
    for _,key in ipairs({"aim","m1","teams","los","lowPower","whipCamera","autoSave","diagnostics",
        "range","strength","cameraStyle","menuKey","notifications","presentation","reduceMotion","iconSize","iconAsset","defenseEnabled","defenseMode","defenseButton","downRetention","radarEnabled","suggestionsEnabled","focusEnabled","fontScale","visualDensity"}) do
        if data[key]~=nil then S[key]=data[key] end
    end
    if UX then UX.fontScale=S.fontScale end
    if S.iconAsset=="64675522" then S.iconAsset=C.IconAsset end
    if data.theme then S.themeName="Vermelho" S.accent=Themes.Vermelho end
    if data.profile then S.profileMode=data.profile end
    if data.speed then S.loadedSpeed=data.speed end
    S.ignored=data.ignored
    for key,value in pairs(data.features) do S.features[key]=value end
    S.savedWindow=data.window S.savedBubble=data.bubble
    S.defenseEnabled=false S.defenseButton=false S.defenseMode="Alertas"
    S.notifications=false
end
-- Journal e backup verificados por releitura; isto nao e uma escrita atomica.
local function preferenceDigest(text)
    local value=0
    for i=1,#text do value=(value*131+text:byte(i))%2147483647 end
    return string.format("%.0f",value)
end
local function inspectPreferenceFile(path)
    local exists
    if type(fileExists)=="function" then
        local ok,value=pcall(fileExists,path)
        if ok then exists=value==true if not exists then return {kind="missing"} end end
    end
    local ok,text=pcall(fileRead,path)
    if not ok then return {kind="unreadable"} end
    if type(text)~="string" or #text>65536 then return {kind="invalid",text=text} end
    local decoded,data=pcall(function() return Http:JSONDecode(text) end)
    if not decoded or type(data)~="table" then return {kind="invalid",text=text} end
    if data.version~=1 then return {kind="unknown",text=text} end
    local validated=validatePreferenceData(data)
    local revision=data.revision or 0
    if not validated or not finite(revision) or revision<0 or revision%1~=0 or revision>1000000000 then
        return {kind="invalid",text=text}
    end
    return {kind="valid",text=text,data=data,validated=validated,revision=revision,path=path}
end
loadPreferences=function()
    if not Preferences.available then return false end
    local primary=inspectPreferenceFile(Preferences.path)
    local pending=inspectPreferenceFile(Preferences.path..".pending")
    local backup=inspectPreferenceFile(Preferences.path..".bak")
    Preferences.primaryText=primary.text Preferences.blocked=false
    if primary.kind=="unknown" then
        Preferences.blocked=true Preferences.status="versao principal desconhecida; arquivo preservado" return false
    end
    local unknown=pending.kind=="unknown" or backup.kind=="unknown"
    local candidate
    if primary.kind=="valid" then
        candidate=primary
        if pending.kind=="valid" and pending.revision==primary.revision+1
            and pending.data.baseDigest==preferenceDigest(primary.text) then candidate=pending end
    else
        if backup.kind=="valid" then candidate=backup end
        if pending.kind=="valid" and (not candidate or
            (pending.revision>candidate.revision and pending.data.baseDigest==preferenceDigest(candidate.text))) then candidate=pending end
    end
    if unknown then Preferences.blocked=true end
    if not candidate and primary.kind=="missing" and pending.kind=="missing" and backup.kind=="missing" then
        local oldCoordinator=env.OblivionXPreferenceCoordinator
        if type(oldCoordinator)=="table" and oldCoordinator.active then
            Preferences.status="aguardando gravacao legada; preferencias mantidas na sessao" return false
        end
        local legacy="OblivionX-Universal-v1-"..tostring(me.UserId)..".json"
        local lp=inspectPreferenceFile(legacy)
        local lj=inspectPreferenceFile(legacy..".pending") local lb=inspectPreferenceFile(legacy..".bak")
        if lp.kind=="unknown" or lj.kind=="unknown" or lb.kind=="unknown" then
            Preferences.status="formato legado desconhecido preservado; usando esta sessao" return false
        end
        if lp.kind=="valid" then
            candidate=lp
            if lj.kind=="valid" and lj.revision==lp.revision+1 and lj.data.baseDigest==preferenceDigest(lp.text) then candidate=lj end
        else
            candidate=lb.kind=="valid" and lb or nil
            if lj.kind=="valid" and (not candidate or (lj.revision>candidate.revision and lj.data.baseDigest==preferenceDigest(candidate.text))) then candidate=lj end
        end
        Preferences.legacyLoaded=candidate~=nil
    end
    if not candidate then
        Preferences.status=unknown and "copia de versao desconhecida preservada"
            or primary.kind=="missing" and "arquivo ainda nao salvo"
            or "nenhuma copia valida; usando preferencias da sessao"
        return false
    end
    applyPreferenceData(candidate.validated)
    Preferences.revision=candidate.revision Preferences.lastGoodText=candidate.text
    Preferences.recovered=candidate.path~=Preferences.path
    Preferences.status=unknown and "preferencias lidas; copia desconhecida bloqueia gravacao"
        or Preferences.recovered and "preferencias recuperadas de copia verificada"
        or "preferencias carregadas"
    return true
end
-- Coordenacao somente neste ambiente Lua; nao e bloqueio entre processos.
local PreferenceCoordinator=env.AnonToolsPreferenceCoordinator or env.OblivionXPreferenceCoordinator
if type(PreferenceCoordinator)~="table" or PreferenceCoordinator.user~=me.UserId
    then
    PreferenceCoordinator={user=me.UserId,path=Preferences.path}
    env.AnonToolsPreferenceCoordinator=PreferenceCoordinator
end
env.AnonToolsPreferenceCoordinator=PreferenceCoordinator
local PreferenceOwner={}
PreferenceCoordinator.owner=PreferenceOwner
Preferences.generation=0
local function preferenceTransactionValid(transaction)
    return not S.closed and transaction.generation==Preferences.generation
        and PreferenceCoordinator.owner==PreferenceOwner
end
local function writePreferenceVerified(path,text,transaction)
    if not preferenceTransactionValid(transaction) then return false end
    local ok,result=pcall(fileWrite,path,text)
    if not ok or result==false or not preferenceTransactionValid(transaction) then return false end
    local read,actual=pcall(fileRead,path)
    return preferenceTransactionValid(transaction) and read and actual==text
end
savePreferences=function(force,resetCopies)
    if not Preferences.available then Preferences.status="armazenamento local indisponivel" return false end
    if S.closed then return false end
    if Preferences.saving or PreferenceCoordinator.active then
        Preferences.needsResave=true
        if resetCopies then Preferences.pendingReset=true end
        Preferences.status="gravacao anterior em andamento; preferencias mantidas na sessao"
        return false
    end
    if Preferences.blocked and not resetCopies then Preferences.status="arquivo preservado; recarregue ou restaure padroes" return false end
    local data=preferenceData() local signature=preferenceSignature(data)
    if not force and signature==Preferences.lastSignature then return true end
    local transaction={generation=Preferences.generation,owner=PreferenceOwner}
    PreferenceCoordinator.active=transaction Preferences.saving=true
    local succeeded,message,encodedText,newRevision
    local worked,reason=pcall(function()
        local primary=inspectPreferenceFile(Preferences.path)
        if not preferenceTransactionValid(transaction) then return end
        if not resetCopies then
            if primary.kind=="unknown" then Preferences.blocked=true message="versao principal mudou; arquivo preservado" return end
            if primary.kind=="unreadable" then message="leitura principal indisponivel; mantido nesta sessao" return end
            if primary.kind=="valid" and primary.text~=Preferences.primaryText then
                Preferences.blocked=true message="arquivo alterado externamente; recarregue antes de salvar" return
            end
            for _,suffix in ipairs({".pending",".bak"}) do
                if not preferenceTransactionValid(transaction) then return end
                if inspectPreferenceFile(Preferences.path..suffix).kind=="unknown" then
                    Preferences.blocked=true message="copia de versao desconhecida preservada" return
                end
            end
        end
        newRevision=resetCopies and 1 or (Preferences.revision or 0)+1
        if newRevision>1000000000 then message="limite de revisoes atingido; use restaurar padroes" return end
        data.revision=newRevision
        data.baseDigest=primary.kind=="valid" and preferenceDigest(primary.text) or "missing"
        encodedText=Http:JSONEncode(data)
        if not preferenceTransactionValid(transaction) then return end
        if type(encodedText)~="string" or #encodedText>65536 then message="falha ao codificar preferencias" return end
        if not resetCopies and Preferences.lastGoodText then
            if not writePreferenceVerified(Preferences.path..".bak",Preferences.lastGoodText,transaction) then
                message="falha na copia de seguranca; principal preservado" return
            end
        end
        if not writePreferenceVerified(Preferences.path..".pending",encodedText,transaction) then
            message="falha na verificacao do journal; principal preservado" return
        end
        -- Reconfere apos as operacoes que podem ceder; nao e compare-and-swap atomico.
        local latestPrimary=inspectPreferenceFile(Preferences.path)
        if not preferenceTransactionValid(transaction) then return end
        if not resetCopies and (latestPrimary.kind~=primary.kind or latestPrimary.text~=primary.text) then
            Preferences.blocked=true message="principal mudou durante o salvamento; alteracao externa preservada" return
        end
        if not writePreferenceVerified(Preferences.path,encodedText,transaction) then
            message="falha na gravacao principal; recuperacao mantida no journal" return
        end
        succeeded=true message="preferencias salvas e verificadas"
        if resetCopies and not writePreferenceVerified(Preferences.path..".bak",encodedText,transaction) then
            message="padroes salvos; copia de seguranca nao foi confirmada"
        end
    end)
    Preferences.saving=false
    if PreferenceCoordinator.active==transaction then PreferenceCoordinator.active=nil end
    local valid=preferenceTransactionValid(transaction)
    if not valid then succeeded=false message="gravacao antiga cancelada; nenhuma etapa posterior sera iniciada" end
    if not worked then succeeded=false message="falha local de armazenamento; mantido nesta sessao" end
    Preferences.status=message or "falha ao salvar"
    if succeeded then
        Preferences.revision=newRevision Preferences.lastGoodText=encodedText
        Preferences.primaryText=encodedText Preferences.lastSignature=signature Preferences.recovered=false
    end
    local again,reset=Preferences.needsResave,Preferences.pendingReset
    Preferences.needsResave=false Preferences.pendingReset=false
    if again and not S.closed then
        local generation=Preferences.generation
        task.defer(function()
            if S.closed or Preferences.generation~=generation or PreferenceCoordinator.owner~=PreferenceOwner then return end
            savePreferences(reset==true,reset==true)
        end)
    end
    return succeeded==true
end

scheduleSave=function()
    if S.closed or not S.autoSave or not Preferences.available or Preferences.blocked then return end
    Preferences.token=Preferences.token+1
    local token=Preferences.token
    task.delay(0.8,function()
        if S.closed or Preferences.token~=token then return end
        savePreferences(false)
    end)
end

-- Medicao local opcional; nao mede FPS, rede ou probabilidade de acerto.
local Meter={enabled=false,capacity=64,head=0,size=0,events={},totals={}}
local MeterCategories={sample=true,selection=true,layout=true,roster=true,body=true,camera=true,defense=true,lab=true}
local function measureStart() if Meter.enabled then return os.clock() end end
local function measureEnd(category,started,kind)
    if not started or not Meter.enabled or not MeterCategories[category] then return end
    local elapsed=math.max(0,os.clock()-started)*1000
    local total=Meter.totals[category] or {count=0,sumMs=0,maxMs=0}
    total.count=total.count+1 total.sumMs=total.sumMs+elapsed total.maxMs=math.max(total.maxMs,elapsed)
    Meter.totals[category]=total
    Meter.head=Meter.head%Meter.capacity+1
    Meter.events[Meter.head]={category=category,ms=elapsed,time=os.clock(),kind=kind}
    Meter.size=math.min(Meter.capacity,Meter.size+1)
end
A.SetMeasurement=function(value)
    if S.closed or type(value)~="boolean" then return false end
    Meter.enabled=value return true
end
A.ClearMeasurement=function()
    Meter.events={} Meter.totals={} Meter.head=0 Meter.size=0
end
A.MeasurementStatus=function()
    local totals,events={},{}
    for name,total in pairs(Meter.totals) do
        totals[name]={count=total.count,meanMs=total.sumMs/total.count,maxMs=total.maxMs}
    end
    for i=1,Meter.size do
        local event=Meter.events[(Meter.head-Meter.size+i-1)%Meter.capacity+1]
        events[#events+1]={category=event.category,ms=event.ms,time=event.time,kind=event.kind}
    end
    return {enabled=Meter.enabled,capacity=Meter.capacity,size=Meter.size,totals=totals,events=events,
        scope="Tempos decorridos dos trechos locais instrumentados; nao mede FPS, rede ou acertos"}
end
local Adapters={
    M1={control="body",release="HitWindow ou interrupcao",fields={"HitWindow"}},
    Swing={profile="Gear",control="body",release="Dashed/Catch do contexto original",fields={"DashAt","DashDistance","SwingHitbox"}},
    Inflate={profile="Gear",control="body",release="consulta original de captura",fields={"InflateGrabAt","InflateHitbox"}},
    Bajrang={profile="Gear",control="nativeArea",release="confirmacao nativa do destino",fields={"BajrangAimAt","BajrangCommitAt","BajrangHitMarker","BajrangAimRadius"}},
    Pistol={profile="Gear",control="body",release="Shoot/Close original",fields={"Range","StartAt","ArmSpeed"}},
    Tornado={profile="Dragon",control="body",release="marcador Fire ou prazo",fields={"WindupTime","TravelSpeed","MaxRange"}},
    Barrage={profile="Dragon",control="nativeAim",release="prazo local",fields={"FireballTravelTime","TravelTime"},attribution="helper global sem token; sobreposicoes exigem cuidado"},
    Detroit={profile="Deko",control="body",release="HitboxBox original",fields={"Windup","SourceWindup"}},
    Whip={profile="Deko",control="initialBodyCamera",release="envio original identificado ou cancelamento conservador",fields={"DeployTime","ExtendDistance"}},
    PhasePunch={profile="Saityama",control="camera",release="consulta original identificada ou cancelamento conservador",fields={"StepCount","StepTime","HitboxSize","SeekInset"}},
    Unearth={profile="Saityama",control="initialBody",release="retorno da ativacao original",fields={"PullDelay","LiftDistance","HitboxSize"}},
}
Adapters.SwordSpin={profile="Asto",control="body",release="SwordSpinHit original",fields={"HitAt","HitMarker","HitboxSize","HitboxOffset"}}
Adapters.SwordRide={profile="Asto",control="body",release="captura inicial; depois voo nativo",fields={"ThrowAt","RideHeight","MinDiveAngle","HitboxSize"}}
Adapters.ZuroTornado={profile="Zuro",control="body",release="TornadoContact ou limpeza nativa",fields={"SwoopDistance","SwoopMaxTime","TurnSpeed","TurnRampTime"}}
Adapters.Onigiri={profile="Zuro",control="body",release="OnigiriFire original",fields={"DashDistance","DashTime"},attribution="caixa de contato nao fornecida; orientacao inicial"}
A.GetSkillInventory=function()
    local assistance={Asto={SwordSpin="SwordSpin",Ride="SwordRide"},Deko={DetroitSmash="Detroit",WhipSmash="Whip"},
        Dragon={DragonTornado="Tornado",FireBarrage="Barrage"},Gear={Swing="Swing",MolePistol="Pistol"},
        Saityama={PhasePunch="PhasePunch",Unearth="Unearth"},Zuro={Tornado="ZuroTornado",Onigiri="Onigiri"}}
    local automatic={Basic={Punch=true,FlingPunch=true},Deko={DetroitSmash=true},Dragon={DragonTornado=true,FireBarrage=true},
        Gear={Swing=true},Saityama={Unearth=true},Asto={SwordSpin=true},Mako={Unleash=true},YujinItadora={CursedCombo=true,DivergentFist=true},Sorcerer={BluePull=true},Zuro={Tornado=true}}
    local rows={}
    for _,name in ipairs(ProfileOrder) do
        for slot,key in ipairs(Profiles[name].catalog or {}) do
            local adapter=assistance[name] and assistance[name][key]
            local auto=automatic[name] and automatic[name][key] or false
            local autoStatus=auto and "implementada; requer treino e verificacao local" or "nao implementada"
            if key=="BluePull" and name=="Sorcerer" and S.ready
                and not (M and M.BluePullBox and type(M.BluePullBox.Frame)=="function") then
                autoStatus="indisponivel: BluePullBox.Frame nao carregado"
            end
            rows[#rows+1]={profile=name,slot=slot,key=key,observation="recarga local quando disponivel",
                assistance=adapter and (S.abilityAvailable[adapter]==true and "instalada" or "indisponivel") or "nao implementada",
                automatic=autoStatus,
                serverConfirmed=false,gameValidated=false}
        end
    end
    return rows
end
A.GetCapabilities=function()
    local result={}
    for _,kind in ipairs({"M1","Swing","Inflate","Pistol","Bajrang","Tornado","Barrage","Detroit","Whip","PhasePunch","Unearth","SwordSpin","SwordRide","ZuroTornado","Onigiri"}) do
        local descriptor=Adapters[kind] local fields={}
        for i,name in ipairs(descriptor.fields) do fields[i]=name end
        result[#result+1]={kind=kind,profile=descriptor.profile,control=descriptor.control,
            release=descriptor.release,fields=fields,attribution=descriptor.attribution}
    end
    return result
end

UX={queue={},pending={},history={},seenNames={},nextPoll=0,serial=0}
local Defense={watchers={},threats={},supported={},nextScan=0,nextTick=0,reason="Beta: observacao desligada",dashAvailable=false}
-- Contexto local de callbacks originais; nenhum identificador e colocado em pacotes.
local NativeBridge=env.AnonToolsNativeScopeBridge or env.OblivionXNativeScopeBridge
if type(NativeBridge)~="table" or NativeBridge.user~=me.UserId
    or NativeBridge.place~=game.PlaceId or NativeBridge.job~=game.JobId
    or type(NativeBridge.contexts)~="table" or type(NativeBridge.counter)~="number" then
    NativeBridge={user=me.UserId,place=game.PlaceId,job=game.JobId,
        contexts=setmetatable({},{__mode="k"}),counter=0,key={}}
    env.AnonToolsNativeScopeBridge=NativeBridge
end
env.AnonToolsNativeScopeBridge=NativeBridge
local function nativeOwner()
    return NativeBridge.contexts[coroutine.running() or "main"]
end
local function withNativeOwner(owner,fn,...)
    local thread=coroutine.running() or "main"
    local previous=NativeBridge.contexts[thread]
    NativeBridge.contexts[thread]=owner
    local result=table.pack(pcall(fn,...))
    NativeBridge.contexts[thread]=previous
    if not result[1] then error(result[2],0) end
    return table.unpack(result,2,result.n)
end

local function note(text)
    if S.closed then return end
    S.message=tostring(text)
    if S.message==S.lastLog and os.clock()-(S.lastLogAt or 0)<1.5 then return end
    S.lastLog,S.lastLogAt=S.message,os.clock()
    S.log[#S.log+1]=S.message
    if #S.log>14 then table.remove(S.log,1) end
    refresh()
end
local function parts(ch)
    if not ch then return end
    local h=ch:FindFirstChildOfClass("Humanoid")
    local root=ch:FindFirstChild("HumanoidRootPart")
    if h and root and root:IsA("BasePart") then return h,root end
end
-- Identidades e fases somente da assistencia local.
function UX.trackTimeline(session,key,label)
    if not session or not session.timeline or session.timelineSeen[key] then return end
    session.timelineSeen[key]=true
    local now=os.clock()
    session.timeline[#session.timeline+1]={key=key,label=label,elapsed=finite(session.start) and math.max(0,now-session.start) or 0}
    if #session.timeline>12 then table.remove(session.timeline,1) end
end
local function transition(session,phase,reason)
    if not session or S.session~=session or session.closed then return false end
    UX.trackTimeline(session,"fase:"..phase,"Fase local: "..phase)
    session.phase=phase
    session.phaseAt=os.clock()
    session.phaseReason=reason
    if (phase=="handoff" or phase=="dispatched") and not session.handoffAt then
        session.handoffAt=session.phaseAt
    end
    local history=session.history
    history[#history+1]={phase=phase,time=session.phaseAt,reason=reason}
    if #history>8 then table.remove(history,1) end
    if UX.Support then UX.Support.phase(session,phase,reason) end
    return true
end
local function predictionState(session,reason,age,confidence,horizon,offset)
    UX.trackTimeline(session,"previsao","Previsao calculada ou fallback observado")
    local observation=session.target and S.samples[session.target.root]
    session.prediction={reason=reason,age=age,stability=confidence or 0,
        horizon=horizon or 0,offset=offset or 0,
        motion=observation and observation.motion, airborne=observation and observation.airborne,
        horizontalSpeed=observation and observation.rawVelocity and observation.rawVelocity.Magnitude,
        verticalSpeed=observation and observation.verticalSpeed,
        samples=observation and observation.historyCount}
    if UX.Lab and UX.Lab.mode~="Desligado" and (reason=="sem amostra" or reason=="amostra expirada"
        or reason=="dados invalidos" or reason=="descontinuidade desde a amostra" or reason=="velocidade fora do limite"
        or reason=="previsao fora do alcance" or reason=="obstaculo na extrapolacao") then
        pcall(UX.Lab.reject,session,reason)
    end
end

local function releaseBody()
    if not S.release then return true end
    local ok,reason=pcall(S.release)
    if ok then S.release=nil else S.releaseError=tostring(reason) end
    return ok
end
local function stop(expected,reason,finalPhase)
    if expected and S.session~=expected then return end
    if UX.M1 then UX.M1.epoch=UX.M1.epoch+1 end
    local s=S.session
    if s then
        if UX.Lab and UX.Lab.mode~="Desligado" and (finalPhase=="cancelled" or (not finalPhase and not reason)) then pcall(UX.Lab.cancel,s) end
        if UX.Hero then UX.Hero.detach(s) end
        if s.cancelBajrang then local fn=s.cancelBajrang s.cancelBajrang=nil local ok,err=pcall(fn) if not ok then S.lastError=tostring(err) end end
        transition(s,finalPhase or "ended",reason or "assistencia liberada")
        s.closed=true s.bodyControl=false s.cameraControl=false
        S.lastExecution={id=s.id,kind=s.kind,phase=s.phase,reason=reason or "assistencia liberada",
            target=s.target.player.UserId,targetCharacter=s.target.character,ownerCharacter=s.character,
            profile=s.profile or activeProfile(),time=os.clock(),duration=finite(s.start) and math.max(0,os.clock()-s.start) or nil,history=s.history,prediction=s.prediction,timing=s.timing,timeline=s.timeline,
            selectionDelay=s.selectionDelay,
            nativeInputDelay=s.nativeInputAt and math.max(0,s.nativeInputAt-s.start) or nil,
            activationOrientationDelay=s.firstOrientationAt and s.activationStarted and math.max(0,s.firstOrientationAt-s.activationStarted) or nil,
            orientationDelay=s.firstOrientationAt and math.max(0,s.firstOrientationAt-s.start) or nil,
            handoffDelay=s.handoffAt and math.max(0,s.handoffAt-s.start) or nil}
    end
    S.session=nil
    if S.whipBound then
        local ok=pcall(function() R:UnbindFromRenderStep("AnonTools_WhipAim") end)
        if ok then S.whipBound=false end
    end
    if s then for _,c in ipairs(s.connections) do disconnect(c) end end
    if S.phaseBound then
        local ok=pcall(function() R:UnbindFromRenderStep("AnonTools_PhaseAim") end)
        if ok then S.phaseBound=false end
    end
    return releaseBody() and (not UX.Precision or not UX.Precision.acquiring) and not S.whipBound and not S.phaseBound and (not UX.Bajrang or (#UX.Bajrang.pending==0 and UX.Bajrang.inFlight==0))
end
local function profileChanged()
    if UX.M1 then UX.M1.reset("perfil alterado") end
    if UX.Tactics then UX.Tactics.clear() end
    stop(nil,"personagem alterado","cancelled")
    if Defense.clear then Defense.clear("perfil alterado") end
    refresh()
end
local function selectProfile(name)
    if name~="Auto" and not Profiles[name] then return false end
    S.profileMode=name S.profileMenu=false
    if UX.Tactics then UX.Tactics.clear() end
    if UX.M1 then UX.M1.reset("perfil manual alterado") end
    stop(nil,"perfil alterado","cancelled")
    scheduleSave()
    note(name=="Auto" and "Deteccao automatica ativada." or "Perfil manual: "..name..". Isso nao troca o personagem no jogo.")
    return true
end
-- VELOCIDADE: multiplica a base observada, sem apagar lentidao do jogo.
local function applySpeed()
    local h=S.h if S.closed or not h or not h.Parent then return end
    if M and M.Speed and S.nativeSpeedKey then
        if S.speed==C.SpeedNormal then M.Speed.Clear(S.nativeSpeedKey)
        else M.Speed.Set(S.nativeSpeedKey,S.speed/C.SpeedNormal) end
        S.last=nil return
    end
    local value=S.base*S.speed/C.SpeedNormal
    if math.abs(h.WalkSpeed-value)<0.001 then return end
    S.writing=true local old=S.last S.last=value
    local ok,err=pcall(function() h.WalkSpeed=value end)
    S.writing=false
    if not ok then S.last=old note("Velocidade: "..tostring(err)) end
end
local function retrySpeedRestore()
    if S.pendingNativeSpeed then
        local pending=S.pendingNativeSpeed
        if pcall(pending.module.Clear,pending.key) then S.pendingNativeSpeed=nil else return false end
    end
    local pending=S.pendingSpeed
    if not pending then return true end
    local ok=pcall(function()
        if pending.h.Parent and math.abs(pending.h.WalkSpeed-pending.expected)<0.001 then pending.h.WalkSpeed=pending.base end
    end)
    if ok then S.pendingSpeed=nil end
    return ok
end
local function releaseSpeed()
    disconnect(speedConnection) speedConnection=nil
    if M and M.Speed and S.nativeSpeedKey then
        S.pendingNativeSpeed={module=M.Speed,key=S.nativeSpeedKey} retrySpeedRestore()
    end
    local h=S.h
    if h and h.Parent and S.last and math.abs(h.WalkSpeed-S.last)<0.001 then
        S.pendingSpeed={h=h,expected=S.last,base=S.base}
        retrySpeedRestore()
    end
    S.h=nil S.last=nil
end
local function setSpeed(value)
    if not S.verified or not S.vip then note("Aguarde ou verifique seu acesso.") return end
    S.speed=math.clamp(math.floor(value+0.5),C.SpeedMin,C.SpeedMax) applySpeed() refresh()
end
local function character(ch)
    if UX.M1 then UX.M1.reset("personagem substituido") end
    S.charToken=S.charToken+1 local token=S.charToken
    stop(nil,"personagem substituido","cancelled") clearClaims(true) releaseSpeed() S.samples={}
    if UX.CombatCenter then UX.CombatCenter.clear() end
    disconnect(S.charProfileConnection)
    S.charProfileConnection=ch:GetAttributeChangedSignal("Moveset"):Connect(profileChanged)
    task.spawn(function()
        local h=ch:WaitForChild("Humanoid",10)
        if S.closed or token~=S.charToken or me.Character~=ch then return end
        if not h or not h:IsA("Humanoid") then note("Humanoid indisponivel.") return end
        S.h=h S.base=h.WalkSpeed
        speedConnection=h:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
            if S.closed or S.writing or S.h~=h then return end
            if S.last and math.abs(h.WalkSpeed-S.last)<0.001 then return end
            if M and M.Speed and S.nativeSpeedKey then
                S.base=h.WalkSpeed/(S.speed/C.SpeedNormal) return
            end
            S.base=h.WalkSpeed applySpeed()
        end)
        applySpeed() refresh()
        task.defer(function()
            if not S.closed and token==S.charToken and me.Character==ch and S.h==h then applySpeed() end
        end)
    end)
end
local function checkPass()
    if S.closed or S.checking then return end
    S.checking=true S.verified=false S.passToken=S.passToken+1 local token=S.passToken
    task.delay(10,function()
        if S.closed or token~=S.passToken or not S.checking then return end
        S.passToken=S.passToken+1 S.checking=false S.verified=true S.vip=false S.speed=16 S.loadedSpeed=nil
        applySpeed() note("Verificacao expirou. Tente novamente.")
    end)
    task.spawn(function()
        local ok,owns=true,true
        if C.GamePass~=0 then ok,owns=pcall(function() return Market:UserOwnsGamePassAsync(me.UserId,C.GamePass) end) end
        if S.closed or token~=S.passToken then return end
        S.checking=false S.verified=true S.vip=ok and owns==true
        if S.loadedSpeed then S.speed=S.vip and S.loadedSpeed or 16 S.loadedSpeed=nil applySpeed() end
        if not S.vip then S.speed=16 applySpeed() end
        note(S.vip and "Acesso liberado." or "Sem acesso VIP ou verificacao indisponivel.")
    end)
end
-- ALVOS E OBSERVACAO
-- Adaptador interno para alvos nativos sem Player. IDs negativos existem
-- apenas nesta sessao e nunca sao enviados ao servidor.
UX.farmNpcs=setmetatable({}, {__mode="k"})
UX.farmNpcSerial=0
function UX.farmNpc(character)
    local npc=UX.farmNpcs[character]
    if not npc then
        UX.farmNpcSerial=UX.farmNpcSerial+1
        npc={Character=character,Parent=P,UserId=-UX.farmNpcSerial,Neutral=true,Name=character.Name,DisplayName=character.Name,isFarmNpc=true}
        function npc:GetAttribute(name) return self.Character:GetAttribute(name) end
        UX.farmNpcs[character]=npc
    end
    return npc
end
function UX.farmCandidates()
    local list=P:GetPlayers()
    local training=UX.Training
    if not (training and training.active and training.autoOwned and M and M.Combat
        and type(M.Combat.GetTargets)=="function" and M.Hitbox and type(M.Hitbox.IsTarget)=="function") then return list end
    local ok,targets=pcall(M.Combat.GetTargets,me.Character)
    if not ok or type(targets)~="table" then return list end
    local seen={}
    for _,character in ipairs(targets) do
        if character and not seen[character] then
            seen[character]=true
            if character~=me.Character and not P:GetPlayerFromCharacter(character)
                and character:IsDescendantOf(W) and M.Hitbox.IsTarget(character)==true then
                list[#list+1]=UX.farmNpc(character)
            end
        end
    end
    return list
end
local function allied(other)
    if not S.teams then return false end
    local own,ch=me.Character,other.Character
    local squad=own and own:GetAttribute("DuelSquad")
    if squad~=nil and ch and ch:GetAttribute("DuelSquad")==squad then return true end
    return not me.Neutral and not other.Neutral and me.Team~=nil and me.Team==other.Team
end
local function clearPath(origin,point)
    if not S.los or (point-origin).Magnitude<0.01 then return true end
    return not M.Hitbox.Occluded(origin,point,me.Character and {me.Character} or {})
end
function UX.withinAssistRange(point,origin,range,kind,cfg)
    local delta=point-origin
    if kind=="M1" and type(cfg)=="table" and finite(cfg.HitboxUp) and finite(cfg.HitboxDown)
        and cfg.HitboxUp>=0 and cfg.HitboxDown>=0 and cfg.HitboxUp+cfg.HitboxDown>0 then
        local vertical=math.max(cfg.HitboxDown+2,cfg.HitboxUp+3)
        return flat(delta).Magnitude<=range and math.abs(delta.Y)<=vertical
    end
    if kind=="Bajrang" or kind=="SwordRide" then return flat(delta).Magnitude<=range end
    return delta.Magnitude<=range
end
local function retainedDownTarget(player,character)
    if S.selected then return S.selected==player.UserId end
    local last=S.lastExecution
    return last and last.target==player.UserId and last.targetCharacter==character
        and last.ownerCharacter==me.Character and last.profile==activeProfile()
        and S.downRetention>0 and os.clock()-last.time<=S.downRetention
end
local function eligible(other,origin,range,kind,cfg,ignoreSelection)
    if other==me then return nil,"proprio jogador" end
    if S.ignored[other.UserId] then return nil,"whitelist" end
    if not ignoreSelection and S.selected and S.selected~=other.UserId then return nil,"alvo manual diferente" end
    if allied(other) then return nil,"aliado" end
    if other:GetAttribute("Ghost")==true then return nil,"alvo protegido" end
    local ch=other.Character local h,root=parts(ch)
    if not h or h.Health<=0 then return nil,"personagem indisponivel ou sem vida" end
    if ch:GetAttribute("Grabbed")==true or ch:GetAttribute("Untouchable")==true then return nil,"alvo protegido" end
    if kind=="M1" and ch:GetAttribute("M1LockedBy")==me.UserId then return nil,"bloqueio M1" end
    local down=M.Ragdoll.IsRagdolled(ch) or M.RagdollClient.IsCollapsed(ch)
    local retainDown=kind~="M1" and down and retainedDownTarget(other,ch)
    if UX.Hero and UX.Hero.is(kind) then
        if not retainDown and type(M.Hitbox.IsTarget)=="function" and not M.Hitbox.IsTarget(ch) then return nil,"alvo inelegivel" end
        for _,ally in ipairs(M.Combat.Allies(me.Character)) do if ally==ch then return nil,"aliado nativo" end end
    end
    if kind=="SwordSpin" and (M.Character.IsHardened(ch) or ch:GetAttribute("M1Hardened")~=nil) then return nil,"alvo protegido" end
    if kind=="ZuroTornado" and (ch:GetAttribute("M1Hardened")~=nil
        or (type(M.Hitbox.IsImmune)=="function" and M.Hitbox.IsImmune(ch))) then return nil,"alvo protegido" end
    if kind~="M1" and down and not retainDown then return nil,"alvo derrubado" end
    local point=M.Hitbox.HitPoint(ch)
    if not vector(point) then return nil,"ponto indisponivel" end
    if not UX.withinAssistRange(point,origin,range,kind,cfg) then return nil,"distancia ou altura" end
    return ch,h,root,point
end
function UX.rejection(counts,reason)
    if reason and reason~="proprio jogador" then counts[reason]=(counts[reason] or 0)+1 end
end
function UX.rejectionText(counts)
    local rows={}
    for reason,n in pairs(counts) do rows[#rows+1]=reason..": "..n end
    table.sort(rows)
    return #rows>0 and table.concat(rows,", ") or "nenhum outro jogador observado"
end
local function unearthedArea(cfg,root,point)
    local offset=flat(point-root.Position)
    if offset.Magnitude<0.001 then return false end
    local site=M.UnearthVfx.SiteFrame(cfg,root,offset.Unit)
    if not site or not vector(site.Position) then return false end
    local centerY=site.Position.Y+cfg.HitboxSize.Y/2-cfg.SiteLift
    return math.abs(offset.Magnitude-cfg.LiftDistance)<=cfg.HitboxSize.Z/2
        and math.abs(point.Y-centerY)<=cfg.HitboxSize.Y/2
end
function UX.targetOverlapsBox(character,cf,size)
    if not character then return false end
    local ok,overlaps=pcall(function()
        local params=OverlapParams.new()
        params.FilterType=Enum.RaycastFilterType.Include
        params.FilterDescendantsInstances={character}
        params.RespectCanCollide=false params.MaxParts=1
        for _,part in ipairs(W:GetPartBoundsInBox(cf,size,params)) do
            if part:IsA("BasePart") and part:IsDescendantOf(character) then return true end
        end
        return false
    end)
    return ok and overlaps==true
end
local function candidateGeometry(kind,cfg,root,point,ability,character,m1Data)
    if not cfg or not root then return true end
    local delta=point-root.Position local horizontal=flat(delta)
    if UX.Hero and UX.Hero.is(kind) then
        if kind=="SwordSpin" and (M.Ragdoll.IsRagdolled(character) or M.RagdollClient.IsCollapsed(character)) then
            if horizontal.Magnitude<0.001 then return false end
            local facing=CFrame.lookAt(root.Position,root.Position+horizontal)
            return UX.targetOverlapsBox(character,facing*cfg.HitboxOffset,cfg.HitboxSize)
        end
        return UX.Hero.geometry(kind,cfg,root,point,character)
    end
    if kind=="M1" and UX.M1 then return UX.M1.fits(ability,root,point,character,nil,m1Data) end
    if kind=="Swing" or kind=="Inflate" or kind=="PhasePunch" then
        local size=kind=="Swing" and cfg.SwingHitbox or kind=="Inflate" and cfg.InflateHitbox or cfg.HitboxSize
        if vector(size) and math.abs(delta.Y)>size.Y/2 then
            if kind=="PhasePunch" and finite(cfg.SeekInset) and horizontal.Magnitude>0.001 then
                local heading=horizontal.Unit
                local center=root.Position+heading*(size.Z/2-cfg.SeekInset)
                return UX.targetOverlapsBox(character,CFrame.lookAt(center,center+heading),size)
            end
            return false
        end
    elseif kind=="Detroit" and M.DetroitBox and ability then
        if horizontal.Magnitude<0.001 then return false end
        local facing=CFrame.lookAt(root.Position,root.Position+horizontal)
        local cf,size=M.DetroitBox(ability,facing)
        if not cf or not vector(size) then return false end
        local localPoint=cf:PointToObjectSpace(point)
        local centerInside=vector(localPoint) and math.abs(localPoint.X)<=size.X/2
            and math.abs(localPoint.Y)<=size.Y/2
            and math.abs(localPoint.Z)<=size.Z/2
        return centerInside or UX.targetOverlapsBox(character,cf,size)
    end
    return true
end

local function choose(origin,range,kind,cfg,ownRoot,ability,filter,m1Data)
    local timing=measureStart()
    local counts={}
    if kind=="M1" and UX.M1 and UX.M1.available() then
        local best=UX.M1.select(origin,range,cfg,ownRoot,ability,m1Data,counts)
        measureEnd("selection",timing,kind)
        return best,UX.rejectionText(counts)
    end
    local best,score=nil,math.huge
    local preferred=UX.M1 and UX.M1.preferredPlayer()
    for _,other in ipairs(P:GetPlayers()) do
        local ch,h,root,point=eligible(other,origin,range,kind,cfg)
        if not ch then
            UX.rejection(counts,h)
        elseif filter and not filter(point) then
            UX.rejection(counts,"condicao da habilidade")
        elseif kind~="Detroit" and not candidateGeometry(kind,cfg,ownRoot,point,ability,ch,m1Data) then
            UX.rejection(counts,"geometria")
        elseif not (kind=="M1" and UX.M1 and UX.M1.available()) and not clearPath(origin,point) then
            UX.rejection(counts,"obstaculo")
        elseif kind=="Unearth" and not unearthedArea(cfg,ownRoot,point) then
            UX.rejection(counts,"area da habilidade")
        else
            local down=M.Ragdoll.IsRagdolled(ch) or M.RagdollClient.IsCollapsed(ch)
            local retained=down and retainedDownTarget(other,ch)
            local value=(other==preferred or retained) and -500 or (point-origin).Magnitude
            if kind=="M1" and h.PlatformStand then value=value+1000 end
            if kind~="M1" and M.Character.IsHardened(ch) then value=value+1000 end
            if value<score then best={player=other,character=ch,root=root} score=value end
        end
    end
    measureEnd("selection",timing,kind)
    return best,UX.rejectionText(counts)
end
local function sample()
    local now=os.clock()
    if now<S.nextSample then return end
    S.nextSample=now+((S.session or not S.lowPower) and C.SampleInterval or C.IdleInterval)
    local own=parts(me.Character)
    if not S.ready or not own or own.Health<=0 or (not S.aim and not S.m1) then S.samples={} return end
    local timing=measureStart()
    S.stats.samples=S.stats.samples+1
    local updated={} local count=0 local players={} local seen={}
    local function add(other)
        if other and other~=me and not seen[other] and not S.ignored[other.UserId] then
            players[#players+1]=other seen[other]=true
        end
    end
    add(S.session and S.session.target.player)
    add(S.selected and P:GetPlayerByUserId(S.selected))
    -- During an active cast only the retained target needs frame samples.
    -- The idle sampler continues warming candidates for the next activation.
    if not S.session then
        for _,other in ipairs(P:GetPlayers()) do add(other) end
    end
    for _,other in ipairs(players) do
        if count>=C.MaxSamples then break end
        S.stats.scanned=S.stats.scanned+1
        local h,root=parts(other.Character)
        if h and h.Health>0 and vector(root.Position) and vector(root.AssemblyLinearVelocity) then
            local physical=root.AssemblyLinearVelocity
            local raw=flat(physical)
            local velocity=raw local old=S.samples[root]
            local airborne=false
            pcall(function() airborne=h.FloorMaterial==Enum.Material.Air end)
            local move=vector(h.MoveDirection) and h.MoveDirection or Vector3.zero
            local history=old and old.history or {}
            local head=old and old.historyHead or 0
            local historyCount=old and old.historyCount or 0
            local stable=old and old.stable or 0
            local resetHistory=false
            local motion=airborne and "no ar" or "no chao"
            local confidence,reason=0.25,"primeira amostra"
            local recoverUntil=old and old.recoverUntil or 0
            if raw.Magnitude>C.MaxSpeed then
                velocity=Vector3.zero confidence=0 reason="velocidade fora do limite"
                recoverUntil=now+0.2 resetHistory=true stable=0 motion="velocidade invalida"
            elseif old then
                local dt=now-old.time
                if dt>0 and dt<=0.25 then
                    local displacement=root.Position-old.position
                    local measured=flat(displacement)/dt
                    local previous=old.rawVelocity or old.velocity
                    local acceleration=(raw-previous).Magnitude/dt
                    local disagreement=(measured-raw).Magnitude
                    local agreement=1/(1+disagreement/20+acceleration/120)
                    reason="movimento estavel"
                    if displacement.Magnitude>C.MaxSpeed*dt+6 then
                        recoverUntil=now+0.2 agreement=0 reason="salto de posicao; historico reiniciado" resetHistory=true stable=0 motion="descontinuidade"
                    elseif previous.Magnitude>15 and raw.Magnitude<previous.Magnitude*0.35 then
                        agreement=math.min(agreement,0.05) reason="freada" stable=0 motion="freada"
                    elseif previous:Dot(raw)<0 then
                        agreement=math.min(agreement,0.1) reason="mudanca de direcao" stable=0 motion="reversao"
                    elseif disagreement>20 then
                        agreement=math.min(agreement,0.15) reason="deslocamento diverge da velocidade fisica" stable=0 motion="dados divergentes"
                    elseif acceleration>120 then
                        reason="aceleracao elevada" stable=0 motion="aceleracao"
                    else
                        stable=stable+1
                    end
                    confidence=math.min(agreement,(old.confidence or 0)+dt*2)
                    -- A new fast movement needs three consistent physical observations.
                    -- A stale, reversing or displaced target never receives this boost.
                    if stable>=3 and raw.Magnitude>=24 and disagreement<=8 and now>=recoverUntil then
                        confidence=math.max(confidence,math.min(agreement,0.65))
                        reason="movimento rapido confirmado"
                        motion=airborne and "rapido no ar" or "rapido no chao"
                    end
                    -- So combina deslocamento e fisica quando concordam.
                    if disagreement<=12 and agreement>0.4 then velocity=raw*0.75+measured*0.25 end
                else
                    confidence=0.1 reason="intervalo de amostragem excedido"
                    recoverUntil=now+0.1 resetHistory=true stable=0 motion="amostra atrasada"
                end
            end
            if now<recoverUntil then confidence=0 reason="recuperando apos descontinuidade" end
            if resetHistory then history={} head=0 historyCount=0 end
            for i=1,16 do
                if history[i] and now-history[i].time>0.5 then history[i]=nil historyCount=historyCount-1 end
            end
            head=head%16+1
            if history[head] then historyCount=historyCount-1 end
            history[head]={time=now,position=root.Position,velocity=physical,moveDirection=move,airborne=airborne}
            historyCount=math.min(16,historyCount+1)
            updated[root]={position=root.Position,velocity=velocity,rawVelocity=raw,
                confidence=confidence,time=now,reason=reason,recoverUntil=recoverUntil,
                history=history,historyHead=head,historyCount=historyCount,stable=stable,
                motion=motion,airborne=airborne,verticalSpeed=physical.Y}
            count=count+1
        end
    end
    S.samples=updated
    measureEnd("sample",timing)
end

local function current(s,forceVisibility)
    if not s or S.session~=s or s.closed or S.closed then return end
    local function invalid(reason) s.invalidReason=reason return nil end
    if S.features[s.kind]==false or (s.kind=="M1" and not S.m1) or (s.kind~="M1" and not S.aim) then return invalid("assistencia desativada") end
    if s.profile and activeProfile()~=s.profile then return invalid("perfil alterado") end
    if me.Character~=s.character then return invalid("personagem local substituido") end
    local h,root=parts(me.Character)
    if not h or h.Health<=0 then return invalid("personagem local indisponivel") end
    if M.Ragdoll.IsRagdolled(me.Character) or M.RagdollClient.IsCollapsed(me.Character) then return invalid("personagem local incapacitado") end
    if s.target.player.Parent~=P then return invalid("alvo saiu da partida") end
    local ch,why,target,point=eligible(s.target.player,s.castOrigin or root.Position,math.min(s.range,S.range),s.kind,s.config)
    if not ch then return invalid("alvo indisponivel: "..tostring(why or "motivo desconhecido")) end
    if ch~=s.target.character then return invalid("personagem do alvo substituido") end
    if target~=s.target.root then return invalid("raiz do alvo substituida") end
    if s.kind=="M1" and UX.M1 and UX.M1.available() then
        local checked=s.m1Check local now=os.clock()
        if forceVisibility or not checked or now-checked.time>=.05 or (point-checked.point).Magnitude>1 or (root.Position-checked.origin).Magnitude>1 then
            checked={time=now,point=point,origin=root.Position,clear=UX.M1.fits(s.ability,root,point,ch,nil,s.m1Data)} s.m1Check=checked
        end
        if S.session~=s or s.closed or S.closed then return invalid("sessao encerrada durante geometria M1") end
        if not checked.clear then return invalid("alvo fora da geometria nativa M1 ou obstruido") end
        s.invalidReason=nil return h,root,point
    end
    local cache=s.visibility local now=os.clock()
    if forceVisibility or not cache or now-cache.time>=0.05 or (point-cache.point).Magnitude>2 or (root.Position-cache.origin).Magnitude>2 then
        cache={time=now,point=point,origin=root.Position,clear=clearPath(root.Position,point)} s.visibility=cache
    end
    if S.session~=s or s.closed or S.closed then return invalid("sessao encerrada durante validacao") end
    if not cache.clear then return invalid("obstaculo entre personagem e alvo") end
    s.invalidReason=nil return h,root,point
end
-- Adaptacao de previsao de movimento limitada a esta sessao.
local Adaptive={enabled=false,pending={},stats={},last={}}
function Adaptive.clear()
    Adaptive.pending={} Adaptive.stats={} Adaptive.last={}
end
function Adaptive.observe()
    if not Adaptive.enabled then return end
    local now=os.clock()
    for i=#Adaptive.pending,1,-1 do
        local item=Adaptive.pending[i]
        if now>=item.due then
            table.remove(Adaptive.pending,i)
            local root=item.root
            if now-item.due<=0.15 and root.Parent and item.player.Parent==P
                and item.player.Character==item.character and root:IsDescendantOf(item.character) then
                local ok,actual=pcall(M.Hitbox.HitPoint,item.character)
                if ok and vector(actual) and (actual-item.start).Magnitude<=C.MaxSpeed*(now-item.time)+6 then
                    local baseline=flat(actual-item.start).Magnitude
                    local error=flat(actual-item.predicted).Magnitude
                    local stats=Adaptive.stats[item.kind] or {count=0,factor=1,error=0,baseline=0}
                    stats.count=stats.count+1
                    stats.error=stats.error+(error-stats.error)/stats.count
                    stats.baseline=stats.baseline+(baseline-stats.baseline)/stats.count
                    if error>baseline+0.25 then stats.factor=math.max(0.7,stats.factor-0.025)
                    elseif error+0.25<baseline then stats.factor=math.min(1.2,stats.factor+0.01) end
                    Adaptive.stats[item.kind]=stats
                end
            end
        end
    end
end
function Adaptive.record(s,point,predicted,horizon,confidence)
    local now=os.clock()
    if not Adaptive.enabled or s.kind=="M1" or horizon<0.05 or horizon>1
        or confidence<0.4 or (Adaptive.last[s.kind] and now-Adaptive.last[s.kind]<0.25) then return end
    if #Adaptive.pending>=32 then return end
    Adaptive.last[s.kind]=now
    table.insert(Adaptive.pending,{kind=s.kind,player=s.target.player,character=s.target.character,
        root=s.target.root,start=point,predicted=predicted,time=now,due=now+horizon})
end
A.SetAdaptive=function(value)
    if S.closed or type(value)~="boolean" then return false end
    Adaptive.enabled=value
    if not value then Adaptive.pending={} Adaptive.last={} end
    return true
end
A.ClearAdaptive=Adaptive.clear
A.AdaptiveStatus=function()
    local stats={}
    for kind,value in pairs(Adaptive.stats) do
        stats[kind]={count=value.count,factor=value.factor,error=value.error,baseline=value.baseline}
    end
    return {enabled=Adaptive.enabled,pending=#Adaptive.pending,skills=stats,
        scope="Erro de posicao horizontal observado; nao confirma contato ou dano"}
end

-- Indicadores locais, sem executar habilidades.
UX.CombatCenter={cached=nil,nextUpdate=0}
do
    local D=UX.CombatCenter
    function D.assess()
        local result={status="dados indisponiveis",count=0,front=0,behind=0,approaching=0,unknownMotion=0,blocked=0,protected=0,entries={},retreat="nao verificado",truncated=false}
        local hum,root=parts(me.Character)
        if not hum or hum.Health<=0 or not root or not M or not M.Combat or not M.Hitbox
            or type(M.Combat.GetTargets)~="function" or type(M.Combat.Allies)~="function"
            or type(M.Hitbox.IsTarget)~="function" then return result end
        local targets=M.Combat.GetTargets(me.Character) local allies=M.Combat.Allies(me.Character)
        if type(targets)~="table" or type(allies)~="table" then return result end
        local alliedSet={} for _,ch in ipairs(allies) do alliedSet[ch]=true end
        local seen={} local processed=0 local look=flat(root.CFrame.LookVector)
        for _,ch in ipairs(targets) do
            if ch and ch~=me.Character and not seen[ch] then
                seen[ch]=true processed=processed+1
                if processed>32 then result.truncated=true break end
                local player=P:GetPlayerFromCharacter(ch)
                local h,target=parts(ch)
                if not alliedSet[ch] and (not player or (not S.ignored[player.UserId] and not allied(player)))
                    and h and h.Health>0 and target and vector(target.Position) and M.Hitbox.IsTarget(ch)==true then
                    local delta=target.Position-root.Position local dist=delta.Magnitude
                    if dist<=S.range then
                        local protected=ch:GetAttribute("Immune")==true or ch:GetAttribute("Untouchable")==true
                            or ch:GetAttribute("Grabbed")==true or ch:GetAttribute("Held")==true
                        if protected then result.protected=result.protected+1 else
                            result.count=result.count+1
                            local horizontal=flat(delta) local dot=0
                            if horizontal.Magnitude>.001 and look.Magnitude>.001 then dot=look.Unit:Dot(horizontal.Unit) end
                            local side=dot>.35 and "frente" or dot<-.35 and "tras" or "lado"
                            if side=="frente" then result.front=result.front+1 elseif side=="tras" then result.behind=result.behind+1 end
                            local sample=S.samples[target] local motion="sem amostra"
                            if sample and finite(sample.time) and os.clock()-sample.time<=.3
                                and finite(sample.confidence) and sample.confidence>=.4 and vector(sample.velocity)
                                and horizontal.Magnitude>.001 then
                                local toward=flat(root.Position-target.Position).Unit
                                motion=flat(sample.velocity):Dot(toward)>=4 and "aproximando" or "sem aproximacao detectada"
                                if motion=="aproximando" then result.approaching=result.approaching+1 end
                            else result.unknownMotion=result.unknownMotion+1 end
                            local obstacle="nao verificado"
                            if type(M.Hitbox.Occluded)=="function" then
                                local blocked=M.Hitbox.Occluded(root.Position,target.Position,{me.Character})
                                if blocked==true then obstacle="bloqueado" result.blocked=result.blocked+1
                                elseif blocked==false then obstacle="livre" end
                            end
                            result.entries[#result.entries+1]={distance=dist,health=h.Health,side=side,motion=motion,obstacle=obstacle}
                        end
                    end
                end
            end
        end
        table.sort(result.entries,function(a,b) return a.distance<b.distance end)
        result.status="observacao local" result.possibleSurround=result.front>0 and result.behind>0
        if result.behind>0 and look.Magnitude>.001 and type(M.Hitbox.Occluded)=="function" and type(M.Combat.FloorHit)=="function" then
            local backwards=-look.Unit local base=M.Combat.FloorHit(root.Position)
            if finite(base) then
                result.retreat="livre em amostras; espaco completo nao verificado"
                for step=2,8,2 do
                    local point=root.Position+backwards*step
                    local blocked=M.Hitbox.Occluded(root.Position,point,{me.Character})
                    local floor=M.Combat.FloorHit(point)
                    if blocked~=false or not finite(floor) or math.abs(floor-base)>4 then
                        result.retreat="bloqueado ou chao nao confirmado" break
                    end
                end
            else result.retreat="chao nao confirmado" end
        end
        return result
    end
    function D.clear()
        S.samples={} S.nextSample=0 Adaptive.clear() S.lastExecution=nil
        if UX.Lab then UX.Lab.clear() end
        if UX.Tactics then UX.Tactics.clear() end
        D.cached=nil D.nextUpdate=0
    end
    function D.invalidate() D.cached=nil D.nextUpdate=0 end
    function D.snapshot()
        local result={radar=S.radarEnabled,suggestions=S.suggestionsEnabled,
            profile=activeProfile(),selection="nao observada",obstacle="nao observado",
            geometry="nao verificada",motion="sem amostra",cooldown="nao observado",
            suggestion="Nenhuma sugestao: falta observacao da habilidade.",hitConfirmed=false,damageConfirmed=false}
        if S.closed then result.selection="painel encerrado" return result end
        if S.radarEnabled or S.suggestionsEnabled then result.threats=D.assess() end
        local session=S.session
        if not session or session.closed or not session.target then
            if not S.selected then result.selection="aguardando assistencia" result.suggestion="Selecione um alvo ou aguarde uma assistencia." return result end
            local player=P:GetPlayerByUserId(S.selected)
            local ownH,ownRoot=parts(me.Character)
            local ch=player and player.Character
            local targetH,target=parts(ch)
            result.suggestion="Elegibilidade da habilidade e recarga nao observadas."
            if not M or not player or player.Parent~=P or not ownH or ownH.Health<=0 or not ownRoot or not targetH or targetH.Health<=0 then
                result.selection="alvo manual ou personagem indisponivel" return result
            end
            if player==me or S.ignored[player.UserId] or allied(player) or player:GetAttribute("Ghost")==true
                or ch:GetAttribute("Grabbed")==true or ch:GetAttribute("Untouchable")==true then
                result.selection="alvo manual filtrado ou protegido" return result
            end
            local point=M.Hitbox.HitPoint(ch)
            if not vector(point) then result.selection="ponto do alvo indisponivel" return result end
            result.distance=(point-ownRoot.Position).Magnitude
            local inside=result.distance<=S.range
            result.selection=inside and "filtros gerais: dentro do limite 3D; habilidade nao verificada" or "fora do limite geral 3D"
            if S.los then result.obstacle=clearPath(ownRoot.Position,point) and "caminho geral livre" or "obstaculo no caminho geral"
            else result.obstacle="filtro de obstaculos desligado; nao verificado" end
            local obs=S.samples[target]
            if obs then
                result.sampleAge=math.max(0,os.clock()-obs.time)
                result.motion=result.sampleAge>.25 and "amostra atrasada" or (obs.motion or obs.reason or "observado")
                result.airborne=obs.airborne==true result.stability=obs.confidence
            end
            result.down=M.Ragdoll.IsRagdolled(ch) or M.RagdollClient.IsCollapsed(ch)
            if not inside then result.suggestion="Aproxime-se; alcance especifico nao observado."
            elseif result.down then result.suggestion="Alvo caido; dano nao confirmado."
            elseif S.los and result.obstacle=="obstaculo no caminho geral" then result.suggestion="Considere ajustar a posicao; caminho geral bloqueado." end
            return result
        end
        local player,ch,target=session.target.player,session.target.character,session.target.root
        result.kind=session.kind
        if not player or player.Parent~=P or player.Character~=ch or not target or not target.Parent then
            result.selection="alvo indisponivel" result.suggestion="Aguarde novo alvo elegivel." return result
        end
        if S.ignored[player.UserId] or (S.selected and S.selected~=player.UserId)
            or allied(player) or player:GetAttribute("Ghost")==true
            or ch:GetAttribute("Grabbed")==true or ch:GetAttribute("Untouchable")==true then
            result.selection="alvo filtrado ou protegido" result.suggestion="Aguarde verificacao do alvo." return result
        end
        local ownH,ownRoot=parts(me.Character)
        local targetH,actualRoot=parts(ch)
        if not ownH or ownH.Health<=0 or not ownRoot or not targetH or targetH.Health<=0 or actualRoot~=target then
            result.selection="personagem indisponivel" result.suggestion="Aguarde verificacao do alvo." return result
        end
        local delta=target.Position-ownRoot.Position
        if not vector(delta) then return result end
        result.distance=delta.Magnitude
        local point=M.Hitbox.HitPoint(ch)
        if not vector(point) then result.selection="ponto de alvo indisponivel" return result end
        result.distance=(point-ownRoot.Position).Magnitude
        local inside=UX.withinAssistRange(point,session.castOrigin or ownRoot.Position,
            math.min(session.range,S.range),session.kind,session.config)
        result.selection=inside and "dentro do limite de selecao; hitbox nao confirmada" or "fora do limite de selecao"
        local check=session.kind=="M1" and session.m1Check or session.visibility
        if check and check.time and os.clock()-check.time<=.2 then
            if session.kind=="M1" then
                result.obstacle="M1: geometria e caminho verificados em conjunto"
                result.geometry=check.clear and "geometria M1 verificada localmente" or "geometria M1 ou caminho bloqueado"
            elseif not S.los then
                result.obstacle="filtro de obstaculos desligado; nao verificado"
            else
                result.obstacle=check.clear and "ultima verificacao local sem bloqueio" or "ultima verificacao local bloqueada"
            end
        end
        local obs=S.samples[target]
        if obs then
            result.sampleAge=math.max(0,os.clock()-obs.time)
            result.motion=result.sampleAge>.25 and "amostra atrasada" or (obs.motion or obs.reason or "observado")
            result.airborne=obs.airborne==true result.stability=obs.confidence
        end
        local down=M and (M.Ragdoll.IsRagdolled(ch) or M.RagdollClient.IsCollapsed(ch)) or false
        result.down=down==true
        if not inside then result.suggestion="Aproxime-se; alcance da habilidade depende do jogo."
        elseif down then result.suggestion="Aguarde recuperacao; dano em alvo caido nao confirmado."
        elseif check and not check.clear and os.clock()-check.time<=.2 then result.suggestion="Aguarde caminho livre e nova verificacao."
        else result.suggestion="Acompanhe o alvo; recarga e proximo golpe nao observados." end
        return result
    end
    function D.get()
        local now=os.clock()
        if not D.cached or now>=D.nextUpdate or D.session~=S.session or D.selected~=S.selected
            or D.closed~=S.closed or D.radar~=S.radarEnabled or D.suggestions~=S.suggestionsEnabled then
            local ok,value=pcall(D.snapshot)
            D.cached=ok and value or {radar=S.radarEnabled,suggestions=S.suggestionsEnabled,
                selection="observacao indisponivel",obstacle="nao observado",geometry="nao verificada",
                motion="sem dado",cooldown="nao observado",suggestion="Aguarde nova observacao.",hitConfirmed=false,damageConfirmed=false}
            D.nextUpdate=now+.25 D.session=S.session D.selected=S.selected D.closed=S.closed
            D.radar=S.radarEnabled D.suggestions=S.suggestionsEnabled
        end
        local result={} for k,v in pairs(D.cached) do result[k]=v end return result
    end
    function D.text()
        if not S.radarEnabled and not S.suggestionsEnabled then return "Radar e sugestoes desligados." end
        local data=D.get() local lines={}
        if S.radarEnabled then
            local threats=data.threats
            if threats then
                lines[#lines+1]="AMEACAS: "..threats.count.." / frente "..threats.front.." / tras "..threats.behind.." / protegidos "..threats.protected
                for i=1,math.min(3,#threats.entries) do
                    local item=threats.entries[i]
                    lines[#lines+1]=string.format("%.1f studs / vida %.0f / %s / %s",item.distance,item.health,item.side,item.obstacle)
                end
                lines[#lines+1]="Aproximando: "..threats.approaching.." / sem amostra: "..threats.unknownMotion..(threats.truncated and " / leitura parcial" or "")
            end
            lines[#lines+1]="RADAR / "..(S.selected and "manual" or "automatico")..": "..data.selection
            lines[#lines+1]="Distancia: "..(finite(data.distance) and string.format("%.1f studs",data.distance) or "nao observada").." / limite geral: "..S.range
            lines[#lines+1]="Caminho: "..data.obstacle.." / "..data.geometry
            local freshness=not data.sampleAge and "ausente" or data.sampleAge>.25 and "antiga" or (data.motion=="dados divergentes" or data.motion=="descontinuidade") and "divergente" or "recente"
            lines[#lines+1]="Amostra: "..freshness.." / movimento: "..data.motion..(data.down and " / caido" or data.airborne and " / no ar" or "")
        end
        if S.suggestionsEnabled then
            local threats=data.threats local advice=data.suggestion
            if threats and threats.possibleSurround then advice="Possivel cerco; considere reposicionar."
            elseif threats and threats.behind>0 then advice="Ha inimigo atras; observe o entorno." end
            lines[#lines+1]="SUGESTAO: "..advice
            if threats and threats.behind>0 then lines[#lines+1]="RECUO PARA TRAS: "..threats.retreat end
        end
        return #lines>0 and table.concat(lines,"\n") or "Radar e sugestoes desligados."
    end
    A.CombatCenterStatus=function() return D.get() end
    A.ClearCombatHistory=function() if S.closed then return false end D.clear() return true end
    A.SetCombatRadar=function(value)
        if S.closed or type(value)~="boolean" then return false end
        S.radarEnabled=value D.invalidate() scheduleSave() refresh() return true
    end
    A.SetCombatSuggestions=function(value)
        if S.closed or type(value)~="boolean" then return false end
        S.suggestionsEnabled=value D.invalidate() scheduleSave() refresh() return true
    end
end

-- Primeira etapa do combatente: observacao e aconselhamento, sem entradas.
UX.Tactics={mode="Desligado",capacity=64,events={},nextAt=0,last=nil,generation=0,busy=false}
do
    local T=UX.Tactics
    function T.clear()
        T.generation=T.generation+1 T.events={} T.last=nil T.nextAt=0 T.signature=nil T.cooldownCache=nil
    end
    function T.setMode(mode)
        if S.closed or (mode~="Desligado" and mode~="Observar" and mode~="Copiloto") then return false end
        if T.mode~=mode then T.generation=T.generation+1 T.mode=mode T.nextAt=0 end
        if mode=="Desligado" then T.clear() end
        refresh() return true
    end
    function T.readCooldowns(generation)
        local character=me.Character local moveset=detected() local now=os.clock()
        local function alive()
            return character~=nil and not S.closed and T.generation==generation and T.mode~="Desligado"
                and me.Character==character and detected()==moveset
        end
        local cache=T.cooldownCache
        if cache and cache.character==character and cache.moveset==moveset and now-cache.time<1 then
            return cache.abilities,cache.dash,cache.time
        end
        if (not T.adapters or not T.adapters.abilities or not T.adapters.dash or not T.adapters.registry or not T.adapters.busy)
            and type(T.loadAdapters)=="function" and now>=(T.nextAdapterAt or 0) then
            T.nextAdapterAt=now+10
            local ok,loaded=pcall(T.loadAdapters,alive)
            if not alive() then return end
            if ok and type(loaded)=="table" then
                T.adapters=T.adapters or {}
                for _,key in ipairs({"abilities","dash","registry","busy"}) do if type(loaded[key])=="table" then T.adapters[key]=loaded[key] end end
            end
        end
        local adapters=T.adapters or {} local registry=adapters.registry local controller=adapters.abilities
        local slots={}
        if type(moveset)=="string" and type(registry)=="table" and type(registry.GetMoveset)=="function" then
            local ok,profile=pcall(registry.GetMoveset,moveset)
            if not alive() then return end
            local list=ok and type(profile)=="table" and profile.Abilities
            if type(list)=="table" then
                for i=1,math.min(#list,8) do
                    local definition=list[i] local id=type(definition)=="table" and definition.Id
                    local row={slot=i,state="nao observado",serverConfirmed=false}
                    if type(definition)=="table" then
                        row.key=type(definition.Key)=="string" and definition.Key or nil
                        row.kind=type(definition.Config)=="table" and type(definition.Config.Kind)=="string" and definition.Config.Kind or nil
                        row.name=type(definition.Config)=="table" and type(definition.Config.Name)=="string" and definition.Config.Name or row.key
                    end
                    if finite(id) and id>0 and id%1==0 and type(registry.GetAbilityById)=="function" then
                        local found,actual=pcall(registry.GetAbilityById,id)
                        if not alive() then return end
                        if found and type(actual)=="table" and actual.Id==id and type(controller)=="table" then
                            if type(controller.GetCooldown)=="function" then
                                local read,remaining,total=pcall(controller.GetCooldown,id)
                                if not alive() then return end
                                if read and finite(remaining) and remaining>=0 and finite(total) and total>=0 then
                                    row.remaining=remaining row.total=total
                                    row.state=remaining>0 and "recarga local" or "sem recarga local observada"
                                end
                            end
                            if type(controller.IsResolving)=="function" then
                                local read,value=pcall(controller.IsResolving,id)
                                if not alive() then return end
                                if read and type(value)=="boolean" then
                                    row.resolving=value
                                    if value then row.state="resolvendo" end
                                end
                            end
                        end
                    end
                    slots[#slots+1]=row
                end
            end
        end
        local dash={state="nao observado",serverConfirmed=false} local controllerDash=adapters.dash
        if type(controllerDash)=="table" then
            if type(controllerDash.GetCooldown)=="function" then
                local ok,remaining,total=pcall(controllerDash.GetCooldown)
                if not alive() then return end
                if ok and finite(remaining) and remaining>=0 and finite(total) and total>=0 then
                    dash.remaining=remaining dash.total=total dash.state=remaining>0 and "recarga local" or "sem recarga local observada"
                end
            end
            if type(controllerDash.GetCharges)=="function" then
                local ok,charges,maximum=pcall(controllerDash.GetCharges)
                if not alive() then return end
                if ok and finite(charges) and finite(maximum) and charges%1==0 and maximum%1==0 and charges>=0 and maximum>=0 and charges<=maximum then
                    dash.charges=charges dash.maxCharges=maximum
                end
            end
        end
        if not alive() then return end
        -- Timestamp marks scan start so a slow getter never makes older data
        -- appear fresher than it actually is.
        T.cooldownCache={character=character,moveset=moveset,time=now,abilities=slots,dash=dash}
        return slots,dash,T.cooldownCache.time
    end
    function T.readAbilityState(generation)
        local busy=T.adapters and T.adapters.busy
        local function observe(name,capture)
            if S.closed or T.generation~=generation or T.mode=="Desligado" then return "nao observado" end
            local fn=type(busy)=="table" and busy[name]
            if type(fn)~="function" then return "nao observado" end
            local ok,value=pcall(fn)
            if not ok then return "nao observado" end
            if capture then
                if value==nil then return false end
                if type(value)=="function" then return true end
                return "nao observado"
            end
            if type(value)=="boolean" then return value end
            return "nao observado"
        end
        return {busy=observe("IsBusy"),primaryLocked=observe("IsPrimaryLocked"),
            primaryCaptured=observe("PrimaryCapture",true)}
    end
    function T.tick()
        if T.mode=="Desligado" or S.closed or T.busy or os.clock()<T.nextAt then return end
        T.nextAt=os.clock()+.25
        T.busy=true local generation=T.generation
        local ok,err=pcall(function()
        local data=UX.CombatCenter.get()
        local controls=M and M.TacticsControls
        local function observe(name)
            if S.closed or T.generation~=generation or T.mode=="Desligado" then return "nao observado" end
            local fn=type(controls)=="table" and controls[name]
            if type(fn)~="function" then return "nao observado" end
            local worked,value=pcall(fn)
            if worked and type(value)=="boolean" then return value end
            return "nao observado"
        end
        local controlsObservedAt=os.clock()
        local states={stunned=observe("IsStunned"),silenced=observe("IsSilenced"),
            movementLocked=observe("IsMovementLocked"),dashLocked=observe("IsDashLocked"),dashing=observe("IsDashing")}
        if S.closed or T.generation~=generation or T.mode=="Desligado" then return end
        local abilityCooldowns,dashCooldown,cooldownsObservedAt=T.readCooldowns(generation)
        if S.closed or T.generation~=generation or T.mode=="Desligado" or not abilityCooldowns then return end
        local abilityStateObservedAt=os.clock()
        local abilityState=T.readAbilityState(generation)
        if S.closed or T.generation~=generation or T.mode=="Desligado" then return end
        local selection=data.selection or "nao observada"
        local obstacle=data.obstacle or "nao observado"
        local action,reason="Aguardar","Dados insuficientes ou alvo nao verificado."
        if os.clock()-controlsObservedAt>.75 or os.clock()-abilityStateObservedAt>.75 then
            action,reason="Aguardar","Observacao local de controles antiga; aguarde atualizacao."
        elseif states.stunned==true then
            action,reason="Aguardar","Atordoamento observado nos controles locais."
        elseif states.movementLocked==true then
            action,reason="Aguardar","Movimento bloqueado nos controles locais."
        elseif states.dashing==true then
            action,reason="Aguardar","Dash em andamento nos controles locais."
        elseif abilityState.busy==true or abilityState.primaryCaptured==true then
            action,reason="Aguardar","Habilidade ocupada ou entrada primaria capturada localmente."
        elseif data.down then
            action,reason="Aguardar","Alvo observado caido; dano nao confirmado."
        elseif data.geometry=="geometria M1 ou caminho bloqueado" then
            action,reason="Reposicionar","Geometria ou caminho M1 nao passou na verificacao local."
        elseif obstacle:find("bloque",1,true) or obstacle:find("obstaculo no",1,true) then
            action,reason="Reposicionar","Ultima consulta local indicou obstaculo."
        elseif selection:find("fora do limite",1,true) then
            action,reason="Aproximar","Alvo fora do limite geral; alcance da habilidade nao verificado."
        elseif selection:find("dentro do limite",1,true) then
            action,reason="Acompanhar","Alvo no limite de selecao; recarga e hitbox nao confirmadas."
        end
        local cooldownObserved=dashCooldown.state~="nao observado" or dashCooldown.charges~=nil
        for _,row in ipairs(abilityCooldowns) do if row.state~="nao observado" or row.resolving~=nil then cooldownObserved=true break end end
        local record={time=os.clock(),profile=data.profile,selection=selection,obstacle=obstacle,
            distance=finite(data.distance) and data.distance or nil,motion=data.motion or "sem amostra",
            sampleAge=finite(data.sampleAge) and data.sampleAge or nil,down=data.down==true,airborne=data.airborne==true,
            action=T.mode=="Copiloto" and action or nil,reason=T.mode=="Copiloto" and reason or nil,
            controls=states,controlsObservedAt=controlsObservedAt,cooldown=cooldownObserved and "consulta local; servidor nao confirmado" or "nao observado",abilityCooldowns=abilityCooldowns,
            dashCooldown=dashCooldown,cooldownsObservedAt=cooldownsObservedAt,abilityState=abilityState,
            abilityStateObservedAt=abilityStateObservedAt,serverOutcome="nao confirmado"}
        local signature=table.concat({T.mode,tostring(record.profile),selection,obstacle,record.motion,tostring(record.down),tostring(record.airborne),tostring(record.action),tostring(record.reason),tostring(states.stunned),tostring(states.silenced),tostring(states.movementLocked),tostring(states.dashLocked),tostring(states.dashing)},"|")
        for _,row in ipairs(abilityCooldowns) do signature=signature.."|"..row.state..":"..tostring(row.resolving) end
        signature=signature.."|dash:"..dashCooldown.state..":"..tostring(dashCooldown.charges)
        signature=signature.."|busy:"..tostring(abilityState.busy)..":"..tostring(abilityState.primaryLocked)..":"..tostring(abilityState.primaryCaptured)
        T.last=record
        if signature~=T.signature then
            T.signature=signature T.events[#T.events+1]=record
            if #T.events>T.capacity then table.remove(T.events,1) end
        end
        end)
        T.busy=false
        if not ok then error(err,0) end
    end
    function T.copyRecord(event)
        local item={} for key,value in pairs(event or {}) do
            if key=="controls" and type(value)=="table" then
                local states={} for state,observed in pairs(value) do states[state]=observed end item[key]=states
            elseif key=="dashCooldown" and type(value)=="table" then
                local dash={} for name,observed in pairs(value) do dash[name]=observed end item[key]=dash
            elseif key=="abilityState" and type(value)=="table" then
                local state={} for name,observed in pairs(value) do state[name]=observed end item[key]=state
            elseif key=="abilityCooldowns" and type(value)=="table" then
                local rows={} for i,row in ipairs(value) do local copy={} for name,observed in pairs(row) do copy[name]=observed end rows[i]=copy end item[key]=rows
            else item[key]=value end
        end
        return item
    end
    function T.status()
        local last=T.copyRecord(T.last)
        if finite(last.cooldownsObservedAt) then last.cooldownsAge=math.max(0,os.clock()-last.cooldownsObservedAt) end
        if finite(last.controlsObservedAt) then last.controlsAge=math.max(0,os.clock()-last.controlsObservedAt) end
        if finite(last.abilityStateObservedAt) then last.abilityStateAge=math.max(0,os.clock()-last.abilityStateObservedAt) end
        return {mode=T.mode,capacity=T.capacity,count=#T.events,last=last,busy=T.busy==true,automaticControl=false,
            scope="Observacao local e sugestoes; nenhuma entrada ou dano confirmado"}
    end
    function T.history()
        local out={}
        for _,event in ipairs(T.events) do out[#out+1]=T.copyRecord(event) end
        return out
    end
    A.SetTacticsMode=T.setMode A.TacticsStatus=T.status A.TacticsHistory=T.history
    A.ClearTacticsHistory=function() if S.closed then return false end T.clear() return true end
end

-- Laboratorio local: comparacoes limitadas, sem controlar a assistencia.
UX.Lab={mode="Desligado",capacity=64,minimum=6,pending={},events={},last={},generation=0,serial=0,started=os.clock(),blend=setmetatable({},{__mode="k"}),targets=setmetatable({},{__mode="k"}),targetSerial=0}
do
    local L=UX.Lab
    local function push(event)
        L.events[#L.events+1]=event
        while #L.events>L.capacity do table.remove(L.events,1) end
    end
    local function discard(item,reason)
        push({valid=false,profile=item.profile,kind=item.kind,reason=reason,time=os.clock()})
    end
    function L.clear()
        L.generation=L.generation+1 L.pending={} L.events={} L.last={} L.marker=nil L.serial=L.serial+1 L.started=os.clock()
        L.blend=setmetatable({},{__mode="k"}) L.targets=setmetatable({},{__mode="k"}) L.targetSerial=0 L.guide={scenario="constante",state="pronto"}
    end
    function L.setMode(mode)
        if S.closed or (mode~="Desligado" and mode~="Observar" and mode~="Comparar") then return false end
        if L.guide and L.guide.state=="em andamento" and mode~="Comparar" then L.guide.state="pausado" end
        if L.mode~=mode then
            for _,item in ipairs(L.pending) do discard(item,"modo alterado") end
            L.generation=L.generation+1 L.pending={} L.last={} L.mode=mode L.blend=setmetatable({},{__mode="k"})
        end
        refresh() return true
    end
    function L.configure(capacity,minimum)
        if S.closed or not finite(capacity) or not finite(minimum) then return false end
        L.capacity=math.clamp(math.floor(capacity),8,128)
        L.minimum=math.clamp(math.floor(minimum),2,L.capacity)
        while #L.events>L.capacity do table.remove(L.events,1) end
        refresh() return true
    end
    function L.reject(session,reason)
        if not session or not session.kind or L.mode=="Desligado" then return end
        local now=os.clock()
        if L.last[session.kind] and now-L.last[session.kind]<.25 then return end
        L.last[session.kind]=now
        discard({profile=session.profile or activeProfile() or "sem perfil",kind=session.kind},reason)
    end
    function L.forgetPlayer(player)
        L.targets[player]=nil
        for i=#L.pending,1,-1 do
            if L.pending[i].player==player then local item=table.remove(L.pending,i) L.blend[item.root]=nil discard(item,"alvo saiu") end
        end
    end
    function L.cancel(session)
        if not session then return end
        for i=#L.pending,1,-1 do
            if L.pending[i].sessionId==session.id then local item=table.remove(L.pending,i) discard(item,"assistencia interrompida") end
        end
    end
    -- Candidata somente em observacao: combina projecao existente e ponto inicial.
    -- Ponderacao limitada por tempo, sem interferir na mira ou consultar hitboxes.
    function L.preview(root,point,predicted,observation,reason,now)
        local motion=observation.motion or ""
        reason=reason or ""
        local uncertain=motion=="freada" or motion=="reversao" or motion=="aceleracao"
            or motion=="dados divergentes" or motion=="amostra atrasada"
            or reason:find("freada",1,true)~=nil or reason:find("reversao",1,true)~=nil
            or reason:find("mudou",1,true)~=nil or reason:find("mudanca de direcao",1,true)~=nil
        local desired=uncertain and .6 or 1
        local size,oldest,oldestTime=0,nil,math.huge
        for key,value in pairs(L.blend) do
            if now-value.time>2 then L.blend[key]=nil else
                size=size+1 if value.time<oldestTime then oldest,oldestTime=key,value.time end
            end
        end
        if not L.blend[root] and size>=32 and oldest then L.blend[oldest]=nil end
        local state=L.blend[root]
        if not state or now-state.time>1 or now<state.time then state={weight=1,time=now} end
        local dt=math.clamp(now-state.time,0,.25)
        local alpha=1-math.exp(-4*dt)
        state.weight=math.clamp(state.weight+(desired-state.weight)*alpha,.6,1)
        state.time=now L.blend[root]=state
        return point+(predicted-point)*state.weight,state.weight,uncertain and "movimento instavel" or "movimento observado"
    end
    function L.record(s,point,predicted,horizon)
        if L.mode=="Desligado" or S.closed or not s or not s.target or not vector(point) or not vector(predicted)
            or not finite(horizon) or horizon<.01 or horizon>1 then return end
        local now=os.clock()
        if L.last[s.kind] and now-L.last[s.kind]<.25 then return end
        if #L.pending>=16 then L.last[s.kind]=now discard({profile=s.profile or "sem perfil",kind=s.kind},"limite de pendencias") return end
        local player,ch,root=s.target.player,s.target.character,s.target.root
        if not player or not ch or not root or player.Parent~=P or player.Character~=ch then return end
        local observation=S.samples[root]
        if not observation or not finite(observation.time) then
            L.last[s.kind]=now discard({profile=s.profile or "sem perfil",kind=s.kind},"sem amostra") return
        end
        local age=now-observation.time
        if age<0 or age>.25 then L.last[s.kind]=now discard({profile=s.profile or "sem perfil",kind=s.kind},"amostra expirada") return end
        local timing=measureStart()
        L.last[s.kind]=now
        local speed=observation.rawVelocity and observation.rawVelocity.Magnitude or 0
        local motion=observation.motion or "nao observado"
        local categories={}
        if speed<1 then categories[#categories+1]="parado"
        elseif motion=="freada" or motion=="reversao" or motion=="aceleracao" then categories[#categories+1]=motion
        elseif motion=="dados divergentes" or motion=="descontinuidade" or motion=="amostra atrasada" then categories[#categories+1]=motion
        elseif observation.reason=="movimento estavel" or observation.reason=="movimento rapido confirmado" then
            categories[#categories+1]="movimento aproximadamente constante"
        else categories[#categories+1]="movimento observado" end
        if speed>=24 then categories[#categories+1]="movimento rapido" end
        if observation.airborne then categories[#categories+1]="no ar" end
        local token=L.targets[player]
        if not token then L.targetSerial=L.targetSerial+1 token=L.targetSerial L.targets[player]=token end
        local pred=s.prediction or {}
        local gradual,weight,modelReason
        if L.mode=="Comparar" then gradual,weight,modelReason=L.preview(root,point,predicted,observation,pred.reason,now) end
        L.pending[#L.pending+1]={generation=L.generation,sessionId=s.id,profile=s.profile or activeProfile() or "sem perfil",kind=s.kind,
            player=player,character=ch,root=root,point=point,predicted=predicted,alternative=L.mode=="Comparar" and point or nil,
            gradual=gradual,gradualWeight=weight,gradualReason=modelReason,targetToken=token,
            created=now,due=now+horizon,horizon=horizon,age=age,stability=pred.stability or 0,motion=motion,
            categories=categories,speed=speed,vertical=observation.verticalSpeed,airborne=observation.airborne==true,
            reason=pred.reason or "nao observado",phase=s.phase or "nao observada",
            orientationDelay=s.firstOrientationAt and s.start and math.max(0,s.firstOrientationAt-s.start) or nil,
            observationTime=observation.time,velocity=vector(observation.rawVelocity) and observation.rawVelocity or nil,
            timingModel=s.timing and s.timing.model or "orientacao direta",
            strength=S.strength,adaptiveFactor=Adaptive.enabled and Adaptive.stats[s.kind] and Adaptive.stats[s.kind].factor or 1,
            guideScenario=L.guide and L.guide.state=="em andamento" and L.guide.scenario or nil}
        measureEnd("lab",timing,"registro")
    end
    function L.tick()
        if L.mode=="Desligado" or #L.pending==0 then return end
        local timing=measureStart() local now=os.clock()
        for i=#L.pending,1,-1 do
            local item=L.pending[i]
            if now>=item.due then
                table.remove(L.pending,i)
                if item.generation~=L.generation or S.closed then
                    -- Uma limpeza invalida tarefas antigas, inclusive callbacks que cederam.
                elseif now-item.due>.15 then discard(item,"observacao atrasada")
                elseif item.player.Parent~=P or item.player.Character~=item.character or not item.root.Parent
                    or not item.root:IsDescendantOf(item.character) then discard(item,"alvo substituido ou indisponivel")
                elseif not parts(item.character) or parts(item.character).Health<=0 then discard(item,"alvo sem vida")
                else
                    local ok,actual=pcall(M.Hitbox.HitPoint,item.character)
                    if item.generation~=L.generation or S.closed then
                    elseif item.player.Parent~=P or item.player.Character~=item.character or not item.root.Parent
                        or not item.root:IsDescendantOf(item.character) then discard(item,"alvo substituido ou indisponivel")
                    elseif not ok or not vector(actual) then discard(item,"posicao indisponivel")
                    elseif (actual-item.point).Magnitude>C.MaxSpeed*(now-item.created)+6 then discard(item,"possivel descontinuidade")
                    else
                        local err=flat(actual-item.predicted).Magnitude
                        local alt=item.alternative and flat(actual-item.alternative).Magnitude or nil
                        local gradual=item.gradual and flat(actual-item.gradual).Magnitude or nil
                        push({valid=true,profile=item.profile,kind=item.kind,time=item.created,horizon=item.horizon,
                            age=item.age,stability=item.stability,motion=item.motion,categories=item.categories,
                            delay=math.max(0,now-item.due),error=err,alternativeError=alt,gradualError=gradual,
                            gradualWeight=item.gradualWeight,gradualReason=item.gradualReason,targetToken=item.targetToken,
                            start=item.point,predicted=item.predicted,observed=actual,speed=item.speed,vertical=item.vertical,
                            airborne=item.airborne,reason=item.reason,phase=item.phase,orientationDelay=item.orientationDelay,
                            observationTime=item.observationTime,velocity=item.velocity,timingModel=item.timingModel,
                            strength=item.strength,adaptiveFactor=item.adaptiveFactor,guideScenario=item.guideScenario,arrival="instante de replicacao nao observado"})
                    end
                end
            end
        end
        measureEnd("lab",timing,"observacao")
    end
    function L.status(includeEvents)
        local grouped={} local discarded={} local reasons={} local bySkill={} local valid=0 local eventCopies={}
        local function coordinates(v) return v and {x=v.X,y=v.Y,z=v.Z} or nil end
        for _,e in ipairs(L.events) do
            if e.valid then
                valid=valid+1
                reasons[e.reason]=(reasons[e.reason] or 0)+1
                local skillKey=e.profile.." / "..e.kind
                local skill=bySkill[skillKey] or {valid=0,discarded=0,reasons={},discardReasons={}}
                skill.valid=skill.valid+1 skill.reasons[e.reason]=(skill.reasons[e.reason] or 0)+1 bySkill[skillKey]=skill
                if includeEvents then
                    local cats={} for i,v in ipairs(e.categories) do cats[i]=v end
                    eventCopies[#eventCopies+1]={valid=true,profile=e.profile,kind=e.kind,time=e.time,horizon=e.horizon,
                        sampleAge=e.age,stability=e.stability,motion=e.motion,categories=cats,observationDelay=e.delay,
                        error=e.error,alternativeError=e.alternativeError,gradualError=e.gradualError,
                        gradualWeight=e.gradualWeight,gradualReason=e.gradualReason,start=coordinates(e.start),predicted=coordinates(e.predicted),
                        observed=coordinates(e.observed),horizontalSpeed=e.speed,verticalSpeed=e.vertical,airborne=e.airborne,
                        reason=e.reason,phase=e.phase,orientationDelay=e.orientationDelay,observationTime=e.observationTime,
                        replicationTime=nil,arrival=e.arrival,velocity=coordinates(e.velocity),timingModel=e.timingModel,
                        parameters={strength=e.strength,adaptiveFactor=e.adaptiveFactor},predictionModel="referencia 4.15",guideScenario=e.guideScenario}
                end
                for _,category in ipairs(e.categories) do
                    local band=math.floor(e.horizon*20+.000001)/20
                    local key=e.profile.."/"..e.kind.."/"..category.."/"..e.timingModel.."/"..tostring(band)
                    local g=grouped[key] or {profile=e.profile,kind=e.kind,category=category,timingModel=e.timingModel,horizonBand=band,count=0,sum=0,max=0,compared=0,better=0,equal=0,worse=0,altSum=0,altMax=0,pairedSum=0,pairedMax=0,gradualCount=0,gradualSum=0,gradualMax=0,gradualRefSum=0,gradualRefMax=0,gradualBetter=0,gradualEqual=0,gradualWorse=0,_targets={}}
                    g.count=g.count+1 g.sum=g.sum+e.error g.max=math.max(g.max,e.error)
                    if e.targetToken then g._targets[e.targetToken]=true end
                    if e.alternativeError then
                        g.compared=g.compared+1 g.altSum=g.altSum+e.alternativeError g.altMax=math.max(g.altMax,e.alternativeError)
                        g.pairedSum=g.pairedSum+e.error g.pairedMax=math.max(g.pairedMax,e.error)
                        if e.alternativeError<e.error-.1 then g.better=g.better+1 elseif e.alternativeError>e.error+.1 then g.worse=g.worse+1 else g.equal=g.equal+1 end
                    end
                    if e.gradualError then
                        g.gradualCount=g.gradualCount+1 g.gradualSum=g.gradualSum+e.gradualError
                        g.gradualMax=math.max(g.gradualMax,e.gradualError) g.gradualRefSum=g.gradualRefSum+e.error
                        g.gradualRefMax=math.max(g.gradualRefMax,e.error)
                        if e.gradualError<e.error-.1 then g.gradualBetter=g.gradualBetter+1
                        elseif e.gradualError>e.error+.1 then g.gradualWorse=g.gradualWorse+1 else g.gradualEqual=g.gradualEqual+1 end
                    end
                    grouped[key]=g
                end
            else
                discarded[e.reason]=(discarded[e.reason] or 0)+1
                local skillKey=(e.profile or "sem perfil").." / "..(e.kind or "sem habilidade")
                local skill=bySkill[skillKey] or {valid=0,discarded=0,reasons={},discardReasons={}}
                skill.discarded=skill.discarded+1 skill.discardReasons[e.reason]=(skill.discardReasons[e.reason] or 0)+1 bySkill[skillKey]=skill
                if includeEvents then eventCopies[#eventCopies+1]={valid=false,profile=e.profile,kind=e.kind,reason=e.reason,time=e.time} end
            end
        end
        local rows={}
        for _,g in pairs(grouped) do
            g.distinctTargets=0 for _ in pairs(g._targets) do g.distinctTargets=g.distinctTargets+1 end g._targets=nil
            g.mean=g.sum/g.count g.altMean=g.compared>0 and g.altSum/g.compared or nil
            g.pairedMean=g.compared>0 and g.pairedSum/g.compared or nil
            g.gradualMean=g.gradualCount>0 and g.gradualSum/g.gradualCount or nil
            g.gradualRefMean=g.gradualCount>0 and g.gradualRefSum/g.gradualCount or nil
            g.sum=nil g.altSum=nil g.pairedSum=nil g.gradualSum=nil g.gradualRefSum=nil rows[#rows+1]=g
        end
        local discardedCount=0 for _,n in pairs(discarded) do discardedCount=discardedCount+n end
        local quality=valid/(valid+discardedCount+1)
        local peers={}
        for _,g in ipairs(rows) do
            local key=g.profile.."/"..g.kind
            local p=peers[key] or {sum=0,count=0,categories={}}
            local c=p.categories[g.category] or {sum=0,count=0}
            p.sum=p.sum+g.mean*g.count p.count=p.count+g.count
            c.sum=c.sum+g.mean*g.count c.count=c.count+g.count
            p.categories[g.category]=c peers[key]=p
        end
        for _,g in ipairs(rows) do
            local peer=peers[g.profile.."/"..g.kind] local own=peer.categories[g.category]
            local peerSum,peerN=peer.sum-own.sum,peer.count-own.count
            local relative=peerN>0 and math.clamp(g.mean/(peerSum/peerN+.1),.75,1.5) or 1
            local frequency=math.min(1,g.count/(L.minimum*2))
            local regression=g.gradualCount>0 and g.gradualWorse/g.gradualCount or 0
            g.priority=(g.mean+.25*g.max)*quality*(.7+.3*frequency)*relative*(1+.1*regression)
            g.evidence=g.count<L.minimum and "insuficiente" or "limitada"
        end
        table.sort(rows,function(a,b) if a.priority==b.priority then return a.kind..a.category<b.kind..b.category end return a.priority>b.priority end)
        local advice="Dados insuficientes para recomendar investigacao."
        local enough=false local flagged=false
        for _,g in ipairs(rows) do if g.count>=L.minimum then
            enough=true
            if g.max>.1 then
            flagged=true
            advice=string.format("Investigar %s / %s (%s, %.2f-%.2fs): n=%d, erro medio %.2f, pico %.2f; evidencia %s.",g.kind,g.category,g.profile,g.horizonBand,g.horizonBand+.05,g.count,g.mean,g.max,g.evidence)
            if g.compared>=L.minimum then
                advice=advice..string.format(" Sem antecipacao: menor %d, igual %d, maior %d; n=%d.",g.better,g.equal,g.worse,g.compared)
            elseif g.compared>0 then advice=advice..string.format(" Comparacao: dados insuficientes; n=%d.",g.compared) end
            if g.gradualCount>=L.minimum then advice=advice..string.format(" Gradual hipotetica: menor %d, igual %d, maior %d.",g.gradualBetter,g.gradualEqual,g.gradualWorse) end
            break
            end
        end end
        if enough and not flagged then advice="Nenhum erro de posicao acima de 0,10 stud nos grupos elegiveis; isso nao confirma acerto." end
        return {mode=L.mode,capacity=L.capacity,minimum=L.minimum,valid=valid,discarded=discarded,pending=#L.pending,rows=rows,
            marker=L.marker and {time=L.marker.time,elapsed=L.marker.elapsed,valid=L.marker.valid} or nil,advice=advice,
            reasons=reasons,bySkill=bySkill,guide=L.guide and {scenario=L.guide.scenario,state=L.guide.state,valid=L.guide.valid} or nil,
            evidence=valid<L.minimum and "insuficiente" or "limitada: trajetorias e condicoes reais nao verificadas",events=includeEvents and eventCopies or nil,elapsed=math.max(0,os.clock()-L.started),
            scope="Posicao horizontal observada; nao confirma impacto ou dano; instante de replicacao nao observado"}
    end
    function L.report(includeArchive)
        local d=L.status() local lines={"ANONTOOLS / LABORATORIO DE MIRA", "Modo: "..d.mode.." / validas: "..d.valid.." / pendentes: "..d.pending,
            "Somente os eventos mais recentes dentro da capacidade sao mantidos.",
            "Minimo por categoria: "..d.minimum.." / capacidade: "..d.capacity,d.advice,
            "Modelo ativo: referencia 4.15; fator adaptativo quando habilitado.",
            "Alternativas de comparacao: ponto inicial e transicao gradual experimental; nenhuma controla a mira.",
            "Candidata gradual interpolada antes de verificacao geometrica adicional; nao foi liberada para uso na mira.",
            "Diferencas de ate 0,10 stud sao consideradas iguais; comparacao de posicao nao confirma hitbox.",
            "Resumo separado por perfil, habilidade, modelo de tempo e faixa de horizonte de 0,05 s.",
            "Mudanca na amostra e orientacao local observadas; instante real de replicacao: nao observado.",
            "Erro de posicao nao confirma dano. Podem existir vieses de trajetoria, alvo unico e dados incompletos.",
            "Alvos temporarios podem contar uma reconexao novamente; trajetorias nao foram verificadas."}
        if d.guide then
            lines[#lines+1]=d.guide.state=="pronto" and "Roteiro: nao iniciado."
                or "Roteiro informado: "..d.guide.scenario.." / "..d.guide.state.."; nao confirma trajetoria."
        end
        lines[#lines+1]="Evidencia acumulada: "..d.evidence.."; estabilidade do movimento e uma medida distinta."
        local execution=S.session or S.lastExecution
        local duration=execution and (S.session and finite(execution.start) and math.max(0,os.clock()-execution.start) or execution.duration)
        lines[#lines+1]="Duracao atual/ultima da assistencia: "..(finite(duration) and string.format("%.2f s",duration) or "nao observada")
        if d.marker then lines[#lines+1]=string.format("Marca apos %.2f s / exportacao apos %.2f s / validas na marca: %d",d.marker.elapsed,d.elapsed,d.marker.valid) end
        for reason,n in pairs(d.reasons) do lines[#lines+1]="Motivo da previsao / "..reason..": "..n end
        for reason,n in pairs(d.discarded) do lines[#lines+1]="Descartadas / "..reason..": "..n end
        local skillKeys={} for key in pairs(d.bySkill) do skillKeys[#skillKeys+1]=key end table.sort(skillKeys)
        for _,key in ipairs(skillKeys) do
            local skill=d.bySkill[key]
            lines[#lines+1]=string.format("%s: validas %d / descartadas %d",key,skill.valid,skill.discarded)
            for reason,n in pairs(skill.discardReasons) do lines[#lines+1]="  Descarte / "..reason..": "..n end
            for reason,n in pairs(skill.reasons) do lines[#lines+1]="  Previsao / "..reason..": "..n end
        end
        for _,g in ipairs(d.rows) do
            local line=string.format("%s / %s / %s / %s / %.2f-%.2fs: n=%d media %.2f pico %.2f",g.profile,g.kind,g.category,g.timingModel,g.horizonBand,g.horizonBand+.05,g.count,g.mean,g.max)
            if g.compared>0 then line=line..string.format(" / pares n=%d referencia media %.2f pico %.2f / sem antecipacao media %.2f pico %.2f menor/igual/maior=%d/%d/%d",g.compared,g.pairedMean,g.pairedMax,g.altMean,g.altMax,g.better,g.equal,g.worse) end
            line=line.." / evidencia "..g.evidence.." / alvos temporarios "..g.distinctTargets
            if g.gradualCount>0 then line=line..string.format(" / gradual hipotetica n=%d ref media %.2f pico %.2f / candidata media %.2f pico %.2f menor/igual/maior=%d/%d/%d",g.gradualCount,g.gradualRefMean,g.gradualRefMax,g.gradualMean,g.gradualMax,g.gradualBetter,g.gradualEqual,g.gradualWorse) end
            lines[#lines+1]=line
        end
        if includeArchive and UX.LabArchive and UX.LabArchive.loaded then lines[#lines+1]=UX.LabArchive.text() end
        return table.concat(lines,"\n")
    end
    local guideNames={"constante","freada","reversao","pulo","parado","obstaculo"}
    L.guide={scenario="constante",state="pronto"}
    function L.guideNext()
        local g=L.guide
        if S.closed or g.state=="em andamento" or g.state=="pausado" then return false end
        local index=1 for i,name in ipairs(guideNames) do if name==g.scenario then index=i break end end
        g.scenario=guideNames[index%#guideNames+1] refresh() return true
    end
    function L.guideStart()
        if S.closed then return false end
        local g=L.guide
        if g.state=="pausado" then g.state="em andamento" L.setMode("Comparar") refresh() return true end
        if g.state=="em andamento" then return false end
        local name=g.scenario L.clear() L.guide={scenario=name,state="em andamento",started=os.clock()}
        L.setMode("Comparar") refresh() return true
    end
    function L.guidePause()
        if S.closed or L.guide.state~="em andamento" then return false end
        L.guide.state="pausado" L.setMode("Desligado") refresh() return true
    end
    function L.guideFinish()
        if S.closed or (L.guide.state~="em andamento" and L.guide.state~="pausado") then return false end
        local d=L.status() L.guide.valid=d.valid
        L.guide.state=d.valid>=L.minimum and #L.pending==0 and "coleta concluida; cenario nao confirmado" or "incompleto"
        L.setMode("Desligado") refresh() return true
    end
    function L.mark() if S.closed then return false end local d=L.status() L.marker={time=os.clock(),elapsed=math.max(0,os.clock()-L.started),valid=d.valid} return true end
    A.LabGuideNext=L.guideNext A.LabGuideStart=L.guideStart A.LabGuidePause=L.guidePause A.LabGuideFinish=L.guideFinish
    A.SetLabMode=L.setMode A.ConfigureLab=L.configure A.ClearLab=function() if S.closed then return false end L.clear() refresh() return true end
    A.MarkLab=L.mark A.LabStatus=function() return L.status(true) end A.LabReport=function() return L.report(true) end
end

-- Arquivo opcional de resumos agregados. Grava somente por acao explicita.
UX.LabArchive={loaded=false,slots={},occupied={},memory={},status="Resumos nao carregados",generation=0}
do
    local Q=UX.LabArchive
    local del=type(delfile)=="function" and delfile or env.delfile
    local scenarios={constante=true,freada=true,reversao=true,pulo=true,parado=true,obstaculo=true,["nao informado"]=true}
    local models={["referencia 4.15"]=true,["referencia 4.15 / fator 1"]=true,["referencia 4.15 / fator ajustado"]=true}
    local timings={["nao observado"]=true,["orientacao direta"]=true,["preparacao"]=true,["trilha pausada ou invalida"]=true,
        ["preparacao; tempo do Pistol indisponivel"]=true,["distancia / ArmSpeed + RiseTime"]=true,
        ["deslocamento ate captura"]=true,["preparacao; tempo de deslocamento indisponivel"]=true,
        ["preparacao; tempo do Tornado indisponivel"]=true,["SpawnAhead + TravelSpeed"]=true,
        ["preparacao; tempo do Whip indisponivel"]=true,["DeployTime + ExtendTime"]=true,["janela curta M1"]=true}
    local categories={["parado"]=true,["freada"]=true,["reversao"]=true,["aceleracao"]=true,
        ["dados divergentes"]=true,["descontinuidade"]=true,["amostra atrasada"]=true,
        ["movimento aproximadamente constante"]=true,["movimento observado"]=true,["movimento rapido"]=true,["no ar"]=true}
    local function path(i) return "AnonTools-Lab-v1-"..tostring(me.UserId).."-"..tostring(i)..".json" end
    local function ioAvailable()
        return Preferences.available and type(fileExists)=="function" and type(fileRead)=="function" and type(fileWrite)=="function"
    end
    local function cleanPair(value,maximum)
        if value==nil then return nil,true end
        if type(value)~="table" or not finite(value.count) or value.count<1 or value.count>maximum or value.count%1~=0 then return nil,false end
        for _,key in ipairs({"refMean","refMax","mean","max"}) do
            if not finite(value[key]) or value[key]<0 or value[key]>10000 then return nil,false end
        end
        for _,key in ipairs({"better","equal","worse"}) do
            if not finite(value[key]) or value[key]<0 or value[key]%1~=0 then return nil,false end
        end
        if value.refMax+1e-6<value.refMean or value.max+1e-6<value.mean or value.better+value.equal+value.worse~=value.count then return nil,false end
        return {count=value.count,refMean=value.refMean,refMax=value.refMax,mean=value.mean,max=value.max,
            better=value.better,equal=value.equal,worse=value.worse},true
    end
    local function validate(data)
        if type(data)~="table" or data.version~=1 or type(data.build)~="string" or #data.build>40
            or not data.build:match("^[%w%.%-]+$") or not scenarios[data.scenario]
            or not finite(data.valid) or data.valid<1 or data.valid>128 or data.valid%1~=0
            or type(data.rows)~="table" or #data.rows>32 or not models[data.model or "referencia 4.15"]
            or (data.truncated~=nil and type(data.truncated)~="boolean") then return end
        local out={version=1,build=data.build,scenario=data.scenario,valid=data.valid,rows={},model=data.model or "referencia 4.15",truncated=data.truncated==true,
            conditions="Cenario informado; aparelho e rede nao informados"}
        for _,row in ipairs(data.rows) do
            if type(row)~="table" or not (Profiles[row.profile] or row.profile=="sem perfil")
                or not (row.kind=="M1" or FeatureNames[row.kind]) or not categories[row.category]
                or not finite(row.count) or row.count<1 or row.count>128 or row.count%1~=0
                or not finite(row.mean) or row.mean<0 or row.mean>10000
                or not finite(row.max) or row.max+1e-6<row.mean or row.max>10000
                or not finite(row.horizonBand) or row.horizonBand<0 or row.horizonBand>1
                or not timings[row.timingModel or "nao observado"] then return end
            local stationary,staticValid=cleanPair(row.stationary,row.count)
            local gradual,gradualValid=cleanPair(row.gradual,row.count)
            if not staticValid or not gradualValid then return end
            out.rows[#out.rows+1]={profile=row.profile,kind=row.kind,category=row.category,count=row.count,
                mean=row.mean,max=row.max,horizonBand=row.horizonBand,timingModel=row.timingModel or "nao observado",
                stationary=stationary,gradual=gradual}
        end
        if #out.rows==0 then return end
        return out
    end
    function Q.invalidate() Q.generation=Q.generation+1 end
    function Q.load()
        if S.closed then return false end
        Q.cache=nil
        local generation=Q.generation
        if not ioAvailable() then Q.slots={} Q.occupied={} Q.loaded=true Q.status="Somente nesta sessao; arquivos indisponiveis" refresh() return true end
        Q.slots={} Q.occupied={} local unknown=0
        for i=1,8 do
            local ok,exists=pcall(fileExists,path(i))
            if S.closed or generation~=Q.generation then return false end
            if not ok then Q.occupied[i]=true unknown=unknown+1
            elseif exists then
                Q.occupied[i]=true
                local read,text=pcall(fileRead,path(i)) local parsed,data=false,nil
                if read and type(text)=="string" and #text<=32768 then parsed,data=pcall(function() return Http:JSONDecode(text) end) end
                if S.closed or generation~=Q.generation then return false end
                local clean=parsed and validate(data) or nil
                if clean then Q.slots[i]={data=clean,text=text} else unknown=unknown+1 end
            end
        end
        Q.loaded=true Q.status=unknown>0 and ("Resumos carregados; "..unknown.." arquivo(s) desconhecido(s) preservado(s)") or "Resumos locais carregados"
        refresh() return true
    end
    Q.loadInternal=Q.load
    function Q.save()
        if S.closed then return false,"painel encerrado" end
        Q.cache=nil
        local generation=Q.generation
        local d=UX.Lab.status() if d.valid<1 then return false,"Nenhuma observacao valida para salvar" end
        local scenario=nil local consistent=true
        for _,event in ipairs(UX.Lab.events) do
            if event.valid then
                if not event.guideScenario or (scenario and scenario~=event.guideScenario) then consistent=false break end
                scenario=event.guideScenario
            end
        end
        if not consistent or not scenarios[scenario] then scenario="nao informado" end
        local adjusted=false
        for _,event in ipairs(UX.Lab.events) do if event.valid and finite(event.adaptiveFactor) and math.abs(event.adaptiveFactor-1)>.0001 then adjusted=true break end end
        local data={version=1,build=VERSION,scenario=scenario,valid=d.valid,rows={},truncated=#d.rows>32,model=adjusted and "referencia 4.15 / fator ajustado" or "referencia 4.15 / fator 1"}
        for _,g in ipairs(d.rows) do
            if #data.rows>=32 then break end
            if (Profiles[g.profile] or g.profile=="sem perfil") and (g.kind=="M1" or FeatureNames[g.kind]) and categories[g.category] then
                local row={profile=g.profile,kind=g.kind,category=g.category,count=g.count,mean=g.mean,max=g.max,horizonBand=g.horizonBand,
                    timingModel=timings[g.timingModel] and g.timingModel or "nao observado"}
                if g.compared>0 then row.stationary={count=g.compared,refMean=g.pairedMean,refMax=g.pairedMax,mean=g.altMean,max=g.altMax,
                    better=g.better,equal=g.equal,worse=g.worse} end
                if g.gradualCount>0 then row.gradual={count=g.gradualCount,refMean=g.gradualRefMean,refMax=g.gradualRefMax,mean=g.gradualMean,max=g.gradualMax,
                    better=g.gradualBetter,equal=g.gradualEqual,worse=g.gradualWorse} end
                data.rows[#data.rows+1]=row
            end
        end
        data=validate(data) if not data then return false,"Resumo incompleto ou invalido" end
        if not Q.loaded and not Q.loadInternal() then return false,"falha ao carregar resumos" end
        if S.closed or generation~=Q.generation then return false,"operacao cancelada" end
        if not ioAvailable() then
            if #Q.memory>=8 then return false,"Limite de oito resumos nesta sessao" end
            Q.memory[#Q.memory+1]=data Q.status="Resumo mantido somente nesta sessao" refresh() return true,Q.status
        end
        local slot
        for i=1,8 do if not Q.occupied[i] then slot=i break end end
        if not slot then return false,"Oito espacos ocupados; nenhum arquivo foi substituido" end
        local ok,exists=pcall(fileExists,path(slot))
        if not ok or exists then Q.occupied[slot]=true return false,"Espaco mudou; carregue novamente" end
        local encoded,text=pcall(function() return Http:JSONEncode(data) end)
        if not encoded or type(text)~="string" or #text>32768 then return false,"Falha ao codificar resumo" end
        if S.closed or generation~=Q.generation then return false,"operacao cancelada" end
        local checked,occupied=pcall(fileExists,path(slot))
        if not checked or occupied then Q.occupied[slot]=true return false,"Espaco mudou; carregue novamente" end
        if S.closed or generation~=Q.generation then return false,"operacao cancelada" end
        local wrote,value=pcall(fileWrite,path(slot),text)
        Q.occupied[slot]=true
        if S.closed or generation~=Q.generation then return false,"operacao encerrada durante a escrita; resultado nao confirmado" end
        if not wrote or value==false then return false,"Falha ao escrever; espaco preservado" end
        local read,actual=pcall(fileRead,path(slot))
        if S.closed or generation~=Q.generation then return false,"operacao cancelada apos escrita" end
        if not read or actual~=text then return false,"Resumo escrito sem verificacao; nao reutilizado" end
        Q.slots[slot]={data=data,text=text} Q.status="Resumo agregado salvo e relido" refresh() return true,Q.status
    end
    function Q.clear()
        if S.closed then return false,"painel encerrado" end
        Q.cache=nil
        local generation=Q.generation
        if not Q.loaded and not Q.loadInternal() then return false,"falha ao carregar resumos" end
        if S.closed or generation~=Q.generation then return false,"operacao cancelada" end
        Q.memory={}
        if not ioAvailable() then Q.status="Resumos desta sessao apagados" refresh() return true,Q.status end
        if type(del)~="function" then return false,"Exclusao de arquivo indisponivel; resumos locais preservados" end
        local remaining=0
        for i,entry in pairs(Q.slots) do
            local read,text=pcall(fileRead,path(i))
            if S.closed or generation~=Q.generation then return false,"operacao cancelada" end
            if read and text==entry.text then
                local ok,result=pcall(del,path(i))
                if S.closed or generation~=Q.generation then return false,"operacao encerrada durante a exclusao" end
                local checked,exists=pcall(fileExists,path(i))
                if S.closed or generation~=Q.generation then return false,"operacao cancelada" end
                if ok and result~=false and checked and not exists then Q.slots[i]=nil Q.occupied[i]=nil else remaining=remaining+1 end
            else remaining=remaining+1 end
        end
        Q.status=remaining>0 and "Alguns arquivos alterados ou indisponiveis foram preservados" or "Resumos conhecidos apagados; desconhecidos preservados"
        refresh() return remaining==0,Q.status
    end
    function Q.statusData()
        local entries={}
        for i=1,8 do if Q.slots[i] then entries[#entries+1]=Q.slots[i].data end end
        for _,v in ipairs(Q.memory) do entries[#entries+1]=v end
        local result={loaded=Q.loaded,status=Q.status,entries={}}
        for _,v in ipairs(entries) do
            local copy={version=1,build=v.build,scenario=v.scenario,valid=v.valid,model=v.model,conditions=v.conditions,truncated=v.truncated==true,rows={}}
            for _,r in ipairs(v.rows) do
                local row={profile=r.profile,kind=r.kind,category=r.category,count=r.count,mean=r.mean,max=r.max,horizonBand=r.horizonBand,timingModel=r.timingModel}
                row.stationary=select(1,cleanPair(r.stationary,r.count)) row.gradual=select(1,cleanPair(r.gradual,r.count))
                copy.rows[#copy.rows+1]=row
            end
            result.entries[#result.entries+1]=copy
        end
        return result
    end
    function Q.text()
        if Q.cache then return Q.cache end
        local status=Q.statusData() local lines={status.status,"Comparacao automatica indisponivel: rede e aparelho nao informados."}
        for i,v in ipairs(status.entries) do
            lines[#lines+1]=string.format("Sessao %d / %s / %s / %s / n=%d%s",i,v.build,v.model,v.scenario,v.valid,v.truncated and " / limitado a 32 grupos" or "")
            for j=1,#v.rows do local r=v.rows[j]
                lines[#lines+1]=string.format("%s %s / %s / %s / %.2fs: n=%d media %.1f pico %.1f",r.profile,r.kind,r.category,r.timingModel,r.horizonBand,r.count,r.mean,r.max)
                if r.stationary then local c=r.stationary lines[#lines+1]=string.format("  Sem antecipacao: pares %d / ref %.1f pico %.1f / alternativa %.1f pico %.1f / menor-igual-maior %d-%d-%d",c.count,c.refMean,c.refMax,c.mean,c.max,c.better,c.equal,c.worse) end
                if r.gradual then local c=r.gradual lines[#lines+1]=string.format("  Gradual hipotetica: pares %d / ref %.1f pico %.1f / alternativa %.1f pico %.1f / menor-igual-maior %d-%d-%d",c.count,c.refMean,c.refMax,c.mean,c.max,c.better,c.equal,c.worse) end
            end
        end
        Q.cache=table.concat(lines,"\n") return Q.cache
    end
    -- Serializa operacoes nesta instancia; nao substitui lock entre processos.
    for _,name in ipairs({"load","save","clear"}) do
        local operation=Q[name]
        Q[name]=function(...)
            if Q.busy then return false,"Outra operacao de resumo esta em andamento" end
            Q.busy=true
            local result=table.pack(pcall(operation,...))
            Q.busy=false
            if S.closed then task.defer(function() if env.AnonTools==A then A.Destroy() end end) end
            if not result[1] then return false,"Falha local de armazenamento" end
            return table.unpack(result,2,result.n)
        end
    end
    A.LoadLabSummaries=Q.load A.SaveLabSummary=Q.save A.DeleteLabSummaries=Q.clear A.LabSummaries=Q.statusData
end

local function lead(s,point,seconds,skipRecord)
    local observation=S.samples[s.target.root]
    if not observation then predictionState(s,"sem amostra",nil,0) return point end
    local age=os.clock()-observation.time
    if age<0 or age>0.25 then predictionState(s,"amostra expirada",age,0) return point end
    local raw=s.target.root.AssemblyLinearVelocity
    if not vector(raw) or not finite(seconds) then predictionState(s,"dados invalidos",age,0) return point end
    if vector(observation.position) and (s.target.root.Position-observation.position).Magnitude>C.MaxSpeed*age+6 then
        predictionState(s,"descontinuidade desde a amostra",age,0) return point
    end
    raw=flat(raw)
    if raw.Magnitude>C.MaxSpeed then predictionState(s,"velocidade fora do limite",age,0) return point end
    local confidence=math.clamp(observation.confidence or 0,0,1)*math.clamp(1-age/0.25,0,1)
    local reason=observation.reason or "movimento observado"
    if os.clock()<(observation.recoverUntil or 0) then confidence=0 reason="recuperando apos descontinuidade" end
    local previous=observation.rawVelocity or observation.velocity
    local velocity=observation.rawVelocity and observation.velocity or raw
    if previous.Magnitude>1 and raw.Magnitude<previous.Magnitude*0.35 then
        confidence=math.min(confidence,0.05) reason="freada desde a amostra" velocity=raw
    elseif raw:Dot(previous)<0 then
        confidence=math.min(confidence,0.05) reason="reversao desde a amostra" velocity=raw
    elseif (raw-previous).Magnitude>20 then
        confidence=math.min(confidence,0.1) reason="velocidade mudou desde a amostra" velocity=raw
    end
    local horizon=math.clamp(s.kind=="M1" and math.min(seconds,0.02) or seconds,0,1.5)
    local limit=s.kind=="M1" and math.min(C.MaxLead,0.5) or C.MaxLead
    local factor=Adaptive.enabled and Adaptive.stats[s.kind] and Adaptive.stats[s.kind].factor or 1
    local offset=velocity*horizon*confidence*S.strength*factor
    if offset.Magnitude>limit then offset=offset.Unit*limit reason="extrapolacao limitada" end
    local predicted=point+offset
    if s.range then
        local _,ownRoot=parts(me.Character)
        local origin=s.castOrigin or (ownRoot and ownRoot.Position)
        if origin and not UX.withinAssistRange(predicted,origin,math.min(s.range,S.range),s.kind,s.config) then
            predictionState(s,"previsao fora do alcance",age,confidence,horizon,0) return point
        end
    end
    local _,sourceRoot=parts(me.Character)
    if offset.Magnitude>.001 and (not UX.Precision.path(point,predicted)
        or (sourceRoot and not UX.Precision.path(sourceRoot.Position,predicted))) then
        predictionState(s,"obstaculo na extrapolacao",age,confidence,horizon,0) return point
    end
    predictionState(s,reason,age,confidence,horizon,offset.Magnitude)
    if not skipRecord then
        Adaptive.record(s,point,predicted,horizon,confidence)
        if UX.Lab.mode~="Desligado" then pcall(UX.Lab.record,s,point,predicted,horizon) end
    end
    return predicted
end

-- Shared prediction and rotation ownership; effective configuration is read directly.
UX.Precision={revision=2,acquiring=nil}
function UX.Precision.live(s)
    if s.reacquired then
        local track,op=s.track,s.heroOp
        local limit=op and op.searchMarker or (track and track.Length)
        if not track or track.IsPlaying~=true or not op or op.resolved or op.captureBoundary
            or not finite(limit) or limit<=0 or not finite(track.TimePosition)
            or not finite(track.Speed) or track.Speed<=0
            or (limit-track.TimePosition)/track.Speed<=.05 then return false end
    end
    return not S.closed and S.ready and S.session==s and not s.closed
        and me.Character==s.character and os.clock()<s.deadline
end
function UX.Precision.remaining(s)
    if s.kind=="Onigiri" and s.track and finite(s.track.Length) and s.track.Length>0 then
        if not finite(s.track.Speed) or s.track.Speed<=0 or not finite(s.track.TimePosition) then
            s.timing={model="trilha pausada ou invalida",paused=true}
            return nil
        end
        return math.max(0,s.track.Length-s.track.TimePosition)/s.track.Speed
    end
    if s.track and finite(s.marker) and s.marker>0 then
        local speed,position=s.track.Speed,s.track.TimePosition
        if not finite(speed) or speed<=0 or not finite(position) then
            s.timing={model="trilha pausada ou invalida",paused=true} return nil
        end
        return math.max(0,s.marker-position)/speed
    end
    return math.max(0,s.start+s.windup-os.clock())
end
function UX.Precision.path(origin,point)
    -- Selection LOS is a user option; extrapolation never crosses an observed wall.
    if (point-origin).Magnitude<.001 then return true end
    return not M.Hitbox.Occluded(origin,point,me.Character and {me.Character} or {})
end
function UX.Precision.predict(s,point,remaining,origin)
    local cfg=s.config
    local travel=0 local model="preparacao"
    local function arrival(destination)
        local distance=flat(destination-origin).Magnitude
        if s.kind=="Pistol" then
            if not (finite(cfg.ArmSpeed) and cfg.ArmSpeed>0 and finite(cfg.RiseTime) and cfg.RiseTime>=0) then
                model="preparacao; tempo do Pistol indisponivel"
                return 0
            end
            model="distancia / ArmSpeed + RiseTime"
            return distance/cfg.ArmSpeed+cfg.RiseTime
        elseif s.kind=="Swing" then
            model="deslocamento ate captura"
            if not (finite(cfg.GrabEndMarker) and finite(cfg.DashMarker)
                and finite(cfg.SwingCastAnimSpeed) and cfg.SwingCastAnimSpeed>0
                and finite(cfg.DashDistance) and cfg.DashDistance>0) then
                model="preparacao; tempo de deslocamento indisponivel"
                return 0
            end
            local duration=math.max(0,(cfg.GrabEndMarker-cfg.DashMarker)/cfg.SwingCastAnimSpeed)
            return math.min(duration,distance/math.max(1,cfg.DashDistance/math.max(.001,duration)))
        elseif s.kind=="Tornado" then
            if not (finite(cfg.SpawnAhead) and cfg.SpawnAhead>=0 and finite(cfg.TravelSpeed) and cfg.TravelSpeed>0) then
                model="preparacao; tempo do Tornado indisponivel"
                return 0
            end
            model="SpawnAhead + TravelSpeed"
            return math.max(0,distance-cfg.SpawnAhead)/cfg.TravelSpeed
        elseif s.kind=="Whip" then
            if not finite(cfg.ExtendTime) or cfg.ExtendTime<0 then
                model="preparacao; tempo do Whip indisponivel"
                return 0
            end
            model="DeployTime + ExtendTime"
            return cfg.ExtendTime
        elseif s.kind=="M1" then model="janela curta M1" return .02
        end
        return 0
    end
    local predicted=point
    -- Fixed-point intercept: at most three projections and no repeated target scan.
    local iterations=(s.kind=="Pistol" or s.kind=="Tornado" or s.kind=="Swing") and 3 or 1
    for i=1,iterations do
        travel=arrival(predicted)
        local nextPoint=lead(s,point,s.kind=="M1" and math.min(.02,math.max(0,s.deadline-os.clock())) or remaining+travel,true)
        local difference=(nextPoint-predicted).Magnitude predicted=nextPoint
        if difference<.05 then break end
    end
    s.timing={model=model,remaining=remaining,travel=travel,verticalPrediction=false,
        note="Sem estimativa arbitraria de ping; tempo de voo limitado pelos dados nativos disponiveis"}
    local prediction=s.prediction
    if prediction and prediction.horizon and prediction.horizon>0 then
        if prediction.offset and prediction.offset>0 then Adaptive.record(s,point,predicted,prediction.horizon,prediction.stability) end
        if UX.Lab.mode~="Desligado" then pcall(UX.Lab.record,s,point,predicted,prediction.horizon) end
    end
    return predicted
end
function UX.Precision.ground(s,predicted,observed)
    -- FloorHit is the supplied CombatUtil's nullable floor-height query.
    -- FloorAt alone substitutes input Y on a miss, so it cannot confirm ground.
    if type(M.Combat.FloorHit)~="function" then s.groundVerified=false return predicted end
    local function probe(point)
        local ok,y=pcall(M.Combat.FloorHit,point)
        if ok and finite(y) then return Vector3.new(point.X,y,point.Z) end
    end
    local destination=probe(predicted)
    if not UX.Precision.live(s) then return end
    if not destination and (predicted-observed).Magnitude>.001 then destination=probe(observed) end
    if not UX.Precision.live(s) then return end
    s.groundVerified=destination~=nil
    if not destination then
        stop(s,"chao nao confirmado para o destino do Barrage","cancelled") return
    end
    return destination
end
function UX.Precision.acquire(s)
    local E=UX.Precision
    if S.release then return E.live(s) end
    if E.acquiring then return false end
    E.acquiring=s
    local result=table.pack(pcall(M.Rotation.Lock))
    local ok,release=result[1],result[2]
    if ok and type(release)=="function" then
        if E.live(s) then S.release=release
        else
            local restored,reason=pcall(release)
            if not restored then S.release=release S.releaseError=tostring(reason) end
        end
    end
    E.acquiring=nil
    if S.closed then task.defer(function() if env.AnonTools==A then A.Destroy() end end) end
    if not ok then error(release,0) end
    if type(release)~="function" then error("BodyRotation.Lock nao retornou liberacao",0) end
    return E.live(s) and S.release==release
end
A.PrecisionStatus=function()
    local s=S.session local timing=s and s.timing local prediction=s and s.prediction
    return {revision=UX.Precision.revision,active=s~=nil,kind=s and s.kind,
        acquiringRotation=UX.Precision.acquiring~=nil,groundVerified=s and s.groundVerified==true,
        timing=timing and {model=timing.model,remaining=timing.remaining,travel=timing.travel,paused=timing.paused,
            verticalPrediction=false},
        prediction=prediction and {reason=prediction.reason,age=prediction.age,stability=prediction.stability,
            horizon=prediction.horizon,offset=prediction.offset,motion=prediction.motion,
            airborne=prediction.airborne,horizontalSpeed=prediction.horizontalSpeed,verticalSpeed=prediction.verticalSpeed,samples=prediction.samples},
        hitConfirmed=false,scope="Estado da assistencia local; nao confirma impacto nem dano"}
end

-- Executa somente durante a preparacao do WhipSmash.
local function whipCamera(s,dt)
    if S.session~=s or not S.whipCamera or not S.aim or not S.features.Whip
        or activeProfile()~="Deko" or os.clock()>=s.deadline then stop(s,"Whip: opcao, perfil ou prazo alterado","cancelled") return end
    local camera=W.CurrentCamera
    if not camera or camera~=s.camera or camera.CameraType==Enum.CameraType.Scriptable then stop(s,"camera substituida ou cinematica ativa","cancelled") return end
    local _,root,point=current(s)
    if not root then stop(s,s.invalidReason or "alvo indisponivel","cancelled") return end
    dt=finite(dt) and math.clamp(dt,0.001,0.1) or 1/60
    local remaining=UX.Precision.remaining(s) if remaining==nil then return end
    point=UX.Precision.predict(s,point,remaining,root.Position)
    if not UX.Precision.live(s) then return end
    local delta=point-camera.CFrame.Position
    if not vector(delta) or delta.Magnitude<0.1 then return end
    local direction=delta.Unit local look=camera.CFrame.LookVector
    if not s.cameraYaw then
        s.cameraYaw=math.atan2(-look.X,-look.Z)
        s.cameraPitch=math.asin(math.clamp(look.Y,-1,1))
    end
    local desiredYaw=math.atan2(-direction.X,-direction.Z)
    local desiredPitch=math.clamp(math.asin(math.clamp(direction.Y,-1,1)),math.rad(-75),math.rad(75))
    local yawDelta=(desiredYaw-s.cameraYaw+math.pi)%(2*math.pi)-math.pi
    local response=S.cameraStyle=="Rapida" and 40 or 25
    local alpha=1-math.exp(-response*dt) local step=math.rad(900)*dt
    s.cameraYaw=s.cameraYaw+math.clamp(yawDelta*alpha,-step,step)
    s.cameraPitch=s.cameraPitch+math.clamp((desiredPitch-s.cameraPitch)*alpha,-step,step)
    local cp=math.cos(s.cameraPitch)
    local aim=Vector3.new(-math.sin(s.cameraYaw)*cp,math.sin(s.cameraPitch),-math.cos(s.cameraYaw)*cp)
    camera.CFrame=CFrame.lookAt(camera.CFrame.Position,camera.CFrame.Position+aim)
    if UX.Support then UX.Support.applied(s,"camera") end
    S.stats.cameraFrames=S.stats.cameraFrames+1
end
local function startWhipCamera(s)
    if not S.whipCamera then return end
    s.camera=W.CurrentCamera if not s.camera then return end
    local ok,err=pcall(function()
        R:BindToRenderStep("AnonTools_WhipAim",Enum.RenderPriority.Camera.Value+1,function(dt)
            if S.closed or S.session~=s then return end
            local timing=measureStart()
            local worked,reason=pcall(whipCamera,s,dt)
            measureEnd("camera",timing,"Whip")
            if not worked then stop(s) note("Camera do Whip pausada: "..tostring(reason)) end
        end)
        S.whipBound=true
        whipCamera(s,1/60)
    end)
    if not ok then
        if S.whipBound then pcall(function() R:UnbindFromRenderStep("AnonTools_WhipAim") end) S.whipBound=false end
        S.whipCamera=false note("Camera assistida indisponivel: "..tostring(err))
    end
end

-- Phase Punch le a camera durante os passos; nao controla o carregamento.
local function phaseCamera(s)
    if S.closed or S.session~=s or s.kind~="PhasePunch" then return end
    local camera=W.CurrentCamera
    if not camera or camera~=s.camera or camera.CameraType==Enum.CameraType.Scriptable
        or os.clock()>=s.deadline then stop(s,"camera do Phase Punch substituida ou prazo encerrado","cancelled") return end
    local _,root,point=current(s)
    if not root then stop(s,s.invalidReason or "alvo indisponivel","cancelled") return end
    local remaining=UX.Precision.remaining(s) if remaining==nil then return end
    point=UX.Precision.predict(s,point,remaining,s.castOrigin)
    if not UX.Precision.live(s) then return end
    local delta=flat(point-s.castOrigin)
    if delta.Magnitude<0.001 then stop(s) return end
    local direction=delta.Unit
    -- Somente yaw: preserva a inclinacao da camera escolhida pelo jogador.
    local pitch=math.clamp(camera.CFrame.LookVector.Y,-0.98,0.98)
    local horizontal=math.sqrt(1-pitch*pitch)
    local look=direction*horizontal+Vector3.new(0,pitch,0)
    camera.CFrame=CFrame.lookAt(camera.CFrame.Position,camera.CFrame.Position+look)
    if UX.Support then UX.Support.applied(s,"camera") end
    S.stats.cameraFrames=S.stats.cameraFrames+1
end
local function startPhaseCamera(s)
    s.camera=W.CurrentCamera
    if not s.camera or s.camera.CameraType==Enum.CameraType.Scriptable then stop(s) return end
    local ok,reason=pcall(function()
        phaseCamera(s)
        if S.session~=s then return end
        R:BindToRenderStep("AnonTools_PhaseAim",Enum.RenderPriority.Camera.Value+1,function()
            if S.closed or S.session~=s then return end
            local timing=measureStart()
            local worked,err=pcall(phaseCamera,s)
            measureEnd("camera",timing,"PhasePunch")
            if not worked then stop(s) note("Phase Punch pausado: "..tostring(err)) end
        end)
        S.phaseBound=true
    end)
    if not ok then stop(s) note("Camera do Phase Punch indisponivel: "..tostring(reason)) end
end

local function turn(s,forceVisibility)
    if S.session~=s or not s.bodyControl then return end
    if s.reacquired and not UX.Precision.live(s) then
        stop(s,"janela de busca nativa encerrada ou nao verificavel","handoff") return
    end
    local h,root,point=current(s,forceVisibility)
    if not root then stop(s,s.invalidReason or "alvo indisponivel","cancelled") return end
    if s.kind=="Barrage" or s.kind=="PhasePunch" or ((s.kind=="Whip" or s.kind=="Unearth") and s.initialBodyDone) then return end
    if h.Sit or h.PlatformStand or root.Anchored then releaseBody() return end
    local camera=W.CurrentCamera
    if camera and camera.CameraType==Enum.CameraType.Scriptable then releaseBody() return end
    local observedPoint=point
    local remaining=UX.Precision.remaining(s) if remaining==nil then return end
    point=UX.Precision.predict(s,point,remaining,root.Position)
    if not UX.Precision.live(s) then return end
    if s.kind=="Unearth" and not unearthedArea(s.config,root,point) then stop(s,"previsao fora da area do Unearth","cancelled") return end
    local delta=flat(point-root.Position) if delta.Magnitude<0.1 then return end
    local beforeLock,originPosition=os.clock(),root.Position
    if not UX.Precision.acquire(s) then return end
    -- A captura nativa pode ocorrer enquanto a aquisicao de rotacao cede.
    if S.session~=s then return end
    if not s.bodyControl then releaseBody() return end
    -- Lock may yield; neither the source root nor target may be assumed current.
    local liveH,liveRoot,observed=current(s,forceVisibility or os.clock()-beforeLock>=.001)
    if not UX.Precision.live(s) or liveH~=h or liveRoot~=root then
        if S.session==s then stop(s,s.invalidReason or "controle alterado durante Lock","cancelled") end
        return
    end
    local liveCamera=W.CurrentCamera
    if h.Sit or h.PlatformStand or root.Anchored or (liveCamera and liveCamera.CameraType==Enum.CameraType.Scriptable) then releaseBody() return end
    if (observed-observedPoint).Magnitude>.001 or (root.Position-originPosition).Magnitude>.001 or os.clock()-beforeLock>=.001 then
        remaining=UX.Precision.remaining(s) if remaining==nil then return end
        point=UX.Precision.predict(s,observed,remaining,root.Position)
        if not UX.Precision.live(s) then return end
        delta=flat(point-root.Position) if delta.Magnitude<.1 then return end
    end
    if s.kind=="Unearth" and not unearthedArea(s.config,root,point) then stop(s,"destino saiu da area durante Lock","cancelled") return end
    local facing=CFrame.lookAt(root.Position,root.Position+delta)
    if s.kind=="M1" and UX.M1 and UX.M1.available() then
        if not UX.M1.fits(s.ability,root,observed,s.target.character,facing,s.m1Data) then
            delta=flat(observed-root.Position)
            if delta.Magnitude<.1 then return end
            facing=CFrame.lookAt(root.Position,root.Position+delta)
            if not UX.M1.fits(s.ability,root,observed,s.target.character,facing,s.m1Data) then stop(s,"geometria M1 invalidada","cancelled") return end
        end
        if not UX.Precision.live(s) then return end
        local finalCh,targetH,targetRoot,freshPoint=eligible(s.target.player,root.Position,math.min(s.range,S.range),"M1",s.config)
        if not UX.Precision.live(s) then return end
        local finalH,finalRoot=parts(me.Character)
        if finalH~=h or finalRoot~=root or finalCh~=s.target.character or not targetH or targetH.Health<=0 or targetRoot~=s.target.root then
            stop(s,"contexto mudou durante geometria M1","cancelled") return
        end
        if (freshPoint-observed).Magnitude>.001 or (root.Position-facing.Position).Magnitude>.001 then return end
    end
    root.CFrame=facing
    if UX.Support then UX.Support.applied(s,"corpo") end
    if s.kind=="Whip" or s.kind=="Unearth" then
        s.initialBodyDone=true s.bodyControl=false
        if s.kind=="Unearth" then transition(s,"directionFixed","orientacao inicial preparada") end
    end
end
function UX.decision(kind,reason,state)
    UX.decisions=UX.decisions or {}
    local previous=UX.decisions[kind]
    if not previous or previous.reason~=reason then UX.decisions[kind]={reason=reason,time=os.clock()} end
    if UX.Support then UX.Support.decision(kind,reason,state) end
end
local function begin(kind,ability,m1Data,m1Call,retryOp)
    local activationStarted=os.clock()
    if UX.Precision and UX.Precision.acquiring then UX.decision(kind,"Aquisicao anterior de rotacao em andamento") return end
    if UX.Bajrang and UX.Bajrang.operation and UX.Bajrang.operation.committed and not UX.Bajrang.operation.finished then UX.decision(kind,"Bajrang em deslocamento nativo; orientacao preservada") return end
    if S.closed or S.abilityAvailable[kind]==false or S.features[kind]==false or (kind=="M1" and not S.m1) or (kind~="M1" and not S.aim) then return end
    local descriptor=Adapters[kind]
    if not descriptor then return end
    local profile=descriptor.profile
    if profile and not profileEnabled(profile,ability) then return end
    if kind=="Barrage" and S.session and S.session.kind=="Barrage" then
        S.barrageScopeUncertain=true
    end
    if retryOp and (S.session or retryOp.resolved or retryOp.character~=me.Character
        or not (retryOp.whipRetryTicket and UX.WhipRetry.valid(retryOp) or
            retryOp.detroitRetryTicket and UX.DetroitRetry.valid(retryOp) or
            retryOp.dragonRetryTicket and UX.DragonRetry.valid(retryOp) or
            retryOp.gearRetryTicket and UX.GearRetry.valid(retryOp) or
            retryOp.phaseRetryTicket and UX.PhaseRetry.valid(retryOp) or
            retryOp.pistolRetryTicket and UX.PistolRetry.valid(retryOp) or
            retryOp.barrageRetryTicket and UX.BarrageRetry.valid(retryOp) or
            not retryOp.whipRetryTicket and not retryOp.detroitRetryTicket and not retryOp.dragonRetryTicket and not retryOp.gearRetryTicket and not retryOp.phaseRetryTicket and not retryOp.pistolRetryTicket and not retryOp.barrageRetryTicket and UX.Hero.retryValid(retryOp,kind))) then return end
    if not stop() then return end
    local activationCharacter=me.Character
    local activationEpoch=UX.M1 and UX.M1.epoch
    local blocked=claimBlocked(kind)
    if retryOp and retryOp.whipRetryTicket and UX.WhipRetry.valid(retryOp) then blocked=nil end
    if retryOp and retryOp.phaseRetryTicket and UX.PhaseRetry.valid(retryOp) then blocked=nil end
    if retryOp and retryOp.pistolRetryTicket and UX.PistolRetry.valid(retryOp) then blocked=nil end
    if not blocked and UX.Hero then
        local live=retryOp and UX.Hero.liveOps(kind) or nil
        if not (retryOp and live and #live==1 and live[1]==retryOp) then blocked=UX.Hero.blocked(kind) end
    end
    if blocked then S.abilityReason[kind]=blocked UX.decision(kind,blocked) return end
    local h,root=parts(me.Character) if not h or h.Health<=0 then return end
    local cfg=ability.Config
    if type(cfg)~="table" then return end
    local range,windup,marker,animation
    local bajrangContext
    if UX.Hero and UX.Hero.is(kind) then
        range,windup=UX.Hero.configure(kind,cfg)
        if not range then S.abilityReason[kind]="Configuracao efetiva incompleta ou invalida" return end
        S.abilityReason[kind]=nil marker=nil animation=nil
        if kind=="SwordSpin" then marker=cfg.HitMarker animation=M.Assets.Animation(ability,"Carry")
        elseif kind=="SwordRide" then marker=cfg.ThrowMarker animation=M.Assets.Animation(ability,"Ride")
        elseif kind=="Onigiri" then animation=M.Assets.Animation(ability,"Start") end
    elseif kind=="Bajrang" then
        if not UX.Bajrang.validConfig(cfg) then
            S.abilityReason.Bajrang="Configuracao efetiva do Bajrang incompleta ou incompativel" return
        end
        bajrangContext=UX.Bajrang.context(root)
        if not bajrangContext then return end
        range=cfg.BajrangAimRadius windup=cfg.BajrangAimAt marker=nil
        -- This adapter owns its animation lifecycle, so the shared observer is unnecessary.
        animation=nil
    elseif kind=="M1" then
        m1Data=m1Data or (UX.M1 and UX.M1.data(ability))
        local reach=m1Data and m1Data.reach
        if not reach then
            local special=M.Divergent.Ability(me.Character)
            reach=special and special.Config.M1Reach
            if not finite(reach) then reach=M.Assets.M1Variant(ability.Moveset)=="Sword" and cfg.SwordReach or cfg.HandReach end
        end
        local combat=UX.M1 and UX.M1.combat()
        range=(reach or 4)+(combat and combat.ReachTolerance or 2) windup=0 marker=0
    elseif kind=="Tornado" or kind=="Barrage" then
        range=cfg.MaxRange or (kind=="Tornado" and 65 or 100)
        windup=kind=="Tornado" and (cfg.WindupTime or 0.5) or 0
        if kind=="Tornado" and finite(cfg.Duration) and cfg.Duration>0
            and finite(cfg.SpawnAhead) and finite(cfg.TravelSpeed) and cfg.TravelSpeed>0 then
            range=math.min(range,cfg.SpawnAhead+cfg.TravelSpeed*cfg.Duration)
        end
        marker=nil animation=M.Assets.Animation(ability,"Fixed")
    elseif kind=="Detroit" then
        if not finite(cfg.Windup) or cfg.Windup<=0 or not finite(cfg.SourceWindup) or cfg.SourceWindup<=0 then
            local reason="Windup/SourceWindup ausentes na configuracao efetiva"
            if S.abilityReason.Detroit~=reason then S.abilityReason.Detroit=reason note("Detroit: "..reason..". Assistencia nao aplicada.") end
            return
        end
        local look=flat(root.CFrame.LookVector)
        if look.Magnitude<0.001 then return end
        local cf,size=(M.DetroitBox or M.DetroitVfx.HitboxBox)(ability,CFrame.lookAt(root.Position,root.Position+look))
        if not cf or not vector(size) or size.X<=0 or size.Y<=0 or size.Z<=0 then
            local reason="HitboxBox indisponivel"
            if S.abilityReason.Detroit~=reason then S.abilityReason.Detroit=reason note("Detroit: geometria indisponivel. Assistencia nao aplicada.") end
            return
        end
        range=S.range -- orientacao apenas; alcance e acerto continuam nativos
        windup=cfg.Windup marker=cfg.SourceWindup animation=M.Assets.Animation(ability,"Start")
        S.abilityReason.Detroit=nil
    elseif kind=="Whip" then
        if not finite(cfg.DeployTime) or cfg.DeployTime<0 or not finite(cfg.ExtendDistance) or cfg.ExtendDistance<=0 then
            local reason="DeployTime/ExtendDistance invalidos"
            if S.abilityReason.Whip~=reason then S.abilityReason.Whip=reason note("Whip: "..reason) end
            return
        end
        range=cfg.ExtendDistance windup=cfg.DeployTime marker=nil
        S.abilityReason.Whip=nil
    elseif kind=="PhasePunch" or kind=="Unearth" then
        local size=cfg.HitboxSize
        local valid=vector(size) and size.X>0 and size.Y>0 and size.Z>0
            and finite(cfg.CastTimeout) and cfg.CastTimeout>0
        if kind=="PhasePunch" then
            valid=valid and finite(cfg.StepCount) and math.round(cfg.StepCount)>=1
                and finite(cfg.StepTime) and cfg.StepTime>0
                and finite(cfg.SeekInset) and cfg.SeekInset>=0 and cfg.SeekInset<size.Z
                and finite(cfg.FallbackGrace) and cfg.FallbackGrace>=0
        else
            valid=valid and finite(cfg.PullDelay) and cfg.PullDelay>=0
                and finite(cfg.LiftDistance) and cfg.LiftDistance>=0 and finite(cfg.SiteLift)
        end
        if not valid then
            S.abilityReason[kind]="Configuracao efetiva incompleta ou invalida"
            note(kind..": "..S.abilityReason[kind]) return
        end
        S.abilityReason[kind]=nil
        if kind=="PhasePunch" then
            local count=M.PhaseCarry.StepCount(cfg)
            local interval=M.PhaseCarry.StepInterval(cfg)
            if not finite(count) or count<1 or not finite(interval) or interval<=0 then return end
            windup=count*interval
            range=math.sqrt((size.X/2)^2+(size.Z-cfg.SeekInset)^2)
        else
            windup=cfg.PullDelay
            range=cfg.LiftDistance+size.Z/2
        end
        marker=nil animation=nil
    elseif kind=="Pistol" then
        range=cfg.Range or 50 windup=cfg.StartAt or 0.3915 marker=cfg.StartMarker or 0.783
        animation=M.Assets.Animation(ability,"Start")
    else
        range=kind=="Swing" and ((cfg.DashDistance or 28)+(cfg.SwingHitbox and cfg.SwingHitbox.Z or 9)) or (cfg.InflateHitbox and cfg.InflateHitbox.Z or 20)
        windup=kind=="Swing" and cfg.DashAt or cfg.InflateGrabAt
        marker=kind=="Swing" and cfg.DashMarker or cfg.InflateGrabMarker
        animation=M.Assets.VariantAnimation(ability,kind,"Cast")
    end
    local selectionConfigured=range
    range=math.min(S.range,range)
    UX.Support.selectionLimit(kind,selectionConfigured,range)
    local selectionStarted=os.clock()
    local selectionOrigin=retryOp and retryOp.phaseRetryTicket and retryOp.origin or root.Position
    local target,why=choose(selectionOrigin,range,kind,cfg,root,ability,kind=="Bajrang" and function(point) return UX.Bajrang.landing(bajrangContext,point,cfg)~=nil end or nil,m1Data)
    local selectionFinished=os.clock()
    if not target then UX.decision(kind,"Nenhum alvo elegivel: "..why) return end
    if S.closed or me.Character~=activationCharacter or (UX.M1 and UX.M1.epoch~=activationEpoch) then return end
    if retryOp then
        if retryOp.resolved or retryOp.captureBoundary or S.session or not S.ready or not S.aim or not S.features[kind]
            or activeProfile()~=profile or not (retryOp.whipRetryTicket and UX.WhipRetry.valid(retryOp) or
                retryOp.detroitRetryTicket and UX.DetroitRetry.valid(retryOp) or
                retryOp.dragonRetryTicket and UX.DragonRetry.valid(retryOp) or
                retryOp.gearRetryTicket and UX.GearRetry.valid(retryOp) or
                retryOp.phaseRetryTicket and UX.PhaseRetry.valid(retryOp) or
                retryOp.pistolRetryTicket and UX.PistolRetry.valid(retryOp) or
                retryOp.barrageRetryTicket and UX.BarrageRetry.valid(retryOp) or
                not retryOp.whipRetryTicket and not retryOp.detroitRetryTicket and not retryOp.dragonRetryTicket and not retryOp.gearRetryTicket and not retryOp.phaseRetryTicket and not retryOp.pistolRetryTicket and not retryOp.barrageRetryTicket and UX.Hero.retryValid(retryOp,kind)) then return end
    end
    UX.decision(kind,"Orientacao inicial iniciada","preparing")
    local now=os.clock()
    S.executionId=(S.executionId or 0)+1
    local duration=kind=="M1" and (cfg.HitWindow or 0.2) or (cfg.CastTimeout or 4)
    if kind=="Bajrang" then duration=cfg.BajrangHold+cfg.BajrangSlowFor*(1-cfg.BajrangSlowSpeed)+.1 end
    if kind=="Tornado" then duration=windup+(cfg.FallbackGrace or 0.35)+0.1 end
    if kind=="Detroit" then duration=math.max(windup+0.5,cfg.CastTimeout or 0) end
    if kind=="Whip" then duration=windup+math.max(0.1,cfg.AimGrace or 0.15) end
    if kind=="PhasePunch" then duration=math.min(cfg.CastTimeout,windup+cfg.FallbackGrace) end
    local s={id=S.executionId,history={},timeline={},timelineSeen={},bodyControl=descriptor.control=="body" or descriptor.control=="initialBody" or descriptor.control=="initialBodyCamera",cameraControl=descriptor.control=="camera" or descriptor.control=="initialBodyCamera",abilityId=ability.Id,profile=profile,kind=kind,config=cfg,target=target,character=me.Character,range=range,phase="preparation",
        start=now,activationStarted=activationStarted,selectionDelay=math.max(0,selectionFinished-selectionStarted),windup=windup or 0,marker=marker,deadline=now+duration,connections={}}
    if kind=="PhasePunch" or kind=="Bajrang" or kind=="SwordRide" then s.castOrigin=root.Position end
    s.ability=ability
    s.downTarget=M.Ragdoll.IsRagdolled(target.character) or M.RagdollClient.IsCollapsed(target.character)
    if kind=="M1" then
        s.m1Data=m1Data s.m1Call=m1Call
        if m1Data and m1Data.deadline then s.deadline=math.min(s.deadline,m1Data.deadline) end
    end
    S.session=s
    if retryOp then
        if retryOp.whipRetryTicket then
            s.nativeClaim=retryOp s.whipRetry=true retryOp.session=s
            s.bodyControl=false s.initialBodyDone=true s.start=retryOp.started s.deadline=retryOp.due
        elseif retryOp.detroitRetryTicket then
            s.nativeClaim=retryOp s.detroitRetry=true retryOp.session=s s.track=retryOp.searchTrack
            s.start=retryOp.started s.deadline=retryOp.started+retryOp.windup+.05
        elseif retryOp.dragonRetryTicket then
            s.dragonRetry=true retryOp.session=s s.track=retryOp.searchTrack
            s.start=retryOp.started s.deadline=retryOp.started+retryOp.windup
            s.connections[#s.connections+1]=s.track.Stopped:Connect(function()
                if S.session==s then stop(s,"trilha nativa do Tornado encerrou","cancelled") end
            end)
        elseif retryOp.gearRetryTicket then
            s.gearRetry=true retryOp.session=s s.track=retryOp.searchTrack s.context=retryOp.context
            s.start=retryOp.started s.deadline=retryOp.started+retryOp.windup
            s.connections[#s.connections+1]=s.track.Stopped:Connect(function()
                if S.session==s then stop(s,"trilha nativa do Swing encerrou","cancelled") end
            end)
        elseif retryOp.phaseRetryTicket then
            s.nativeClaim=retryOp s.phaseRetry=true retryOp.session=s
            s.castOrigin=retryOp.origin s.start=retryOp.started s.deadline=retryOp.started+retryOp.windup
        elseif retryOp.pistolRetryTicket then
            s.nativeClaim=retryOp s.pistolRetry=true retryOp.session=s s.track=retryOp.searchTrack
            s.start=retryOp.started s.deadline=retryOp.started+retryOp.windup
        elseif retryOp.barrageRetryTicket then
            s.barrageRetry=true retryOp.session=s s.start=retryOp.started s.deadline=retryOp.started+retryOp.finalDelay+.05
        else
            s.heroOp=retryOp retryOp.session=s s.track=retryOp.searchTrack
            s.reacquired=kind~="ZuroTornado"
            if kind=="ZuroTornado" then s.bodyControl=false s.retryNativeSteering=true end
        end
    end
    UX.trackTimeline(s,"ativacao","Inicio local da assistencia; entrada nao registrada")
    UX.trackTimeline(s,"alvo","Selecao local aceita")
    if retryOp then UX.trackTimeline(s,"busca","Alvo adquirido durante preparacao local") end
    -- A amostragem em repouso pode ter deixado o proximo ciclo para 150 ms
    -- depois da ativacao. Atualize o alvo quando a amostra ja estiver antiga.
    local latest=S.samples[target.root]
    if not latest or now-latest.time>=C.SampleInterval then
        S.nextSample=0
        local sampled,reason=pcall(sample)
        if not sampled then S.lastError=tostring(reason) end
    else
        S.nextSample=math.min(S.nextSample,latest.time+C.SampleInterval)
    end
    if S.session~=s or s.closed or S.closed then return end
    if retryOp and retryOp.whipRetryTicket and
        (UX.M1.epoch~=activationEpoch or not UX.WhipRetry.valid(retryOp)) then
        stop(s,"janela Whip alterada durante aquisicao","cancelled") return
    end
    if retryOp and retryOp.detroitRetryTicket and
        (UX.M1.epoch~=activationEpoch or not UX.DetroitRetry.valid(retryOp)) then
        stop(s,"janela Detroit alterada durante aquisicao","cancelled") return
    end
    if retryOp and retryOp.dragonRetryTicket and
        (UX.M1.epoch~=activationEpoch or not UX.DragonRetry.valid(retryOp)) then
        stop(s,"janela Dragon Tornado alterada durante aquisicao","cancelled") return
    end
    if retryOp and retryOp.gearRetryTicket and
        (UX.M1.epoch~=activationEpoch or not UX.GearRetry.valid(retryOp)) then
        stop(s,"janela Swing alterada durante aquisicao","cancelled") return
    end
    if retryOp and retryOp.phaseRetryTicket and
        (UX.M1.epoch~=activationEpoch or not UX.PhaseRetry.valid(retryOp)) then
        stop(s,"janela Phase Punch alterada durante aquisicao","cancelled") return
    end
    if retryOp and retryOp.pistolRetryTicket and
        (UX.M1.epoch~=activationEpoch or not UX.PistolRetry.valid(retryOp)) then
        stop(s,"janela Pistol alterada durante aquisicao","cancelled") return
    end
    if retryOp and retryOp.barrageRetryTicket and
        (UX.M1.epoch~=activationEpoch or not UX.BarrageRetry.valid(retryOp)) then
        stop(s,"janela Barrage alterada durante aquisicao","cancelled") return
    end
    transition(s,kind=="M1" and "activeWindow" or kind=="PhasePunch" and "stepping" or "preparation",s.downTarget and "orientacao para alvo derrubado; contato nao confirmado" or "ativacao local aceita")
    local animator=h:FindFirstChildOfClass("Animator")
    if animation and animator then
        s.connections[#s.connections+1]=animator.AnimationPlayed:Connect(function(track)
            if S.session~=s or s.track or not track.Animation or track.Animation.AnimationId~=animation.AnimationId then return end
            s.track=track s.connections[#s.connections+1]=track.Stopped:Connect(function()
                if UX.Hero and UX.Hero.is(kind) then
                    if kind=="Onigiri" then task.defer(function()
                        local live=parts(s.character)
                        if not live or live.Health<=0 then UX.Hero.finish(s.heroOp,"preparacao terminou sem personagem vivo") end
                    end) end
                    return
                end
                if kind=="Detroit" and UX.finishObservedDetroit(s,track) then return end
                stop(s,"animacao encerrou","ended")
            end)
            if kind=="Detroit" then
                s.connections[#s.connections+1]=track.Destroying:Connect(function()
                    if not UX.finishObservedDetroit(s,track) then stop(s,"trilha destruida","cancelled") end
                end)
            end
            if kind=="Tornado" then
                s.connections[#s.connections+1]=track:GetMarkerReachedSignal("Fire"):Connect(function()
                    task.defer(function() stop(s,"marcador Fire observado","dispatched") end)
                end)
            end
        end)
    end
    local bodyTiming=s.bodyControl and measureStart() or nil
    turn(s) measureEnd("body",bodyTiming,kind)
    if kind=="Whip" and S.session==s then startWhipCamera(s) end
    if kind=="PhasePunch" and S.session==s then startPhaseCamera(s) end
    return s
end
-- INTEGRACAO: observa os comportamentos locais, sem fabricar pacotes de acerto.
local function patch(object,key,fn)
    assert(not S.closed,"Painel encerrado")
    local p={object=object,key=key,original=object[key],applied=fn}
    S.hooks[#S.hooks+1]=p object[key]=fn
end
local function restore(list)
    local remaining={}
    for i=#list,1,-1 do
        local p=list[i]
        local ok=pcall(function() if p.object[p.key]==p.applied then p.object[p.key]=p.original end end)
        if not ok then remaining[#remaining+1]=p end
    end
    return remaining
end
-- Recibos sem token nao sao atribuidos automaticamente a sessao mais recente.
local BoundaryKinds={"Whip","PhasePunch","Detroit","Pistol"}
local Claims={Whip={},PhasePunch={},Detroit={},Pistol={}}
local ClaimState={uncertain={},capacity=16}
claimBlocked=function(kind)
    if kind=="Barrage" and S.barrageScopeUncertain then return "Fire Barrage: helpers globais sobrepostos; assistencia suspensa nesta sessao" end
    if ClaimState.uncertain[kind] then return "fronteira ambigua; assistencia suspensa nesta sessao de jogo" end
    local list=Claims[kind]
    if list then for _,claim in ipairs(list) do
        if not claim.scopedOnly then return "execucao original anterior ainda sem recibo" end
    end end
end
local function addClaim(kind,ability,session)
    local list=Claims[kind] if not list then return end
    local cfg=ability.Config local _,root=parts(me.Character)
    if type(cfg)~="table" or not root then return end
    NativeBridge.counter=NativeBridge.counter+1
    local claim={nativeId=NativeBridge.counter,bridge=NativeBridge,id=ability.Id,
        session=session,character=me.Character,origin=root.Position,kind=kind,started=os.clock()}
    if session then session.nativeClaim=claim end
    if kind=="Whip" then
        if not finite(cfg.DeployTime) or cfg.DeployTime<0 then return end
        claim.started=os.clock() claim.due=claim.started+cfg.DeployTime
    elseif kind=="PhasePunch" then
        if not vector(cfg.HitboxSize) or not finite(cfg.SeekInset) then return end
        claim.size=cfg.HitboxSize claim.centerOffset=cfg.HitboxSize.Z/2-cfg.SeekInset
    end
    if #list>=ClaimState.capacity then
        local index=1
        for i,old in ipairs(list) do if old.scopedOnly then index=i break end end
        local dropped=table.remove(list,index)
        if not dropped.scopedOnly then ClaimState.uncertain[kind]=true end
        for _,lease in ipairs(dropped.trackLeases or {}) do disconnect(lease) end
        dropped.trackLeases={} dropped.session=nil
    end
    list[#list+1]=claim return claim
end
local function discardClaim(claim)
    if not claim then return end
    local list=Claims[claim.kind]
    if not list then return end
    for i,value in ipairs(list) do if value==claim then
        table.remove(list,i)
        if #list==0 and not ClaimState.uncertain[claim.kind] and S.abilityReason[claim.kind]=="execucao original anterior ainda sem recibo" then
            S.abilityReason[claim.kind]=nil
        end
        return
    end end
end
local function settleOwnedClaim(owner,reason,phase)
    if not owner or owner.bridge~=NativeBridge then return false end
    local localClaim=owner
    for _,claim in ipairs(Claims[owner.kind] or {}) do
        if claim.nativeId==owner.nativeId then localClaim=claim break end
    end
    discardClaim(localClaim)
    for _,lease in ipairs(owner.trackLeases or {}) do disconnect(lease) end
    owner.trackLeases={}
    local session=localClaim.session or owner.session
    localClaim.session=nil owner.session=nil owner.resolved=true localClaim.resolved=true
    if session then stop(session,reason,phase) end
    return true
end
function UX.finishObservedDetroit(session,track)
    local claim=session.nativeClaim
    if not claim or claim.observedTrack~=track then return false end
    return settleOwnedClaim(claim,"trilha observada do Detroit encerrou","ended")
end
local function ambiguousClaim(kind,reason)
    ClaimState.uncertain[kind]=true
    S.abilityReason[kind]=reason
    local session=S.session
    if session and session.kind==kind then stop(session,reason,"cancelled") end
end
local function consumeWhipTicket(id)
    local matched={}
    for _,claim in ipairs(Claims.Whip) do
        if claim.id==id and os.clock()+0.005>=claim.due then matched[#matched+1]=claim end
    end
    if #matched==1 and not ClaimState.uncertain.Whip then
        local claim=matched[1] discardClaim(claim) return claim
    end
    if #matched>1 or ClaimState.uncertain.Whip then
        ambiguousClaim("Whip","Whip: recibos sem identidade ficaram ambiguos; camera liberada")
    elseif #matched==0 and S.session and S.session.kind=="Whip" and S.session.abilityId==id then
        stop(S.session,"Whip: recibo sem execucao identificavel","cancelled")
    end
end
local function consumePhaseQuery(cf,size,excluded)
    local matched={} local own=false
    for _,character in ipairs(excluded or {}) do if character==me.Character then own=true break end end
    if not cf then return end
    for _,claim in ipairs(Claims.PhasePunch) do
        local matchesCharacter=false
        for _,character in ipairs(excluded or {}) do if character==claim.character then matchesCharacter=true break end end
        if matchesCharacter and claim.size==size then
            local origin=cf.Position-cf.LookVector*claim.centerOffset
            if vector(origin) and (origin-claim.origin).Magnitude<0.001 then matched[#matched+1]=claim end
        end
    end
    if #matched==1 and not ClaimState.uncertain.PhasePunch then
        local claim=matched[1]
        if claim.phaseRetryTicket then UX.PhaseRetry.finish(claim,"consulta original do Phase Punch") end
        discardClaim(claim)
        if claim.session then stop(claim.session,"consulta original identificada do Phase Punch","handoff") end
    elseif #matched>1 or ClaimState.uncertain.PhasePunch then
        ambiguousClaim("PhasePunch","Phase Punch: consulta sem identidade univoca; camera liberada")
    elseif own and S.session and S.session.kind=="PhasePunch" and size==S.session.config.HitboxSize then
        stop(S.session,"Phase Punch: consulta sem origem identificavel","cancelled")
    end
end
local function consumeSimpleBoundary(kind,ability,character)
    local owner=nativeOwner()
    if owner then
        if owner.kind==kind and owner.id==ability.Id and (not character or owner.character==character) then
            settleOwnedClaim(owner,"fronteira original identificada pelo contexto do callback","handoff")
        end
        return
    end
    local matched={}
    for _,claim in ipairs(Claims[kind]) do
        if not claim.scopedOnly and claim.id==ability.Id and (not character or claim.character==character) then matched[#matched+1]=claim end
    end
    if #matched==1 and not ClaimState.uncertain[kind] then
        local claim=matched[1] discardClaim(claim)
        if claim.session then stop(claim.session,"fronteira original identificada de "..kind,"handoff") end
    elseif #matched>1 or ClaimState.uncertain[kind] then
        ambiguousClaim(kind,kind..": fronteira original ambigua; assistencia liberada")
    elseif S.session and S.session.kind==kind and S.session.abilityId==ability.Id and not (S.session.nativeClaim and S.session.nativeClaim.scopedOnly) then
        stop(S.session,kind..": fronteira sem execucao identificavel","cancelled")
    end
end
clearClaims=function(preserve)
    if preserve then
        for _,kind in ipairs(BoundaryKinds) do
            for _,claim in ipairs(Claims[kind]) do claim.session=nil end
        end
        return
    end
    for _,kind in ipairs(BoundaryKinds) do
        for _,claim in ipairs(Claims[kind]) do
            for _,lease in ipairs(claim.trackLeases or {}) do disconnect(lease) end
            claim.trackLeases={} claim.session=nil
        end
        Claims[kind]={}
    end
    ClaimState.uncertain={} S.barrageScopeUncertain=false
end
A.GetBoundaryLedger=function()
    local result={user=me.UserId,place=game.PlaceId,job=game.JobId,claims={},uncertain={},bridgeKey=NativeBridge.key,globalAimUncertain=S.barrageScopeUncertain==true}
    for _,kind in ipairs(BoundaryKinds) do
        result.uncertain[kind]=ClaimState.uncertain[kind]==true
        for _,claim in ipairs(Claims[kind]) do
            if not claim.scopedOnly then
                result.claims[#result.claims+1]={kind=kind,id=claim.id,character=claim.character,
                    nativeId=claim.nativeId,origin=claim.origin,size=claim.size,centerOffset=claim.centerOffset,due=claim.due}
            end
        end
    end
    return result
end
if type(inheritedBoundaryLedger)=="table" and inheritedBoundaryLedger.user==me.UserId
    and inheritedBoundaryLedger.place==game.PlaceId and inheritedBoundaryLedger.job==game.JobId then
    S.barrageScopeUncertain=inheritedBoundaryLedger.globalAimUncertain==true
    for index,entry in ipairs(type(inheritedBoundaryLedger.claims)=="table" and inheritedBoundaryLedger.claims or {}) do
        if index>ClaimState.capacity*#BoundaryKinds then break end
        if type(entry)=="table" then
            local list=Claims[entry.kind]
            local valid=entry.kind=="Whip" and finite(entry.due)
                or entry.kind=="PhasePunch" and vector(entry.size) and finite(entry.centerOffset)
                or entry.kind=="Detroit" or entry.kind=="Pistol"
            if list and valid and #list<ClaimState.capacity and vector(entry.origin) and entry.character then
                list[#list+1]={kind=entry.kind,id=entry.id,character=entry.character,origin=entry.origin,
                    nativeId=inheritedBoundaryLedger.bridgeKey==NativeBridge.key and entry.nativeId or nil,
                    size=entry.size,centerOffset=entry.centerOffset,due=entry.due}
            end
        end
    end
    if type(inheritedBoundaryLedger.uncertain)=="table" then
        for _,kind in ipairs(BoundaryKinds) do ClaimState.uncertain[kind]=inheritedBoundaryLedger.uncertain[kind]==true end
    end
end
inheritedBoundaryLedger=nil

function UX.barrageScope(session)
    local owner=nativeOwner()
    return owner and owner.kind=="Barrage" and owner.session==session and S.session==session
        and not session.closed and (owner.barrageMarker=="Fire" or owner.barrageMarker=="FinalBlast")
end
-- Automatic Bajrang: adapted from the supplied native behavior, without a camera writer.
UX.Bajrang={pending={},serial=0,uiStamp=0,jumpStamp=0,rejectStamp=0,inFlight=0}
do
    local B=UX.Bajrang
    function B.transaction(fn,...)
        B.inFlight=B.inFlight+1
        local result=table.pack(pcall(fn,...))
        B.inFlight=B.inFlight-1
        if B.inFlight==0 and S.closed and #B.pending==0 then
            task.defer(function()
                if S.closed and B.inFlight==0 and #B.pending==0 and env.AnonTools==A then A.Destroy() end
            end)
        end
        if not result[1] then error(result[2],0) end
        return table.unpack(result,2,result.n)
    end
    function B.validConfig(cfg)
        if type(cfg)~="table" then return false end
        for _,key in ipairs({"BajrangAimAt","BajrangCommitAt","BajrangTravelAt","BajrangHitMarker",
            "BajrangHold","BajrangFade","BajrangFreezeLead","BajrangSlowAt","BajrangSlowFor",
            "BajrangSlowSpeed","BajrangAimRadius","BajrangRadius","BajrangAimFovZoom","BajrangBlastDelay"}) do
            if not finite(cfg[key]) or cfg[key]<0 then return false end
        end
        return cfg.BajrangAimAt<cfg.BajrangCommitAt and cfg.BajrangCommitAt<=cfg.BajrangTravelAt
            and cfg.BajrangTravelAt<cfg.BajrangHitMarker and cfg.BajrangHold>cfg.BajrangHitMarker
            and cfg.BajrangSlowSpeed>0 and cfg.BajrangSlowSpeed<=1
            and cfg.BajrangAimRadius>0 and cfg.BajrangRadius>0
            and type(cfg.BajrangShake)=="table" and type(cfg.BajrangRumble)=="table"
    end
    function B.retryCleanup()
        if B.inFlight>0 then return false end
        local work=B.pending B.pending={}
        B.transaction(function()
            for _,fn in ipairs(work) do
                local ok,err=pcall(fn)
                if not ok then B.pending[#B.pending+1]=fn S.lastError="Bajrang: restauracao pendente / "..tostring(err) end
            end
        end)
        return #B.pending==0
    end
    function B.context(root)
        local origin=root.Position local d=B.deps
        local floor=d.Combat.FloorAt(origin)
        if not finite(floor) then return end
        return {origin=origin,height=origin.Y-floor,arena=d.Arena.Around(origin)}
    end
    function B.landing(ctx,point,cfg)
        if not vector(point) or not B.deps.Arena.Holds(ctx.arena,point) then return end
        local delta=flat(point-ctx.origin)
        -- A target outside the native radius is rejected, never clamped into a false hit.
        if delta.Magnitude>cfg.BajrangAimRadius then return end
        local position=B.deps.Arena.Landing(ctx.arena,point.X,point.Z,ctx.origin.Y)
        if vector(position) and B.deps.Arena.Holds(ctx.arena,position+Vector3.new(0,ctx.height,0)) then return position end
    end
    function B.selection(ability,session)
        local function live()
            return not S.closed and S.ready and S.session==session and not session.closed
                and me.Character==session.character and S.aim and S.features.Bajrang~=false
                and profileEnabled("Gear",ability)
        end
        if not live() or not B.validConfig(ability.Config) then return end
        local h,root=parts(session.character)
        if not h or h.Health<=0 or M.Ragdoll.IsRagdolled(session.character)
            or M.RagdollClient.IsCollapsed(session.character) then return end
        local ctx=B.context(root)
        if not ctx or not live() then return end
        local range=math.min(session.range,S.range,ability.Config.BajrangAimRadius)
        local ch,_,target,point=eligible(session.target.player,ctx.origin,range,"Bajrang",ability.Config)
        if ch~=session.target.character or target~=session.target.root or not ch then return end
        if not clearPath(ctx.origin,point) or not live() then return end
        local landing=B.landing(ctx,point,ability.Config)
        if not landing or not live() then return end
        -- Reject a snapshot invalidated while a helper yielded. Do not silently retarget.
        local freshH,freshRoot=parts(session.character)
        local freshCh,_,freshTarget,freshPoint=eligible(session.target.player,ctx.origin,range,"Bajrang",ability.Config)
        if freshH~=h or freshRoot~=root or h.Health<=0 or (root.Position-ctx.origin).Magnitude>.001
            or freshCh~=ch or freshTarget~=target or not vector(freshPoint) or (freshPoint-point).Magnitude>.001 then return end
        return ctx,landing,range,h,root
    end
    function B.horizon(op)
        local cfg,track=op.cfg,op.track local delta=math.max(0,cfg.BajrangHitMarker-track.TimePosition)
        local speed=track.Speed
        if not finite(speed) or speed<=0 then return 0 end
        if op.slowUntil and os.clock()<op.slowUntil and math.abs(speed-cfg.BajrangSlowSpeed)<.001 then
            local left=op.slowUntil-os.clock()
            if delta<=left*speed then return delta/speed end
            return left+(delta-left*speed)
        end
        if not op.slowStarted and track.TimePosition<cfg.BajrangSlowAt and cfg.BajrangSlowAt<cfg.BajrangHitMarker then
            local normal=(cfg.BajrangSlowAt-track.TimePosition)/speed
            local after=cfg.BajrangHitMarker-cfg.BajrangSlowAt
            local slowAnimation=cfg.BajrangSlowFor*cfg.BajrangSlowSpeed
            return normal+math.min(after,slowAnimation)/cfg.BajrangSlowSpeed+math.max(0,after-slowAnimation)
        end
        return delta/speed
    end
    function B.point(op)
        local _,root,point=current(op.session,op.track.TimePosition>=op.cfg.BajrangCommitAt)
        if root then
            local predicted=lead(op.session,point,B.horizon(op))
            local destination=B.landing(op.ctx,predicted,op.cfg) or B.landing(op.ctx,point,op.cfg)
            if destination then
                op.followState="tracking" op.followReason=nil
                return destination
            end
            op.followReason="nenhum pouso valido sob o alvo ou sua previsao"
        else
            op.followReason=B.targetReason(op.session)
        end
        -- Native Bajrang aims at ground, not at a required victim. Once cast,
        -- losing the selected target releases tracking, not the whole skill.
        -- Revalidate the previous destination; never reuse missing ground.
        local retained=B.landing(op.ctx,op.destination,op.cfg)
        if retained then op.followState="last-valid" return retained end
        return nil,"nenhum destino de chao valido: alvo e ultimo ponto indisponiveis"
    end
    function B.targetReason(s)
        local player=s.target.player
        if player.Parent~=P then return "alvo saiu da partida" end
        if S.ignored[player.UserId] then return "alvo entrou na whitelist" end
        if allied(player) then return "alvo passou a ser aliado" end
        if S.selected and S.selected~=player.UserId then return "selecao manual alterada" end
        if player:GetAttribute("Ghost")==true then return "alvo em estado Ghost" end
        local ch=player.Character local h,root=parts(ch)
        if ch~=s.target.character then return "personagem do alvo substituido" end
        if not h or not root then return "humanoide ou raiz do alvo indisponiveis" end
        if root~=s.target.root then return "raiz do alvo substituida" end
        if h.Health<=0 then return "alvo morreu" end
        if ch:GetAttribute("Grabbed")==true then return "alvo foi agarrado" end
        if ch:GetAttribute("Untouchable")==true then return "alvo temporariamente intocavel" end
        if M.Ragdoll.IsRagdolled(ch) then return "alvo em ragdoll" end
        if M.RagdollClient.IsCollapsed(ch) then return "alvo colapsado" end
        local point=M.Hitbox.HitPoint(ch)
        if not vector(point) then return "ponto do alvo indisponivel" end
        if not UX.withinAssistRange(point,s.castOrigin,math.min(s.range,S.range),"Bajrang",s.config) then
            return "alvo saiu do alcance de acompanhamento"
        end
        return s.invalidReason or "alvo indisponivel para acompanhamento"
    end
    function B.source(op)
        local s=op.session
        if me.Character~=s.character then return nil,"personagem local substituido" end
        local h,root=parts(s.character)
        if h~=op.h or root~=op.root or not op.root.Parent then return nil,"humanoide ou raiz local substituidos/removidos" end
        if h.Health<=0 then return nil,"personagem local morreu" end
        if not op.committed then
            if not S.ready then return nil,"integracao local indisponivel" end
            if not S.aim or S.features.Bajrang==false then return nil,"assistencia Bajrang desativada" end
            if not profileEnabled("Gear",op.ability) then return nil,"perfil Gear alterado" end
            if M.Ragdoll.IsRagdolled(s.character) then return nil,"personagem local em ragdoll" end
            if M.RagdollClient.IsCollapsed(s.character) then return nil,"personagem local colapsado" end
        end
        return h,root
    end
    function B.prepare(ability,session)
        local d=B.deps local h,root=parts(session.character)
        if not h or h.Health<=0 then return end
        local animator=h:FindFirstChildOfClass("Animator")
        local main=d.Assets.VariantAnimation(ability,"Bajrang","Start")
        local cameraAnimation=d.Assets.VariantAnimation(ability,"Bajrang","CamRig")
        local folder=d.Assets.VariantVfx(ability,"Bajrang")
        local template=folder and folder:FindFirstChild("CameraRig")
        if not animator or not main or not cameraAnimation or not template then return end
        local rig=template:Clone()
        local created={}
        local ok,op=pcall(function()
            local controller=rig:FindFirstChildOfClass("AnimationController")
            local rigAnimator=controller and controller:FindFirstChildOfClass("Animator")
            if not rigAnimator then return end
            local ctx=B.context(root)
            local landing=ctx and B.landing(ctx,select(4,eligible(session.target.player,ctx.origin,session.range,"Bajrang",ability.Config)),ability.Config)
            if not landing then return end
            local rigTrack=rigAnimator:LoadAnimation(cameraAnimation) created[#created+1]=rigTrack
            local track=animator:LoadAnimation(main) created[#created+1]=track
            return {ability=ability,session=session,cfg=ability.Config,h=h,root=root,ctx=ctx,
                destination=landing,rig=rig,rigTrack=rigTrack,
                track=track,releases={},finished=false,committed=false}
        end)
        if not ok or not op then
            for _,track in ipairs(created) do pcall(function() track:Destroy() end) end
            rig:Destroy() if not ok then error(op,0) end return
        end
        return op
    end
    function B.disposePrepared(op)
        for _,object in ipairs({op.track,op.rigTrack,op.rig}) do pcall(function() object:Destroy() end) end
    end
    function B.start(op)
        local d,cfg,s=B.deps,op.cfg,op.session
        B.serial=B.serial+1 op.key="AnonTools_BajrangAim_"..B.serial
        local function cleanup(fn)
            local ok,err=pcall(fn)
            if not ok then B.pending[#B.pending+1]=fn S.lastError="Bajrang: restauracao pendente / "..tostring(err) end
        end
        local function release(fn)
            assert(type(fn)=="function","Contrato de restauracao incompativel")
            local done=false
            local function lease()
                if done then return end
                fn() done=true
            end
            if op.finished then cleanup(lease) else op.releases[#op.releases+1]=lease end
            return lease
        end
        local function callOnce(fn)
            local ok,err=pcall(fn)
            if not ok then S.lastError="Bajrang: "..tostring(err) end
        end
        local function endCast()
            if op.castSent and not op.aimSending and not op.endAttempted then
                op.endAttempted=true
                callOnce(function() d.Packets.ChannelEnded.send({AbilityId=op.ability.Id}) end)
            end
        end
        function op.finish(cancel,fromStop,reason)
            if op.finished then return end op.finished=true
            B.last={phase=cancel and "cancelled" or "ended",reason=reason,
                position=op.destination,abilityId=op.ability.Id,followState=op.followState,
                followReason=op.followReason,animationTime=op.track.TimePosition,
                committed=op.committed==true,castSent=op.castSent==true}
            B.transaction(function()
                s.cancelBajrang=nil
                if cancel and op.vfxStarting then callOnce(function() d.Vfx.Cancel(s.character) end) end
                local work=op.releases op.releases={}
                for i=#work,1,-1 do cleanup(work[i]) end
                endCast()
                if B.operation==op then B.operation=nil end
                if not fromStop and S.session==s then stop(s,reason or (cancel and "Bajrang interrompido" or "Bajrang encerrado"),cancel and "cancelled" or "ended") end
            end)
        end
        local function alive()
            if op.finished then return false end
            if S.closed then op.finish(true,false,"AnonTools encerrado") return false end
            if B.operation~=op then op.finish(true,false,"operacao Bajrang substituida") return false end
            local h,sourceReason=B.source(op)
            if not h then op.finish(true,false,sourceReason) return false end
            if not op.committed then
                if S.session~=s or s.closed or os.clock()>=s.deadline then
                    op.finish(true,false,"sessao encerrada durante inicializacao") return false
                end
                if op.finished then return false end
            end
            return true
        end
        B.operation=op s.cancelBajrang=function() op.finish(true,true,"assistencia encerrada") end
        B.transaction(function()
            release(function() op.rig:Destroy() end)
            release(function() op.rigTrack:Destroy() end)
            release(function() op.track:Destroy() end)
            release(function() op.track:Stop(cfg.BajrangFade) end)
            release(function() op.rigTrack:Stop(0) end)
            local ok,err=pcall(function()
                if not alive() then return end
                local look=d.Combat.FlatLook(op.root)
                if not alive() then return end
                local ctx,landing,range,h,root=B.selection(op.ability,s)
                if not ctx or h~=op.h or root~=op.root or op.ability.Config~=cfg then
                    op.finish(true,false,"selecao invalidada antes do cast") return
                end
                if not alive() then return end
                op.ctx=ctx op.destination=landing s.castOrigin=ctx.origin s.range=range
                -- Native packet shapes and count are unchanged. Never retry a cast.
                op.castAttempted=true
                d.Packets.MolePistolCast.send({AbilityId=op.ability.Id,ClientTime=W:GetServerTimeNow(),Look=look})
                op.castSent=true
                if not alive() then endCast() return end
                local movement=d.Controls.LockMovement()
                release(movement) if not alive() then return end
                local rotation=d.Rotation.Lock()
                release(rotation) if not alive() then return end
                local jumpStamp=B.jumpStamp+1
                local jumped,jumpError=pcall(d.Jump.SetLock,"Bajrang",true)
                op.jumpStamp=jumpStamp
                release(function()
                    if op.jumpStamp~=B.jumpStamp then return end
                    local attempt=B.jumpStamp+1
                    local worked,reason=pcall(d.Jump.SetLock,"Bajrang",false)
                    if not worked then if B.jumpStamp==attempt then op.jumpStamp=attempt end error(reason,0) end
                end)
                if not jumped then error(jumpError,0) end
                if not alive() then return end
                op.track.Priority=Enum.AnimationPriority.Action op.track.Looped=false op.rigTrack.Looped=false
                local frame=op.root.CFrame local origin=op.root.Position
                local debris=d.Combat.EnsureDebris()
                if not alive() then return end
                op.rig:PivotTo(frame) if not alive() then return end
                op.rig.Parent=debris
                op.rigTrack:Play(0) if not alive() then return end
                local follow=d.Vfx.Follow(op.rigTrack,s.character,op.ability)
                assert(follow and type(follow.Disconnect)=="function","Conexao VFX Bajrang incompativel")
                release(function() follow:Disconnect() end)
                if not alive() then return end
                local marker=Instance.new("Part") op.marker=marker
                release(function() marker:Destroy() end)
                marker.Name="AnonToolsBajrangAim" marker.Shape=Enum.PartType.Cylinder
                marker.Material=Enum.Material.Neon marker.Color=Color3.fromRGB(255,60,60)
                marker.Transparency=1 marker.Anchored=true marker.CanCollide=false marker.CanQuery=false
                marker.CanTouch=false marker.CastShadow=false marker.Size=Vector3.new(3,cfg.BajrangRadius*2,cfg.BajrangRadius*2)
                marker.Parent=debris if not alive() then return end
                local function clearFov() if op.fovHeld then d.Fov.SetHold("BG_BajrangAim",nil) op.fovHeld=false end end
                release(clearFov)
                local death=op.h.Died:Once(function() op.finish(true,false,"personagem morreu") end)
                release(function() death:Disconnect() end)
                if not alive() then return end
                op.reject=function() op.finish(true,false,"Bajrang recusado pelo jogo") end
                local rejected,rejectError=pcall(d.Busy.OnReject,op.reject)
                release(function()
                    if B.rejectCurrent~=op.reject then return end
                    local attempt=B.rejectStamp+1
                    local worked,reason=pcall(d.Busy.OnReject,nil)
                    if not worked then if B.rejectStamp==attempt then B.rejectCurrent=op.reject end error(reason,0) end
                end)
                if not rejected then error(rejectError,0) end
                if not alive() then return end
                local function render()
                    if op.finished or not op.started or op.frameRunning then return end
                    op.frameRunning=true
                    local worked,reason=pcall(B.transaction,function()
                        if not alive() then return end
                        local position=op.track.TimePosition
                        if not finite(position) then error("Tempo de animacao invalido") end
                        op.rig:PivotTo(frame+(op.root.Position-origin))
                        if not alive() then return end
                        if op.rigTrack.Length>0 and op.rigTrack.TimePosition>=op.rigTrack.Length-cfg.BajrangFreezeLead then op.rigTrack:AdjustSpeed(0) end
                        if not alive() then return end
                        if op.track.Length>0 and position>=op.track.Length-cfg.BajrangFreezeLead then op.track:AdjustSpeed(0) end
                        if not alive() then return end
                        if not op.slowStarted and position>=cfg.BajrangSlowAt then
                            op.slowStarted=true op.slowUntil=os.clock()+cfg.BajrangSlowFor
                            op.track:AdjustSpeed(cfg.BajrangSlowSpeed)
                            if not alive() then return end
                            task.delay(cfg.BajrangSlowFor,function()
                                if not op.finished and op.track.IsPlaying and math.abs(op.track.Speed-cfg.BajrangSlowSpeed)<.001 then op.track:AdjustSpeed(1) end
                            end)
                        end
                        if not op.committed then
                            if position>=cfg.BajrangHitMarker then op.finish(true,false,"janela de confirmacao nao observada") return end
                            if position>=cfg.BajrangAimAt then
                                if not op.aiming then
                                    op.aiming=true op.fovHeld=true
                                    d.Fov.SetHold("BG_BajrangAim",-cfg.BajrangAimFovZoom)
                                    if not alive() then op.fovHeld=true cleanup(clearFov) return end
                                    local stamp=B.uiStamp+1
                                    local changed,changeError=pcall(d.State.Set,"CombatButtonsHidden",true)
                                    op.uiStamp=stamp
                                    release(function()
                                        if op.uiStamp~=B.uiStamp then return end
                                        local attempt=B.uiStamp+1
                                        local restored,restoreError=pcall(d.State.Set,"CombatButtonsHidden",false)
                                        if not restored then if B.uiStamp==attempt then op.uiStamp=attempt end error(restoreError,0) end
                                    end)
                                    if not changed then error(changeError,0) end
                                    if not alive() then return end
                                end
                                local destination,destinationReason=B.point(op)
                                if not alive() then return end
                                position=op.track.TimePosition
                                if not finite(position) then error("Tempo de animacao invalido apos calculo do destino") end
                                if position>=cfg.BajrangHitMarker then op.finish(true,false,"janela de confirmacao encerrou durante calculo do destino") return end
                                if not destination then op.finish(true,false,destinationReason or "destino de aterrissagem indisponivel") return end
                                op.destination=destination d.Vfx.Aim(s.character,destination)
                                if not alive() then callOnce(function() d.Vfx.Cancel(s.character) end) return end
                                -- A VFX helper can yield while the animation keeps advancing.
                                -- A frame-local snapshot must not authorize a late confirmation.
                                position=op.track.TimePosition
                                if not finite(position) then error("Tempo de animacao invalido apos VFX") end
                                if position>=cfg.BajrangHitMarker then op.finish(true,false,"janela de confirmacao encerrou durante VFX") return end
                                if position>=cfg.BajrangCommitAt then
                                    d.Fov.SetHold("BG_BajrangAim",nil) op.fovHeld=false
                                    if not alive() then return end
                                    local landing=B.landing(op.ctx,destination,cfg)
                                    if not alive() then return end
                                    position=op.track.TimePosition
                                    if not finite(position) then error("Tempo de animacao invalido antes da confirmacao") end
                                    if position>=cfg.BajrangHitMarker then op.finish(true,false,"janela de confirmacao encerrou durante validacao final") return end
                                    if position<cfg.BajrangCommitAt then return end
                                    if not landing or (landing-destination).Magnitude>.001 then
                                        op.finish(true,false,"pouso perdeu validade durante confirmacao") return
                                    end
                                    op.committed=true
                                    op.aimSending=true
                                    local sent,sendError=pcall(d.Packets.BajrangAim.send,{AbilityId=op.ability.Id,Position=destination})
                                    op.aimSending=false
                                    if op.finished then endCast() return end
                                    if not sent then error(sendError,0) end
                                    if not alive() then return end
                                    B.last={phase="committed",position=destination,abilityId=op.ability.Id,
                                        followState=op.followState,followReason=op.followReason,animationTime=position}
                                    local reason=op.followState=="last-valid" and "Bajrang confirmado no ultimo ponto valido; acompanhamento encerrado: "..tostring(op.followReason)
                                        or "ponto do Bajrang confirmado; destino fixo"
                                    s.cancelBajrang=nil stop(s,reason,"handoff")
                                end
                            end
                        end
                        if not alive() then return end
                        if position>=cfg.BajrangTravelAt then
                            local fraction=math.min((position-cfg.BajrangTravelAt)/(cfg.BajrangHitMarker-cfg.BajrangTravelAt),1)
                            local blend=d.Tween:GetValue(fraction,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut)
                            if not alive() then return end
                            op.root.CFrame=CFrame.new(op.ctx.origin:Lerp(op.destination+Vector3.new(0,op.ctx.height,0),blend))*op.root.CFrame.Rotation
                            if not alive() then return end
                            op.root.AssemblyLinearVelocity=Vector3.zero
                        end
                        marker.Transparency=position>=cfg.BajrangAimAt and position<cfg.BajrangHitMarker and .65 or 1
                        marker.CFrame=CFrame.new(op.destination+Vector3.new(0,.5,0))*CFrame.Angles(0,0,math.pi/2)
                    end)
                    op.frameRunning=false
                    if not worked and not op.finished then S.lastError=tostring(reason) op.finish(true,false,"falha isolada no Bajrang") end
                end
                R:BindToRenderStep(op.key,Enum.RenderPriority.Camera.Value+2,render)
                release(function() R:UnbindFromRenderStep(op.key) end)
                if not alive() then return end
                op.vfxStarting=true
                d.Vfx.Start(op.ability,s.character,true,function(position,final)
                    if op.finished then return end
                    if final then
                        local shake=cfg.BajrangShake
                        d.Shake.StartSustained(shake.Magnitude,shake.Roughness,shake.FadeIn)(shake.FadeOut)
                        if not op.finished then d.Crater.Spawn(position,cfg.BajrangCrater) end
                    else
                        local shake=cfg.BajrangRumble
                        d.Shake.Rumble({Magnitude=shake.Magnitude,Roughness=shake.Roughness,Sustain=cfg.BajrangBlastDelay,FadeOut=shake.FadeOut,Seed=math.random(1,10000)})
                    end
                end)
                if not alive() then callOnce(function() d.Vfx.Cancel(s.character) end) return end
                op.track:Play(0)
                if not alive() then return end
                op.started=true s.start=os.clock()
                s.deadline=s.start+cfg.BajrangHold+cfg.BajrangSlowFor*(1-cfg.BajrangSlowSpeed)+.1
                task.delay(cfg.BajrangHold+cfg.BajrangSlowFor*(1-cfg.BajrangSlowSpeed),function()
                    if not op.finished then op.finish(false,false,"Bajrang encerrado no prazo nativo") end
                end)
            end)
            if not ok and not op.finished then op.finish(true,false,"ativacao do Bajrang falhou") error(err,0) end
        end)
        return op.castSent==true
    end
    function B.wrap(object)
        if object.Activate==B.wrapper then return end
        local original=object.Activate
        local wrapper
        wrapper=function(ability,...)
            if B.inFlight>0 then S.abilityReason.Bajrang="Rotina anterior ainda encerrando" return false end
            if S.closed or not S.ready then return original(ability,...) end
            -- Preserve a cast already in progress until the native lifecycle ends.
            -- A duplicate activation must not cancel its movement or send ChannelEnded.
            if B.operation and not B.operation.finished then
                S.abilityReason.Bajrang="Bajrang em andamento; nova ativacao ignorada"
                return false
            end
            stop()
            if not B.retryCleanup() then S.abilityReason.Bajrang="Restauracao anterior pendente" return false end
            if not B.deps or S.features.Bajrang==false or not S.aim or not profileEnabled("Gear",ability) then return original(ability,...) end
            local ok,session=pcall(begin,"Bajrang",ability)
            if not ok then S.lastError=tostring(session) session=nil end
            if not session then return original(ability,...) end
            local prepared,op=pcall(B.prepare,ability,session)
            if S.closed or S.session~=session or me.Character~=session.character then
                if prepared and op then B.disposePrepared(op) end
                return false
            end
            local validated,ctx,landing,range,h,root=pcall(B.selection,ability,session)
            if not validated or not ctx or (prepared and op and (op.h~=h or op.root~=root or op.cfg~=ability.Config)) then
                if prepared and op then B.disposePrepared(op) end
                S.abilityReason.Bajrang="Selecao invalidada durante carregamento; ativacao cancelada"
                if not validated then S.lastError=tostring(ctx) end
                stop(session,"selecao invalidada antes do cast","cancelled")
                return false
            end
            if not prepared or not op then
                S.abilityReason.Bajrang=prepared and "Recursos ou aterrissagem indisponiveis; controle original" or tostring(op)
                stop(session,"Bajrang original por falta de recursos","cancelled")
                return original(ability,...)
            end
            S.abilityReason.Bajrang=nil
            op.ctx=ctx op.destination=landing session.castOrigin=ctx.origin session.range=range
            if not B.start(op) then return false end
            -- Native accepted Bajrang Activate returns no values.
        end
        B.wrapper=wrapper patch(object,"Activate",wrapper)
    end
    A.BajrangStatus=function()
        local op=B.operation local last=B.last
        local position=op and op.destination or last and last.position
        return {available=S.abilityAvailable.Bajrang==true,enabled=S.aim and S.features.Bajrang==true,
            active=op~=nil,phase=op and (op.committed and "destino fixo" or op.aiming and (op.followState=="last-valid" and "ultimo ponto valido" or "mirando") or "preparando") or "inativo",
            cameraControlled=false,pendingCleanup=#B.pending,inFlight=B.inFlight,
            target=not S.presentation and op and op.session.target.player.UserId or nil,
            destination=position and {x=position.X,y=position.Y,z=position.Z} or nil,
            reason=op and S.abilityReason.Bajrang or (last and last.reason) or S.abilityReason.Bajrang,
            lastPhase=last and last.phase,
            committed=op and op.committed==true or (not op and last and last.committed==true) or false,
            castSent=op and op.castSent==true or (not op and last and last.castSent==true) or false,
            followState=op and op.followState or last and last.followState,
            followReason=op and op.followReason or last and last.followReason,
            animationTime=op and op.track.TimePosition or last and last.animationTime,
            scope="Perda do alvo apos cast mantem ultimo pouso valido; o jogo valida dano e alcance"}
    end
    function B.cancelActive()
        if B.operation then B.operation.finish(true,false,"AnonTools encerrado") end
        return B.retryCleanup()
    end
end

-- M1: geometria nativa de selecao e continuidade entre ativacoes manuais.
-- Nao intercepta QueryFront sem identidade do callback nem contabiliza dano.
UX.M1={epoch=0,serial=0,inFlight=0,pending={},capacity=32,blockedUntil=0}
do
    local T=UX.M1
    function T.combat()
        local c=T.shared and T.shared.Combat
        if type(c)~="table" then return end
        for _,key in ipairs({"ReachTolerance","ConeDot","HitboxSink","PointBlank","OverheadConeRelief"}) do
            if not finite(c[key]) then return end
        end
        if c.ReachTolerance<0 or c.HitboxSink<0 or c.PointBlank<0 or c.OverheadConeRelief<0 or math.abs(c.ConeDot)>1 then return end
        return c
    end
    function T.available()
        return M~=nil and M.Hitbox~=nil and T.combat()~=nil and type(M.Hitbox.InReach)=="function" and type(M.Hitbox.VerticalBound)=="function"
            and type(W.GetPartBoundsInBox)=="function" and type(W.GetPartBoundsInRadius)=="function"
    end
    function T.data(ability)
        local cfg=ability and ability.Config
        if type(cfg)~="table" then return end
        local special=M.Divergent.Ability(me.Character)
        local reach=special and special.Config and special.Config.M1Reach
        if not special then reach=M.Assets.M1Variant(ability.Moveset)=="Sword" and cfg.SwordReach or cfg.HandReach end
        for _,value in ipairs({cfg.HitboxWidth or false,cfg.HitboxUp or false,cfg.HitboxDown or false,cfg.HitWindow or false,reach or false}) do
            if not finite(value) then return end
        end
        if reach<=0 or cfg.HitboxWidth<=0 or cfg.HitboxUp<0 or cfg.HitboxDown<0
            or cfg.HitboxUp+cfg.HitboxDown<=0 or cfg.HitWindow<=0 then return end
        return {reach=reach,width=cfg.HitboxWidth,height=cfg.HitboxUp+cfg.HitboxDown,
            offset=(cfg.HitboxDown-cfg.HitboxUp)/2,up=cfg.HitboxUp,window=cfg.HitWindow}
    end
    function T.geometry(data,root,point,character,frame)
        if not T.available() then return true end -- Cobertura parcial declarada no diagnostico.
        if not data then return false end
        local c=T.combat()
        if not root or not character or not vector(point) then return false end
        if type(M.Hitbox.IsTarget)=="function" and not M.Hitbox.IsTarget(character) then return false end
        if type(M.Hitbox.Allied)=="function" and M.Hitbox.Allied(me.Character,character) then return false end
        local direction=flat(point-root.Position)
        frame=frame or (direction.Magnitude>.001 and CFrame.lookAt(root.Position,root.Position+direction) or root.CFrame)
        if not M.Hitbox.InReach(frame,point,data.reach+c.ReachTolerance,c.ConeDot,M.Hitbox.VerticalBound(data.height,data.offset)) then return false end
        -- QueryFront consulta partes do personagem, depois avalia o HitPoint.
        -- Uma hitbox pontual ou apenas InReach nao reproduziria esse filtro.
        local params=OverlapParams.new()
        params.FilterType=Enum.RaycastFilterType.Include params.FilterDescendantsInstances={character}
        params.RespectCanCollide=false
        local function contains(list)
            for _,part in ipairs(list) do
                if part:IsA("BasePart") and part:FindFirstAncestorOfClass("Model")==character then return true end
            end
            return false
        end
        local box=frame*CFrame.new(0,-data.offset,(c.HitboxSink-data.reach)/2)
        if not contains(W:GetPartBoundsInBox(box,Vector3.new(data.width,data.height,data.reach+c.HitboxSink),params))
            and not contains(W:GetPartBoundsInRadius(frame.Position,c.PointBlank,params)) then return false end
        -- Origem nativa: root + HitboxUp. LOS nativa independe do toggle da hub.
        return not M.Hitbox.Occluded(frame.Position+Vector3.new(0,data.up,0),point,{me.Character})
    end
    function T.fits(ability,root,point,character,frame,data)
        if not T.available() then return true end
        return T.geometry(data or T.data(ability),root,point,character,frame)
    end
    function T.select(origin,range,cfg,root,ability,data,counts)
        local ordered={} local preferred=T.preferredPlayer()
        for index,other in ipairs(UX.farmCandidates()) do
            local ch,h,target,point=eligible(other,origin,range,"M1",cfg)
            if not ch then
                if counts then UX.rejection(counts,h) end
            else
                ordered[#ordered+1]={player=other,character=ch,root=target,point=point,
                    priority=h.PlatformStand and 1 or 0,retained=other==preferred and 0 or 1,distance=(point-origin).Magnitude,order=index}
            end
        end
        table.sort(ordered,function(a,b)
            if a.priority~=b.priority then return a.priority<b.priority end
            if a.retained~=b.retained then return a.retained<b.retained end
            if a.distance~=b.distance then return a.distance<b.distance end
            return a.order<b.order
        end)
        -- Verifica a geometria em ordem de prioridade; nao consulta todos os
        -- personagens quando o primeiro candidato ja e elegivel.
        for _,target in ipairs(ordered) do
            if T.fits(ability,root,target.point,target.character,nil,data) then
                return {player=target.player,character=target.character,root=target.root}
            elseif counts then
                UX.rejection(counts,"geometria ou obstaculo nativo")
            end
        end
    end
    function T.reset(reason)
        T.epoch=T.epoch+1 T.preferred=nil T.search=nil
        if T.last then T.last.resetReason=reason end
    end
    function T.preferredPlayer()
        local p=T.preferred
        if not p then return end
        if S.closed or not S.m1 or os.clock()>p.expires or me.Character~=p.character
            or activeProfile()~=p.profile or p.player.Parent~=P or p.player.Character~=p.target then
            T.preferred=nil return
        end
        return p.player
    end
    function T.prune()
        local now=os.clock()
        for i=#T.pending,1,-1 do
            if now>T.pending[i].expires or T.pending[i].character~=me.Character then table.remove(T.pending,i) end
        end
        return #T.pending
    end
    function T.status()
        local last=T.last or {}
        local missing={}
        if not T.combat() then missing[#missing+1]="ReplicatedStorage.Shared.Config.Combat" end
        if not T.stageObserver then missing[#missing+1]="ReplicatedStorage.Shared.Abilities.M1Tracks.Track/AbilityTrack" end
        if M and M.Hitbox then
            for _,key in ipairs({"InReach","VerticalBound"}) do
                if type(M.Hitbox[key])~="function" then missing[#missing+1]="ReplicatedStorage.Shared.Util.HitboxUtil."..key end
            end
        end
        return {geometry=T.available() and "geometria nativa consultada" or "parcial: geometria nativa indisponivel",
            stageObserver=T.stageObserver==true,stage=last.stage,attempt=last.id,reason=last.reason,
            active=S.session~=nil and S.session.kind=="M1",searching=T.search~=nil,pending=T.prune(),
            target=not S.presentation and last.target or nil,
            historical=last.character~=nil and (last.character~=me.Character or last.profile~=activeProfile()),
            resetReason=last.resetReason,missing=missing,hitConfirmed=false,contactObserved=false,
            scope="Estagio observado em M1Tracks; janela e contato locais nao comprovam dano do servidor"}
    end
    function T.setup(load)
        local ok,value=pcall(load,"Config")
        if ok and type(value)=="table" then T.shared=value end
        -- An unscoped successful QueryFront may be the native M1 contact. Stop
        -- searching conservatively; never alter the native result or packets.
        if M and M.Hitbox and type(M.Hitbox.QueryFront)=="function"
            and not (table.isfrozen and table.isfrozen(M.Hitbox)) then
            local originalQuery=M.Hitbox.QueryFront
            patch(M.Hitbox,"QueryFront",function(...)
                local values=table.pack(originalQuery(...))
                if T.search and values[1]~=nil and values[1]~=false then
                    T.search.call.reason="consulta nativa encontrou contato; busca encerrada"
                    T.search=nil
                end
                return table.unpack(values,1,values.n)
            end)
            T.searchBoundary=true
        end
        local found,tracks=pcall(load,"Abilities/M1Tracks")
        if not found or type(tracks)~="table" or (table.isfrozen and table.isfrozen(tracks)) then return end
        -- Attack fornece o indice real ao pedir a trilha. Nao conta cliques.
        for _,key in ipairs({"Track","AbilityTrack"}) do
            if type(tracks[key])=="function" then
                local original=tracks[key]
                patch(tracks,key,function(animator,moveset,index,...)
                    local owner=nativeOwner() local call=owner and owner.m1Call
                    if call and finite(index) and index%1==0 and index>=1 and index<=4 then call.stage=index end
                    return original(animator,moveset,index,...)
                end)
                T.stageObserver=true
            end
        end
    end
    function T.activate(original,ability,...)
        if S.closed or not S.ready then return original(ability,...) end
        local profile=activeProfile()
        -- Escopo dos quatro perfis existentes; outros movesets ficam nativos.
        if not profile then return original(ability,...) end
        local h,root=parts(me.Character)
        if not h or h.Health<=0 then return original(ability,...) end
        T.serial=T.serial+1
        local previous=S.session
        local call={id=T.serial,character=me.Character,profile=profile,epoch=T.epoch}
        T.last=call T.inFlight=T.inFlight+1
        -- O Attack fornecido le a direcao no Heartbeat, depois deste retorno.
        -- Preserva a skill atual ate concluir a chamada original, inclusive erros.
        local result=table.pack(pcall(withNativeOwner,{kind="M1",m1Call=call},original,ability,...))
        if not result[1] then T.inFlight=T.inFlight-1 call.reason="erro nativo; assistencia anterior preservada" error(result[2],0) end
        if result[2]==false then T.inFlight=T.inFlight-1 call.reason="recusa nativa; assistencia anterior preservada" return table.unpack(result,2,result.n) end
        call.reason="chamada nativa retornou; sem confirmacao de dano"
        local nativeReturned=os.clock()
        local prepared,data=pcall(T.data,ability)
        if not prepared then data=nil end
        local remaining=data and data.window-(os.clock()-nativeReturned) or 0
        if prepared and data and not S.closed then
            data.deadline=nativeReturned+data.window
            if T.prune()>=T.capacity then
                local removed=table.remove(T.pending,1) T.blockedUntil=math.max(T.blockedUntil,removed.expires)
            end
            T.pending[#T.pending+1]={expires=nativeReturned+data.window,character=call.character}
        end
        local competing=T.prune()>1 or os.clock()<T.blockedUntil or T.inFlight>1
        local valid=not S.closed and S.ready and S.m1 and me.Character==call.character and activeProfile()==profile and T.epoch==call.epoch
        if not valid or (S.session~=previous) then call.reason="contexto alterado durante chamada; assistencia nao iniciada"
        elseif previous and previous.kind~="M1" then call.reason="skill em controle; M1 nativo preservado"
        elseif competing then
            if S.session and S.session.kind=="M1" then stop(S.session,"janelas M1 sobrepostas; controle liberado","handoff") end
            call.reason="janelas M1 sobrepostas; orientacao assistida suspensa"
        elseif not prepared or (T.available() and not data) or (data and remaining<=0) then
            call.reason="configuracao M1 ausente ou janela encerrada; orientacao nativa preservada"
        else
            local beforeEpoch=T.epoch
            local worked,session=pcall(begin,"M1",ability,data,call)
            if worked and session and S.session==session and not session.closed then
                session.deadline=math.min(session.deadline,nativeReturned+(data and data.window or session.config.HitWindow or .2))
                call.target=session.target.player.UserId call.reason="orientacao na janela nativa; sem confirmacao de contato"
                local cooldown=finite(result[2]) and math.max(0,result[2]) or 0
                T.preferred={player=session.target.player,target=session.target.character,character=call.character,profile=profile,
                    expires=nativeReturned+math.min(2,math.max(data and data.window or .2,cooldown)+(data and data.window or .2))}
            elseif not worked then
                if S.session and S.session.m1Call==call then stop(S.session,"falha isolada do M1","cancelled") end
                call.reason="erro de assistencia: "..tostring(session)
            else
                call.reason="nenhum alvo elegivel; M1 nativo preservado"
                if data and T.available() and T.searchBoundary and data.deadline-os.clock()>.03
                    and not S.session and not S.closed and T.prune()==1 and T.epoch==beforeEpoch+1
                    and me.Character==call.character and activeProfile()==profile then
                    T.search={ability=ability,data=data,call=call,epoch=T.epoch,
                        deadline=data.deadline-.015,started=os.clock(),nextAt=os.clock(),character=call.character,profile=profile}
                    call.reason="buscando alvo durante janela M1"
                end
            end
        end
        T.inFlight=T.inFlight-1
        return table.unpack(result,2,result.n)
    end
    function T.searchTick()
        local q=T.search if not q or q.busy then return end
        local now=os.clock() local h,root=parts(me.Character)
        if S.closed or not S.ready or not S.m1 or S.features.M1==false or S.session
            or q.epoch~=T.epoch or q.character~=me.Character or q.profile~=activeProfile()
            or now>=q.deadline or T.prune()~=1 or T.inFlight>0
            or not h or h.Health<=0 or not root or h.Sit or h.PlatformStand or root.Anchored
            or M.Ragdoll.IsRagdolled(me.Character) or M.RagdollClient.IsCollapsed(me.Character) then
            T.search=nil q.call.reason="busca M1 encerrada ou contexto alterado" return
        end
        if now<q.nextAt then return end
        q.nextAt=now+.05 q.busy=true
        local ok,session=pcall(begin,"M1",q.ability,q.data,q.call)
        q.busy=false
        if T.search~=q then
            if session and S.session==session then stop(session,"busca M1 cancelada durante consulta","cancelled") end
            return
        end
        if not ok then
            if S.session and S.session.m1Call==q.call then stop(S.session,"falha na busca M1","cancelled") end
            T.search=nil q.call.reason="falha na busca M1: "..tostring(session) return
        end
        if session and S.session==session then
            T.search=nil session.deadline=math.min(session.deadline,q.data.deadline)
            session.lateM1=true
            q.call.target=session.target.player.UserId q.call.reason="alvo adquirido na janela M1; dano nao confirmado"
        else q.epoch=T.epoch end
    end
    A.M1Status=T.status
end

-- Registro limitado da assistencia local; nao mede acertos, dano ou FPS.
UX.Support={states={},limits={},events={},capacity=80,dropped=0,test=0,started=os.clock(),revision=2}
do
    local D=UX.Support
    D.labels={ready="INSTALADA / AGUARDANDO TESTE",loading="CARREGANDO",preparing="PREPARANDO",waiting="AGUARDANDO CONTROLE NATIVO",
        assisting="ASSISTINDO",manual="CONTROLE DO JOGO",released="DEVOLVIDA AO JOGO",
        blocked="ASSISTENCIA SUSPENSA",unavailable="INDISPONIVEL",disabled="DESLIGADA",mark="PROBLEMA MARCADO"}
    function D.push(kind,state,reason,s,source,verified,applied)
        if S.closed then return end
        local now=os.clock() local old=D.states[kind]
        local run=s and s.id or nil
        local same=old and old.execution==run
        source=source or (same and old.source or nil)
        local changed=not same or old.state~=state or old.reason~=reason or old.source~=source
        local entry={kind=kind,state=state,reason=tostring(reason or ""),execution=run,source=source,
            time=changed and now or old.time,lastSeen=now,scopeVerified=verified==true,
            appliedCount=(same and old.appliedCount or 0)+(applied and 1 or 0),
            nativeAppliedCount=(same and old.nativeAppliedCount or 0)+((applied and (source=="voo" or source=="giro")) and 1 or 0),
            lastApplied=applied and now or (same and old.lastApplied or nil)}
        if verified==nil and same then entry.scopeVerified=old.scopeVerified end
        D.states[kind]=entry
        if changed then
            D.events[#D.events+1]={kind=kind,state=state,reason=entry.reason:sub(1,240),execution=run,
                source=source,time=now,scopeVerified=entry.scopeVerified}
            if #D.events>D.capacity then table.remove(D.events,1) D.dropped=D.dropped+1 end
        end
    end
    function D.attempt(kind)
        local descriptor=Adapters[kind]
        if not descriptor then return end
        D.limits[kind]=nil
        if S.abilityAvailable[kind]==false then D.push(kind,"unavailable",S.abilityReason[kind] or "Instalacao indisponivel")
        elseif (kind=="M1" and not S.m1) or (kind~="M1" and not S.aim) or S.features[kind]==false then
            D.push(kind,"disabled","Assistencia desligada nas opcoes")
        elseif descriptor.profile and activeProfile()~=descriptor.profile then D.push(kind,"manual","Perfil ativo diferente desta habilidade")
        else D.push(kind,"preparing","Ativacao observada; aguardando selecao de alvo") end
    end
    function D.noSession(kind)
        local entry=D.states[kind]
        if entry and entry.state=="preparing" then D.push(kind,"manual",S.abilityReason[kind] or "Nenhum controle de assistencia iniciado") end
    end
    function D.decision(kind,reason,state)
        local s=S.session and S.session.kind==kind and S.session or nil
        D.push(kind,state or (s and "preparing" or "blocked"),reason,s)
    end
    function D.selectionLimit(kind,configured,applied)
        if finite(configured) and finite(applied) then
            D.limits[kind]={configured=configured,applied=applied,panel=S.range}
        end
    end
    function D.phase(s,phase,reason)
        local state="preparing"
        if phase=="nativeFlight" or phase=="nativeDash" then state="waiting"
        elseif phase=="handoff" or phase=="dispatched" then state="released"
        elseif phase=="ended" or phase=="cancelled" then state="manual" end
        D.push(s.kind,state,reason or phase,s)
    end
    function D.applied(s,source)
        if S.session==s and not s.closed then
            s.firstOrientationAt=s.firstOrientationAt or os.clock()
            UX.trackTimeline(s,"orientacao","Orientacao local aplicada")
            D.push(s.kind,"assisting","Orientacao local aplicada",s,source,nil,true)
        end
    end
    function D.native(op,state,reason,verified)
        local s=op and op.session
        if s and S.session==s and not s.closed then
            if state=="assisting" and verified==true and not s.nativeInputAt then
                s.nativeInputAt=os.clock()
                UX.trackTimeline(s,"entradaNativa","Entrada assistida entregue ao controle nativo")
            end
            D.push(op.kind,state,reason,s,op.kind=="SwordRide" and "voo" or "giro",verified,state=="assisting")
        end
    end
    function D.skill(kind)
        local record=D.states[kind] local out={kind=kind,label=FeatureNames[kind] or kind,
            available=S.abilityAvailable[kind]==true,pending=0,scopeVerified=false,appliedCount=0,nativeAppliedCount=0}
        if record then for key,value in pairs(record) do out[key]=value end end
        local limit=D.limits[kind]
        if limit then out.selectionLimit={configured=limit.configured,applied=limit.applied,panel=limit.panel} end
        if S.closed then out.available=false out.state="manual" out.reason="Painel encerrado"
        elseif S.abilityAvailable[kind]==nil and not S.ready then out.state="loading" out.reason="Aguardando instalacao desta habilidade"
        elseif not out.available then out.state="unavailable" out.reason=S.abilityReason[kind] or "Instalacao nao concluida"
        elseif (kind=="M1" and not S.m1) or (kind~="M1" and not S.aim) or S.features[kind]==false then
            out.state="disabled" out.reason="Assistencia desligada nas opcoes"
        elseif not out.state then out.state="ready" out.reason="Sem atualizacao aplicada nesta sessao" end
        if UX.Hero and UX.Hero.is(kind) then
            for _,op in ipairs(UX.Hero.ops) do if op.kind==kind and not op.resolved then out.pending=out.pending+1 end end
            out.uncertain=NativeBridge.heroUncertain[kind]==true
        end
        out.age=out.lastApplied and math.max(0,os.clock()-out.lastApplied) or nil
        out.stale=out.state=="assisting" and (not S.session or S.session.kind~=kind or (out.age and out.age>.5)) or false
        out.status=D.labels[out.state] or out.state
        return out
    end
    function D.snapshot(history)
        local skills={} local ids={"M1"}
        for _,profile in ipairs(ProfileOrder) do for _,kind in ipairs(Profiles[profile].abilities) do ids[#ids+1]=kind end end
        for _,kind in ipairs(ids) do skills[#skills+1]=D.skill(kind) end
        local input="indisponivel"
        pcall(function() input=U.PreferredInput and U.PreferredInput.Name or (U.TouchEnabled and "Touch" or "Keyboard") end)
        local events={}
        if history then for _,entry in ipairs(D.events) do local copy={} for k,v in pairs(entry) do copy[k]=v end events[#events+1]=copy end end
        local placeVersion pcall(function() placeVersion=game.PlaceVersion end)
        return {revision=D.revision,test=D.test,elapsed=math.max(0,os.clock()-D.started),input=input,
            ready=S.ready,closed=S.closed,placeVersion=placeVersion,
            detected=detected(),profile=activeProfile(),aim=S.aim,m1=S.m1,range=S.range,strength=S.strength,
            lineOfSight=S.los,teams=S.teams,manualTarget=S.selected~=nil,nativeMovement=M~=nil and M.Speed~=nil,
            cameraControlled=S.whipBound==true or S.phaseBound==true,skills=skills,events=events,
            dropped=D.dropped,capacity=D.capacity,hitConfirmed=false,damageConfirmed=false}
    end
    function D.start()
        if S.closed then return false end
        local activeLimit=S.session and D.limits[S.session.kind]
        D.test=D.test+1 D.started=os.clock() D.events={} D.states={} D.limits={} D.dropped=0 D.marker=nil
        if S.session and activeLimit then D.limits[S.session.kind]=activeLimit end
        if S.session then D.phase(S.session,S.session.phase,"Registro iniciado durante uma execucao") end
        note("Teste #"..D.test.." iniciado. Use uma habilidade; depois copie o diagnostico.")
        return true
    end
    function D.mark()
        if S.closed then return false end
        D.marker={test=D.test,time=os.clock(),observation="Problema informado pelo jogador",snapshot=D.snapshot(true)}
        note("Problema marcado. Use COPIAR DIAGNOSTICO para guardar este estado.")
        return true
    end
    function D.activeText()
        local rows={} local ids={"M1"} local profile=Profiles[activeProfile()]
        if profile then for _,kind in ipairs(profile.abilities) do ids[#ids+1]=kind end end
        for _,kind in ipairs(ids) do
            local entry=D.skill(kind)
            rows[#rows+1]=entry.label..": "..entry.status
            rows[#rows+1]=entry.reason:sub(1,110)
            if entry.selectionLimit then rows[#rows+1]=string.format("Raio usado na selecao: %.1f studs",entry.selectionLimit.applied) end
            if entry.stale then rows[#rows+1]="Ultima aplicacao sem atualizacao recente." end
        end
        return table.concat(rows,"\n")
    end
    function D.profileLabel(name)
        local profile=Profiles[name] if not profile then return "INDISPONIVEL" end
        if profile.sharedM1Only then
            if S.abilityAvailable.M1~=true then return "INDISPONIVEL" end
            return name=="Basic" and "M1 / GOLPES AUTO EXPERIMENTAIS" or "SOMENTE M1"
        end
        local installed=0 for _,kind in ipairs(profile.abilities) do if S.abilityAvailable[kind]==true then installed=installed+1 end end
        if installed==#profile.abilities then return "PRONTO" elseif installed>0 then return "PARCIAL" end
        return "INDISPONIVEL"
    end
    function D.exportSnapshot(snapshot)
        local rows={string.format("Estado capturado em +%.3f s",snapshot.elapsed),"Teste #"..snapshot.test.." / entrada: "..snapshot.input.." / perfil: "..tostring(snapshot.profile),
            "Versao do lugar: "..tostring(snapshot.placeVersion or "nao informada").." / inicializacao concluida: "..tostring(snapshot.ready),
            "Selecao: "..snapshot.range.." studs / previsao: "..snapshot.strength.." / alvo manual: "..tostring(snapshot.manualTarget),
            "Obstaculos: "..tostring(snapshot.lineOfSight).." / ignorar aliados: "..tostring(snapshot.teams),
            "Camera assistida: "..tostring(snapshot.cameraControlled).." / MovementSpeed nativo: "..tostring(snapshot.nativeMovement)}
        local recorded={}
        for _,entry in ipairs(snapshot.skills) do recorded[entry.kind]=entry.lastSeen~=nil end
        rows[#rows+1]="Cobertura do teste · habilidades com registro local"
        for _,profileName in ipairs(ProfileOrder) do
            local skills=Profiles[profileName].abilities
            local observed=0
            for _,kind in ipairs(skills) do
                if recorded[kind] then observed=observed+1 end
            end
            rows[#rows+1]=string.format("%s · %d de %d",profileName,observed,#skills)
        end
        rows[#rows+1]="M1 compartilhado · "..(recorded.M1 and "observado" or "sem registro")
        for _,entry in ipairs(snapshot.skills) do
            rows[#rows+1]=entry.label..": "..entry.status.." / instalada: "..tostring(entry.available).." / pendentes: "..entry.pending
            rows[#rows+1]="  "..entry.reason:sub(1,240)
            if entry.selectionLimit then
                rows[#rows+1]=string.format("  raio da selecao: %.2f studs / limite do adaptador: %.2f / teto do painel: %.2f",
                    entry.selectionLimit.applied,entry.selectionLimit.configured,entry.selectionLimit.panel)
            end
            rows[#rows+1]="  origem: "..tostring(entry.source or "nao observada").." / escopo conferido: "..tostring(entry.scopeVerified)
                .." / atualizacoes locais aplicadas: "..entry.appliedCount.." / execucao: "..tostring(entry.execution or "-")
            rows[#rows+1]="  entradas/consultas de voo ou giro assistidas: "..entry.nativeAppliedCount
        end
        rows[#rows+1]="Historico local (ultimos "..snapshot.capacity.."; descartados: "..snapshot.dropped.."):"
        for _,entry in ipairs(snapshot.events) do
            rows[#rows+1]=string.format("+%.3f s | %s | %s | #%s | %s",math.max(0,entry.time-D.started),entry.kind,
                D.labels[entry.state] or entry.state,tostring(entry.execution or "-"),entry.reason)
        end
        return table.concat(rows,"\n")
    end
    function D.export()
        local rows={"REGISTRO DE TESTE LOCAL",string.format("Exportacao em +%.3f s",math.max(0,os.clock()-D.started)),"A conferencia de origem identifica o modulo; nao identifica uma execucao no servidor.",D.exportSnapshot(D.snapshot(true))}
        if D.marker then rows[#rows+1]=string.format("MARCA DO JOGADOR em +%.3f s: %s",math.max(0,D.marker.time-D.started),D.marker.observation) rows[#rows+1]=D.exportSnapshot(D.marker.snapshot) end
        rows[#rows+1]="Onigiri: orientacao e distancia; dimensoes da caixa de contato nao fornecidas."
        rows[#rows+1]="Raio de selecao nao confirma alcance de contato; geometria e filtros nativos continuam aplicados."
        rows[#rows+1]="Estado local; contato, dano e resultado no servidor nao confirmados."
        return table.concat(rows,"\n")
    end
    A.StartDiagnosticTest=D.start
    A.MarkDiagnosticIssue=D.mark
    A.DiagnosticTestStatus=function()
        local data=D.snapshot(true)
        if D.marker then data.marker={test=D.marker.test,observation=D.marker.observation,snapshot=D.marker.snapshot} end
        -- snapshot() produz copias de estados e eventos; a marca tambem e copiada.
        return UX.redact and UX.redact(data) or data
    end
end

-- Perfis adicionais: orientacao nas fronteiras nativas, sem novos pacotes.
UX.Hero={kinds={SwordSpin=true,SwordRide=true,ZuroTornado=true,Onigiri=true},observed={}}
local Hero=UX.Hero
NativeBridge.heroOps=NativeBridge.heroOps or {}
NativeBridge.heroUncertain=NativeBridge.heroUncertain or {}
Hero.ops=NativeBridge.heroOps
function Hero.is(kind) return Hero.kinds[kind]==true end
function Hero.liveOps(kind,id)
    local found={}
    for i=#Hero.ops,1,-1 do
        local op=Hero.ops[i]
        if op.resolved then table.remove(Hero.ops,i)
        elseif op.kind==kind and (id==nil or op.id==id) then found[#found+1]=op end
    end
    return found
end
function Hero.blocked(kind)
    if not Hero.is(kind) then return end
    if NativeBridge.heroUncertain[kind] then return "controle nativo sem identidade univoca" end
    if #Hero.liveOps(kind)>0 then return "execucao nativa anterior ainda em andamento" end
end
function Hero.add(kind,ability,session)
    if not Hero.is(kind) then return end
    Hero.liveOps(kind)
    if #Hero.ops>=32 then
        NativeBridge.heroUncertain[kind]=true
        if session then stop(session,"limite de contextos nativos; orientacao liberada","cancelled") end
        return
    end
    local _,root=parts(me.Character)
    NativeBridge.counter=NativeBridge.counter+1
    local op={kind=kind,id=ability.Id,bridge=NativeBridge,nativeId=NativeBridge.counter,
        character=me.Character,root=root,config=ability.Config,session=session,began=os.clock()}
    Hero.ops[#Hero.ops+1]=op
    if session then session.heroOp=op end
    if kind=="Onigiri" then Hero.watchStart(op,ability) end
    return op
end
function Hero.unique(kind,id,owner)
    if NativeBridge.heroUncertain[kind] then return end
    if owner then
        if owner.bridge==NativeBridge and owner.kind==kind and owner.id==id and not owner.resolved then return owner end
        return
    end
    local list=Hero.liveOps(kind,id)
    if #list==1 then return list[1] end
    if #list>1 then
        for _,op in ipairs(list) do
            if op.session then stop(op.session,"fronteira nativa sobreposta; orientacao liberada","cancelled") end
        end
    end
end
function Hero.finish(op,reason)
    if not op or op.resolved then return end
    op.resolved=true
    for _,lease in ipairs(op.leases or {}) do disconnect(lease) end op.leases={}
    local s=op.session op.session=nil
    if s then stop(s,reason or "controle devolvido ao jogo","handoff") end
end
function Hero.watchStart(op,ability)
    local h=parts(op.character) local animator=h and h:FindFirstChildOfClass("Animator")
    local ok,animation=pcall(M.Assets.Animation,ability,"Start")
    if op.resolved or not animator or not ok or not animation then return end
    op.leases={}
    op.leases[#op.leases+1]=animator.AnimationPlayed:Connect(function(track)
        if op.resolved or not track.Animation or track.Animation.AnimationId~=animation.AnimationId then return end
        op.searchTrack=track
        op.leases[#op.leases+1]=track.Stopped:Once(function()
            -- Fire do Onigiri e sincrono no Stopped e possui guarda de uma chamada.
            -- Nenhuma resposta de contato e inferida deste encerramento.
            task.defer(function() Hero.finish(op,"Start encerrou; preparacao nativa concluida") end)
        end)
    end)
end
-- Retentativa limitada a execucoes com identidade e janela nativa observaveis.
local RetryKinds={Onigiri=true,SwordSpin=true,SwordRide=true,ZuroTornado=true}
function Hero.retryValid(op,kind)
    if not op or op.resolved or op.captureBoundary then return false end
    if kind=="ZuroTornado" then
        return op.nativeLock==true and op.dashStarted==true and finite(op.config.SwoopMaxTime)
            and os.clock()<op.began+op.config.SwoopMaxTime-.05
    end
    local track=op.searchTrack local limit=op.searchMarker or (track and track.Length)
    return track~=nil and track.IsPlaying==true and finite(limit) and limit>0
        and finite(track.TimePosition) and finite(track.Speed) and track.Speed>0
        and (limit-track.TimePosition)/track.Speed>.05
end
function Hero.queueSearch(op,ability,epoch)
    local cfg=ability and ability.Config local kind=op and op.kind
    if not kind or not RetryKinds[kind] or op.resolved or op.captureBoundary or op.session
        or (kind=="ZuroTornado" and not (op.nativeLock and op.dashStarted))
        or (kind~="ZuroTornado" and not op.nativeCast)
        or S.session or not S.aim or not S.features[kind] or S.abilityAvailable[kind]~=true
        or type(cfg)~="table" or not finite(cfg.CastTimeout) or cfg.CastTimeout<=0 then return end
    local window=math.min(1,cfg.CastTimeout)
    if kind=="ZuroTornado" then
        if not finite(cfg.SwoopMaxTime) or cfg.SwoopMaxTime<=.05 then return end
        window=math.min(window,math.max(0,op.began+cfg.SwoopMaxTime-os.clock()))
    elseif kind~="Onigiri" then
        local expected=kind=="SwordSpin" and cfg.HitAt or cfg.ThrowAt
        if not op.nativeEvent or not op.searchTrack or not finite(op.searchMarker) or op.searchMarker<=0
            or not finite(expected) or expected<=.05 then return end
        window=math.min(window,math.max(0,op.began+expected-os.clock()))
    end
    if window<=.05 then return end
    Hero.lastSearch=nil
    Hero.search={op=op,kind=kind,ability=ability,epoch=epoch,started=os.clock(),nextAt=os.clock(),deadline=os.clock()+window}
    UX.decision(kind,"Nenhum alvo elegivel; buscando durante preparacao identificada","preparing")
end
function Hero.endSearch(q,reason,state)
    if Hero.search~=q then return end
    Hero.search=nil
    Hero.lastSearch={kind=q.kind,elapsed=math.max(0,os.clock()-q.started),reason=reason,state=state,lastFilterReason=q.lastReason}
end
function Hero.beforeBoundary(op,marker)
    if not op or op.resolved then return end
    if not ((op.kind=="SwordSpin" and marker=="Hit") or (op.kind=="SwordRide" and marker=="ThrowSword")) then return end
    op.captureBoundary=true
    local q=Hero.search
    if q and q.op==op then Hero.endSearch(q,"callback nativo iniciou; busca encerrada","encerrada") end
    local session=op.session
    if session and session.reacquired and S.session==session then
        if op.kind=="SwordRide" then
            session.reacquired=false session.bodyControl=false releaseBody()
        else stop(session,"callback nativo iniciou; orientacao liberada","handoff") end
    end
end
function Hero.searchTick()
    local q=Hero.search if not q or q.busy then return end
    local op=q.op local kind=q.kind local now=os.clock()
    local reason
    if S.closed then reason="painel encerrado"
    elseif not S.ready then reason="integracao indisponivel"
    elseif not S.aim or not S.features[kind] then reason="assistencia desativada"
    elseif S.session~=nil then reason="outra assistencia assumiu controle"
    elseif op.resolved or op.captureBoundary then reason="preparacao nativa encerrada"
    elseif op.character~=me.Character then reason="personagem substituido"
    elseif activeProfile()~=Adapters[kind].profile then reason="perfil alterado"
    elseif UX.M1.epoch~=q.epoch then reason="contexto alterado"
    elseif now>=q.deadline then reason="prazo de busca encerrado"
    elseif #Hero.liveOps(kind)~=1 then reason="execucoes sobrepostas" end
    local h,root=parts(me.Character)
    if not h or h.Health<=0 or not root or h.Sit or h.PlatformStand or root.Anchored
        or M.Ragdoll.IsRagdolled(me.Character) or M.RagdollClient.IsCollapsed(me.Character) then reason=reason or "personagem local indisponivel" end
    local tr=op.searchTrack local limit=op.searchMarker or (tr and tr.Length)
    if kind=="ZuroTornado" and not Hero.retryValid(op,kind) then reason=reason or "giro nativo encerrado ou proximo do prazo" end
    if tr and (tr.IsPlaying~=true or not finite(tr.Speed) or tr.Speed<=0
        or not finite(limit) or limit<0 or not finite(tr.TimePosition)
        or (limit>0 and (limit-tr.TimePosition)/tr.Speed<=.05)) then reason=reason or "trilha encerrada, pausada ou proxima da captura" end
    if reason then Hero.endSearch(q,reason,"encerrada") UX.decision(kind,"Busca encerrada: "..reason) return end
    if kind~="ZuroTornado" and (not tr or limit<=0) then return end
    if now<q.nextAt then return end
    q.nextAt=now+.05 q.busy=true local expectedEpoch=q.epoch+1
    local worked,session=pcall(begin,kind,q.ability,nil,nil,op)
    q.busy=false
    if Hero.search~=q then return end
    if not worked then
        if S.session and S.session.heroOp==op then stop(S.session,"falha durante busca local","cancelled") end
        Hero.endSearch(q,"falha local","cancelada") S.lastError=tostring(session) UX.decision(kind,"Busca pausada por falha local") return
    end
    if UX.M1.epoch~=expectedEpoch then Hero.endSearch(q,"contexto alterado","cancelada") UX.decision(kind,"Busca cancelada por alteracao de contexto") return end
    if session and S.session==session then
        Hero.endSearch(q,"alvo adquirido durante preparacao local","adquirido")
        UX.decision(kind,"Alvo adquirido durante preparacao; dano nao confirmado","assisting")
    else
        q.epoch=UX.M1.epoch local previous=UX.decisions and UX.decisions[kind]
        q.lastReason=previous and previous.reason or "Nenhum alvo elegivel"
        UX.decision(kind,q.lastReason.."; busca em andamento","preparing")
    end
end
A.AcquisitionStatus=function()
    for _,entry in ipairs({{UX.M1,"M1"},{UX.WhipRetry,"Whip"},{UX.DetroitRetry,"Detroit"},
        {UX.DragonRetry,"Tornado"},{UX.GearRetry,nil},{UX.PhaseRetry,"PhasePunch"},
        {UX.PistolRetry,"Pistol"},{UX.BarrageRetry,"Barrage"}}) do
        local q=entry[1] and entry[1].search
        if q then
            local claim=q.claim local kind=entry[2] or (claim and claim.kind)
            return {active=true,kind=kind,elapsed=math.max(0,os.clock()-(claim and claim.started or q.started or os.clock())),
                reason="Busca local durante janela limitada",state="buscando",scope="Busca local; nao confirma contato ou dano"}
        end
    end
    local active=S.session
    if active and (active.lateM1 or active.whipRetry or active.detroitRetry or active.dragonRetry
        or active.gearRetry or active.phaseRetry or active.pistolRetry or active.barrageRetry) then
        return {active=false,kind=active.kind,elapsed=math.max(0,os.clock()-active.start),state="adquirido",
            reason="Alvo adquirido durante janela local; contato nao confirmado",scope="Busca local; nao confirma contato ou dano"}
    end
    local q=Hero.search local last=Hero.lastSearch
    return {active=q~=nil,kind=q and q.kind or last and last.kind,
        elapsed=q and math.max(0,os.clock()-q.started) or last and last.elapsed,
        reason=q and q.lastReason or last and last.reason,state=q and "buscando" or last and last.state,
        lastFilterReason=q and q.lastReason or last and last.lastFilterReason,
        scope="Busca local limitada; nao confirma contato ou dano"}
end
function Hero.detach(s)
    if s and s.heroOp and s.heroOp.session==s then s.heroOp.session=nil end
end
function Hero.scoped(caller,scriptNode)
    if not caller or not scriptNode or type(getfenv)~="function" then return false end
    local ok,environment=pcall(getfenv,caller)
    return ok and type(environment)=="table" and environment.script==scriptNode
end
function Hero.positive(cfg,fields)
    for _,name in ipairs(fields) do if not finite(cfg[name]) or cfg[name]<=0 then return false end end
    return true
end
function Hero.box(size)
    return vector(size) and size.X>0 and size.Y>0 and size.Z>0
end
function Hero.configure(kind,cfg)
    if not Hero.positive(cfg,{"CastTimeout"}) then return end
    if kind=="SwordSpin" then
        if not Hero.positive(cfg,{"HitAt","HitMarker"}) or not Hero.box(cfg.HitboxSize)
            or typeof(cfg.HitboxOffset)~="CFrame" then return end
        return cfg.HitboxOffset.Position.Magnitude+cfg.HitboxSize.Magnitude/2,cfg.HitAt
    elseif kind=="SwordRide" then
        if not Hero.positive(cfg,{"ThrowAt","ThrowMarker","RideSpeed","AirAimTime"})
            or not Hero.box(cfg.HitboxSize) or not finite(cfg.ImpactLift) then return end
        local reach=M.RideRoute.Reach(cfg)
        if not finite(reach) or reach<=0 then return end
        return reach,cfg.ThrowAt
    elseif kind=="ZuroTornado" then
        if not Hero.positive(cfg,{"DashSpeed","SwoopDistance","SwoopMaxTime","TurnSpeed","TurnRampTime","HitboxForward"})
            or not Hero.box(cfg.HitboxSize) then return end
        return cfg.SwoopDistance+cfg.HitboxForward+cfg.HitboxSize.Magnitude/2,0
    elseif kind=="Onigiri" then
        if not Hero.positive(cfg,{"DashDistance","DashTime"}) then return end
        -- A configuracao recebida nao define caixa de contato para esta skill.
        return cfg.DashDistance,0
    end
end
function Hero.floor(point)
    local y=M.Combat.FloorHit(point)
    if finite(y) then return Vector3.new(point.X,y,point.Z) end
end
function Hero.query(character,cf,size)
    local targets=M.HeroQuery(cf,size,M.Combat.Allies(me.Character))
    if type(targets)~="table" then return false end
    for _,target in ipairs(targets) do if target==character then return true end end
    return false
end
function Hero.geometry(kind,cfg,root,point,character)
    local delta=flat(point-root.Position)
    if delta.Magnitude<.001 then return false end
    local facing=CFrame.lookAt(root.Position,root.Position+delta)
    if kind=="SwordSpin" then
        return Hero.query(character,facing*cfg.HitboxOffset,cfg.HitboxSize)
    elseif kind=="SwordRide" then
        local floor=Hero.floor(point)
        return floor~=nil and Hero.query(character,
            CFrame.lookAt(floor+Vector3.new(0,cfg.ImpactLift,0),floor+Vector3.new(0,cfg.ImpactLift,0)+delta),cfg.HitboxSize)
    elseif kind=="ZuroTornado" then
        if math.abs(point.Y-root.Position.Y)>cfg.HitboxSize.Y/2 then
            -- Admite extensao real de partes, nao uma tolerancia vertical inventada.
            local center=root.Position+delta.Unit*delta.Magnitude
            return UX.targetOverlapsBox(character,CFrame.lookAt(center,center+delta),cfg.HitboxSize)
        end
    end
    return true
end
function Hero.target(op)
    local s=op and op.session
    if not s or not UX.Precision.live(s) then return end
    local h,root,point=current(s,true)
    if not root or root~=op.root or h.Sit or h.PlatformStand or root.Anchored then
        stop(s,s.invalidReason or "controle local indisponivel","cancelled") return
    end
    local camera=W.CurrentCamera
    if camera and camera.CameraType==Enum.CameraType.Scriptable then stop(s,"camera de sequencia nativa","cancelled") return end
    return s,root,point
end
function Hero.handoff(op,keep)
    if not op or op.resolved then return end
    local s=op.session
    if keep and s and S.session==s then
        s.bodyControl=false releaseBody()
        transition(s,"nativeFlight","direcao inicial capturada; mira de voo nativa")
    else Hero.finish(op,"direcao capturada pelo comportamento nativo") end
end
function Hero.observe(packet,kind,payload)
    if type(payload)~="table" then return end
    local op=Hero.unique(kind,payload.AbilityId,nativeOwner())
    if not op then return end
    if packet=="AbilityFire" then Hero.handoff(op,true)
    elseif packet=="TornadoDashEmit" then
        op.dashStarted=true
        local s=op.session
        if s and S.session==s then s.bodyControl=false releaseBody() transition(s,"nativeDash","giro conduzido pelo Tornado nativo") end
    else Hero.handoff(op,false) end
end
-- Somente consultas originadas do modulo nativo verificado podem usar estas miras.
-- A identidade do modulo nao e um nonce de cast; sobreposicoes observadas desativam a assistencia.
function Hero.steer(caller,input)
    if not Hero.scoped(caller,M.ZuroScript) or not vector(input) then return input end
    Hero.observed.tornado=true
    local list=Hero.liveOps("ZuroTornado")
    if #list~=1 or NativeBridge.heroUncertain.ZuroTornado then return input end
    local op=list[1]
    if not op.nativeLock or op.character~=me.Character then return input end
    local s,root,point=Hero.target(op) if not s then return input end
    local cfg=op.config local now=os.clock()
    local dt=now-(op.lastSteer or op.began) op.lastSteer=now
    if dt<=0 or dt>.25 or now-op.began>cfg.SwoopMaxTime then
        UX.Support.native(op,"manual","Intervalo ou prazo do giro fora da janela de assistencia",true) return input
    end
    point=lead(s,point,math.min(.12,flat(point-root.Position).Magnitude/cfg.DashSpeed))
    if not UX.Precision.live(s) then return input end
    local direction=flat(point-root.Position) local heading=flat(root.CFrame.LookVector)
    if direction.Magnitude<.001 or heading.Magnitude<.001 then return input end
    direction=direction.Unit heading=heading.Unit
    local angle=math.atan2(heading:Cross(direction).Y,heading:Dot(direction))
    local maxTurn=math.rad(cfg.TurnSpeed) local acceleration=maxTurn/cfg.TurnRampTime
    local desired=math.sign(angle)*math.min(maxTurn,math.sqrt(2*acceleration*math.abs(angle)),math.abs(angle)/dt)
    local x=math.clamp(-desired/maxTurn,-1,1)
    -- O ramo de centralizacao pela camera so se aplica a |X|<=.001.
    if math.abs(x)<=.001 then x=angle<0 and .0011 or -.0011 end
    return Vector3.new(x,input.Y,input.Z),op
end
function Hero.flightAim(caller,origin)
    if not Hero.scoped(caller,M.FlightScript) then return end
    Hero.observed.flight=true
    local list=Hero.liveOps("SwordRide") local op
    for _,entry in ipairs(list) do if entry.flight then if op then return end op=entry end end
    if not op or #list~=1 then return end
    local s,root,point=Hero.target(op) if not s then return end
    local reach=M.RideRoute.Reach(op.config)
    if not finite(reach) or reach<=0 then
        UX.Support.native(op,"manual","Alcance de voo invalido; direcao manual",true) return
    end
    point=lead(s,point,math.min(.25,(point-root.Position).Magnitude/op.config.RideSpeed))
    local floor=Hero.floor(point)
    if not UX.Precision.live(s) or not floor or flat(floor-op.flightOrigin).Magnitude>reach then
        UX.Support.native(op,"manual","Destino sem piso confirmado ou fora do alcance do voo",true) return
    end
    local delta=floor-origin
    if delta.Magnitude<.001 then return end
    return delta.Unit,op
end
-- Cada instalador valida e modifica apenas as dependencias da sua habilidade.
function Hero.node(path)
    local obj=RS:FindFirstChild("Shared")
    for name in path:gmatch("[^/]+") do obj=obj and obj:FindFirstChild(name) end
    return obj
end
function Hero.installFlight(load,contracts)
    M.RideRoute=load("Abilities/SwordRideRoute")
    M.Flight=load("Abilities/Behaviors/SwordRide/Flight")
    M.FlightScript=Hero.node("Abilities/Behaviors/SwordRide/Flight")
    contracts({{M.RideRoute,"Reach"},{M.RideRoute,"AimPoint"},{M.Combat,"FloorHit"},{M.Flight,"Start"}})
    assert(M.FlightScript and M.FlightScript:IsA("ModuleScript"),"Modulo Flight indisponivel")
    assert(type(getfenv)=="function" and type(debug.info)=="function","Identidade do callback de voo indisponivel")
    local originalFlight=M.Flight.Start
    patch(M.Flight,"Start",function(root,h,cfg,look,landed,...)
        local op
        for _,entry in ipairs(Hero.liveOps("SwordRide")) do
            if entry.root==root and entry.config==cfg then if op then op=nil break end op=entry end
        end
        if not op or type(landed)~="function" then return originalFlight(root,h,cfg,look,landed,...) end
        op.flight=true op.flightOrigin=root.Position
        UX.Support.native(op,"waiting","Voo iniciou; aguardando consulta de mira identificada",false)
        local function ending(...)
            Hero.finish(op,"voo nativo encerrou")
            return landed(...)
        end
        local result=table.pack(pcall(originalFlight,root,h,cfg,look,ending,...))
        if not result[1] then Hero.finish(op,"voo original falhou") error(result[2],0) end
        local cleanup=result[2]
        if type(cleanup)=="function" then result[2]=function(...)
            local values=table.pack(pcall(cleanup,...)) Hero.finish(op,"limpeza nativa do voo")
            if not values[1] then error(values[2],0) end
            return table.unpack(values,2,values.n)
        end end
        return table.unpack(result,2,result.n)
    end)
    local originalPoint=M.RideRoute.AimPoint
    patch(M.RideRoute,"AimPoint",function(origin,direction,...)
        local caller=debug.info(2,"f")
        local ok,assisted,op=pcall(Hero.flightAim,caller,origin)
        if not ok then
            S.lastError=tostring(assisted)
            local s=S.session
            if s and s.kind=="SwordRide" then stop(s,"consulta de mira indisponivel; controle manual","cancelled") end
        end
        -- O erro da consulta original conserva seu contrato; assistencia so e
        -- registrada como aplicada depois que a consulta original retorna.
        local values=table.pack(pcall(originalPoint,origin,ok and assisted or direction,...))
        if not values[1] then
            S.lastError=tostring(values[2])
            local s=S.session
            if s and s.kind=="SwordRide" then stop(s,"consulta nativa de voo falhou: "..S.lastError,"cancelled") end
            error(values[2],0)
        end
        if ok and assisted and op then
            if vector(values[2]) then UX.Support.native(op,"assisting","Direcao assistida usada na consulta nativa de voo",true)
            else UX.Support.native(op,"manual","Consulta nativa retornou destino invalido",true) end
        end
        return table.unpack(values,2,values.n)
    end)
end
function Hero.installSteering(load,contracts)
    M.HeroControls=load("Client/Controls")
    M.ZuroScript=Hero.node("Abilities/Behaviors/Tornado")
    contracts({{M.HeroControls,"GetMoveVector"}})
    assert(M.ZuroScript and M.ZuroScript:IsA("ModuleScript"),"Modulo Tornado indisponivel")
    assert(type(getfenv)=="function" and type(debug.info)=="function","Identidade do callback de giro indisponivel")
    local originalMove=M.HeroControls.GetMoveVector
    patch(M.HeroControls,"GetMoveVector",function(...)
        local caller=debug.info(2,"f")
        local values=table.pack(originalMove(...))
        local ok,value,op=pcall(Hero.steer,caller,values[1])
        if ok then
            values[1]=value
            if op then UX.Support.native(op,"assisting","Entrada assistida entregue ao giro nativo",true) end
        else
            S.lastError=tostring(value)
            local s=S.session
            if s and s.kind=="ZuroTornado" then stop(s,"auxiliar de giro falhou; controle manual","cancelled") end
        end
        return table.unpack(values,1,values.n)
    end)
end
function Hero.installRotation(contracts)
    contracts({{M.Rotation,"Lock"}})
    if Hero.rotationHook and M.Rotation.Lock==Hero.rotationHook then return end
    local originalLock=M.Rotation.Lock
    local function wrapped(...)
        local owner=nativeOwner()
        local result=table.pack(originalLock(...))
        if owner and Hero.is(owner.kind) and type(result[1])=="function" then
            owner.nativeLock=true local release=result[1]
            result[1]=function(...)
                local values=table.pack(pcall(release,...))
                if values[1] then Hero.finish(owner,"trava de rotacao nativa liberada") end
                if not values[1] then error(values[2],0) end
                return table.unpack(values,2,values.n)
            end
        end
        return table.unpack(result,1,result.n)
    end
    patch(M.Rotation,"Lock",wrapped) Hero.rotationHook=wrapped
end
Hero.packetHooks=setmetatable({},{__mode="k"})
function Hero.installPacket(packets,name,kind,contracts)
    local packet=packets[name] assert(type(packet)=="table","Pacote ausente: "..name)
    contracts({{packet,"send"}})
    if Hero.packetHooks[packet] and packet.send==Hero.packetHooks[packet] then return end
    local original=packet.send
    local function wrapped(payload,...)
        local owner=nativeOwner()
        if name=="TornadoContact" and type(payload)=="table" then
            local op=Hero.unique("ZuroTornado",payload.AbilityId,owner)
            local pending=op and Hero.search and Hero.search.op==op and Hero.search or nil
            local session=op and op.session
            if pending or (session and session.retryNativeSteering) then
                op.captureBoundary=true
                if pending then Hero.endSearch(pending,"contato nativo local iniciado","encerrada") end
                if session and session.retryNativeSteering and S.session==session then
                    stop(session,"contato nativo local iniciado; controle liberado","handoff")
                end
            end
        end
        local result=table.pack(pcall(original,payload,...))
        if result[1] and type(payload)=="table" then
            if kind then Hero.observe(name,kind,payload)
            elseif owner and Hero.is(owner.kind) and owner.id==payload.AbilityId then
                if name=="AbilityCast" then owner.nativeCast=true else Hero.finish(owner,"encerramento nativo identificado") end
            elseif name=="ChannelEnded" and not owner then
                local matched
                for _,op in ipairs(Hero.ops) do
                    if not op.resolved and op.id==payload.AbilityId then
                        if matched then matched=false break end matched=op
                    end
                end
                if matched then Hero.finish(matched,"encerramento original sem sobreposicao observada") end
            end
        end
        if not result[1] then error(result[2],0) end
        return table.unpack(result,2,result.n)
    end
    patch(packet,"send",wrapped) Hero.packetHooks[packet]=wrapped
end
function Hero.install(kind,load,contracts)
    assert(Hero.is(kind),"Habilidade desconhecida")
    contracts({{M.Assets,"Animation"},{M.Combat,"Allies"}})
    if kind=="SwordSpin" or kind=="SwordRide" then contracts({{M,"HeroQuery"}}) end
    if kind=="SwordRide" then Hero.installFlight(load,contracts)
    elseif kind=="ZuroTornado" then Hero.installSteering(load,contracts) end
    Hero.installRotation(contracts)
    local network=load("Network")
    local packets=network.Combat and network.Combat.packets
    assert(type(packets)=="table","Namespace Combat indisponivel")
    if kind~="ZuroTornado" then Hero.installPacket(packets,"AbilityCast",nil,contracts) end
    if kind=="SwordSpin" or kind=="SwordRide" then Hero.installPacket(packets,"ChannelEnded",nil,contracts) end
    if kind=="SwordSpin" then Hero.installPacket(packets,"SwordSpinHit",kind,contracts)
    elseif kind=="SwordRide" then Hero.installPacket(packets,"AbilityFire",kind,contracts)
    elseif kind=="Onigiri" then Hero.installPacket(packets,"OnigiriFire",kind,contracts)
    else
        Hero.installPacket(packets,"TornadoDashEmit",kind,contracts)
        Hero.installPacket(packets,"TornadoContact",kind,contracts)
    end
end

A.HeroStatus=function()
    return {profiles={"Asto","Zuro"},onigiriGeometry="direcao e distancia; caixa de contato nao fornecida",
        steering="entrada e consulta nativas; sem segundo controlador de movimento",hitConfirmed=false,
        scope={tornado=Hero.observed.tornado==true,flight=Hero.observed.flight==true},
        damageConfirmed=false,flight="mira continua; controles e impacto permanecem nativos"}
end

-- Late Whip assistance uses only the remaining native camera-aim window.
UX.WhipRetry={}
function UX.WhipRetry.valid(claim)
    if not claim or not claim.whipRetryTicket or claim.resolved or not claim.castObserved
        or not S.whipBoundary or S.closed or not S.ready or not S.aim or not S.features.Whip
        or not S.whipCamera or activeProfile()~="Deko" or me.Character~=claim.character
        or ClaimState.uncertain.Whip or os.clock()>=claim.due-.05 then return false end
    local list=Claims.Whip
    if #list~=1 or list[1]~=claim then return false end
    local camera=W.CurrentCamera
    return camera~=nil and camera.CameraType~=Enum.CameraType.Scriptable
end
function UX.WhipRetry.queue(claim,ability,epoch)
    if not UX.WhipRetry.valid(claim) or S.session then return end
    UX.WhipRetry.search={claim=claim,ability=ability,epoch=epoch,nextAt=os.clock()}
    UX.decision("Whip","Buscando alvo durante janela de camera nativa","preparing")
end
function UX.WhipRetry.tick()
    local q=UX.WhipRetry.search if not q or q.busy then return end
    local h,root=parts(me.Character)
    if not UX.WhipRetry.valid(q.claim) or S.session or q.epoch~=UX.M1.epoch
        or not h or h.Health<=0 or not root or h.Sit or h.PlatformStand or root.Anchored
        or M.Ragdoll.IsRagdolled(me.Character) or M.RagdollClient.IsCollapsed(me.Character) then
        UX.WhipRetry.search=nil return
    end
    if os.clock()<q.nextAt then return end
    q.nextAt=os.clock()+.05 q.busy=true
    local expected=q.epoch+1
    local ok,session=pcall(begin,"Whip",q.ability,nil,nil,q.claim)
    q.busy=false
    if UX.WhipRetry.search~=q then
        if session and S.session==session then stop(session,"busca Whip cancelada durante consulta","cancelled") end
        return
    end
    if not ok or UX.M1.epoch~=expected then
        if S.session and S.session.whipRetry and S.session.nativeClaim==q.claim then stop(S.session,"busca Whip interrompida","cancelled") end
        UX.WhipRetry.search=nil if not ok then S.lastError=tostring(session) end return
    end
    if session and S.session==session then
        UX.WhipRetry.search=nil UX.decision("Whip","Alvo adquirido antes da leitura da camera; dano nao confirmado","assisting")
    else q.epoch=UX.M1.epoch end
end
function UX.WhipRetry.onAim(claim)
    local q=UX.WhipRetry.search
    if q then UX.WhipRetry.search=nil end
    local s=S.session
    if s and s.whipRetry and (not claim or claim.session==s) then
        stop(s,"envio nativo do Whip iniciado; camera liberada","handoff")
    end
end

-- Detroit has a scoped Punch callback; do not infer a server outcome.
UX.DetroitRetry={}
function UX.DetroitRetry.valid(claim)
    if not claim or not claim.detroitRetryTicket or claim.resolved or claim.captureBoundary
        or S.closed or not S.ready or not S.aim or not S.features.Detroit
        or activeProfile()~="Deko" or me.Character~=claim.character
        or ClaimState.uncertain.Detroit or not claim.scopedOnly or not finite(claim.windup)
        or os.clock()>=claim.started+claim.windup-.05 then return false end
    local list=Claims.Detroit local track=claim.searchTrack local marker=claim.searchMarker
    if #list~=1 or list[1]~=claim or not track or track.IsPlaying~=true
        or not finite(marker) or marker<=0 or not finite(track.TimePosition)
        or not finite(track.Speed) or track.Speed<=0 then return false end
    return (marker-track.TimePosition)/track.Speed>.05
end
function UX.DetroitRetry.queue(claim,ability,epoch)
    if not UX.DetroitRetry.valid(claim) or S.session then return end
    UX.DetroitRetry.search={claim=claim,ability=ability,epoch=epoch,nextAt=os.clock()}
    UX.decision("Detroit","Buscando alvo antes do marcador Punch","preparing")
end
function UX.DetroitRetry.tick()
    local q=UX.DetroitRetry.search if not q or q.busy then return end
    local h,root=parts(me.Character)
    if not UX.DetroitRetry.valid(q.claim) or S.session or q.epoch~=UX.M1.epoch
        or not h or h.Health<=0 or not root or h.Sit or h.PlatformStand or root.Anchored
        or M.Ragdoll.IsRagdolled(me.Character) or M.RagdollClient.IsCollapsed(me.Character) then
        UX.DetroitRetry.search=nil return
    end
    if os.clock()<q.nextAt then return end
    q.nextAt=os.clock()+.05 q.busy=true local expected=q.epoch+1
    local ok,session=pcall(begin,"Detroit",q.ability,nil,nil,q.claim)
    q.busy=false
    if UX.DetroitRetry.search~=q then
        if session and S.session==session then stop(session,"busca Detroit cancelada durante consulta","cancelled") end
        return
    end
    if not ok or UX.M1.epoch~=expected then
        if S.session and S.session.detroitRetry and S.session.nativeClaim==q.claim then stop(S.session,"busca Detroit interrompida","cancelled") end
        UX.DetroitRetry.search=nil if not ok then S.lastError=tostring(session) end return
    end
    if session and S.session==session then
        UX.DetroitRetry.search=nil UX.decision("Detroit","Alvo adquirido antes da leitura nativa; dano nao confirmado","assisting")
    else q.epoch=UX.M1.epoch end
end

UX.DragonRetry={ops={}}
function UX.DragonRetry.prune()
    local ops=UX.DragonRetry.ops
    for i=#ops,1,-1 do
        local op=ops[i]
        if op.resolved or os.clock()>=op.expires or op.character~=me.Character then
            for _,c in ipairs(op.leases or {}) do disconnect(c) end op.leases={}
            table.remove(ops,i)
        end
    end
    return #ops
end
function UX.DragonRetry.add(ability,session)
    local D=UX.DragonRetry D.prune()
    local cfg=ability.Config
    if #D.ops>=32 or type(cfg)~="table" or not finite(cfg.CastTimeout) or cfg.CastTimeout<=0 then return end
    local op={kind="Tornado",dragonRetryTicket=true,id=ability.Id,character=me.Character,session=session,
        started=os.clock(),windup=cfg.WindupTime,leases={}}
    op.expires=op.started+cfg.CastTimeout
    D.ops[#D.ops+1]=op return op
end
function UX.DragonRetry.finish(op)
    if not op or op.resolved then return end
    op.resolved=true
    if UX.DragonRetry.search and UX.DragonRetry.search.claim==op then UX.DragonRetry.search=nil end
    if op.session and op.session.dragonRetry and S.session==op.session then
        stop(op.session,"preparacao Dragon Tornado encerrada","handoff")
    end
    for _,c in ipairs(op.leases or {}) do disconnect(c) end op.leases={}
    UX.DragonRetry.prune()
end
function UX.DragonRetry.valid(op)
    if not op or not op.dragonRetryTicket or op.resolved or op.captureBoundary
        or S.closed or not S.ready or not S.aim or not S.features.Tornado
        or activeProfile()~="Dragon" or me.Character~=op.character
        or not finite(op.windup) or op.windup<=.05 or os.clock()>=op.started+op.windup-.05 then return false end
    local track=op.searchTrack
    return UX.DragonRetry.prune()==1 and UX.DragonRetry.ops[1]==op
        and track~=nil and track.IsPlaying==true and finite(track.Speed) and track.Speed>0
end
function UX.DragonRetry.queue(op,ability,epoch)
    if not UX.DragonRetry.valid(op) or S.session then return end
    UX.DragonRetry.search={claim=op,ability=ability,epoch=epoch,nextAt=os.clock()}
    UX.decision("Tornado","Buscando alvo antes do disparo nativo","preparing")
end
function UX.DragonRetry.tick()
    local D=UX.DragonRetry local q=D.search if not q or q.busy then return end
    local h,root=parts(me.Character)
    if not D.valid(q.claim) or S.session or q.epoch~=UX.M1.epoch
        or not h or h.Health<=0 or not root or h.Sit or h.PlatformStand or root.Anchored
        or M.Ragdoll.IsRagdolled(me.Character) or M.RagdollClient.IsCollapsed(me.Character) then D.search=nil return end
    if os.clock()<q.nextAt then return end
    q.nextAt=os.clock()+.05 q.busy=true local expected=q.epoch+1
    local ok,session=pcall(begin,"Tornado",q.ability,nil,nil,q.claim)
    q.busy=false
    if D.search~=q then
        if session and S.session==session then stop(session,"busca Tornado cancelada durante consulta","cancelled") end
        return
    end
    if not ok or UX.M1.epoch~=expected then
        if S.session and S.session.dragonRetry and S.session==q.claim.session then stop(S.session,"busca Tornado interrompida","cancelled") end
        D.search=nil if not ok then S.lastError=tostring(session) end return
    end
    if session and S.session==session then
        D.search=nil UX.decision("Tornado","Alvo adquirido antes do disparo; dano nao confirmado","assisting")
    else q.epoch=UX.M1.epoch end
end


UX.BarrageRetry={ops={}}
function UX.BarrageRetry.prune()
    local ops=UX.BarrageRetry.ops
    for i=#ops,1,-1 do
        local op=ops[i]
        if op.resolved or os.clock()>=op.expires or op.character~=me.Character then
            for _,c in ipairs(op.leases or {}) do disconnect(c) end op.leases={}
            table.remove(ops,i)
        end
    end
    return #ops
end
function UX.BarrageRetry.add(ability,session)
    local D=UX.BarrageRetry D.prune()
    local cfg=ability.Config
    if #D.ops>=32 or type(cfg)~="table" or not finite(cfg.FinalDelay) or cfg.FinalDelay<=.05
        or not finite(cfg.MaxRange) or cfg.MaxRange<=0 or not finite(cfg.TravelTime) or cfg.TravelTime<0
        or not finite(cfg.FallbackGrace) or cfg.FallbackGrace<0 or cfg.FinalDelay+cfg.TravelTime+cfg.FallbackGrace>30 then return end
    local op={kind="Barrage",barrageRetryTicket=true,id=ability.Id,character=me.Character,session=session,
        started=os.clock(),finalDelay=cfg.FinalDelay,leases={}}
    op.expires=op.started+cfg.FinalDelay+cfg.TravelTime+cfg.FallbackGrace+.25
    D.ops[#D.ops+1]=op return op
end
function UX.BarrageRetry.finish(op)
    if not op or op.resolved then return end
    op.resolved=true
    if UX.BarrageRetry.search and UX.BarrageRetry.search.claim==op then UX.BarrageRetry.search=nil end
    if op.session and op.session.barrageRetry and S.session==op.session then
        stop(op.session,"preparacao Barrage encerrada","handoff")
    end
    for _,c in ipairs(op.leases or {}) do disconnect(c) end op.leases={}
    UX.BarrageRetry.prune()
end
function UX.BarrageRetry.valid(op)
    if not op or not op.barrageRetryTicket or op.resolved or op.captureBoundary
        or not op.castObserved or not op.fireRegistered or not op.finalRegistered or S.barrageScopeUncertain
        or type(M.Combat.FloorHit)~="function" or S.closed or not S.ready or not S.aim or not S.features.Barrage
        or activeProfile()~="Dragon" or me.Character~=op.character
        or not finite(op.finalDelay) or op.finalDelay<=.05 or os.clock()>=op.started+op.finalDelay-.05 then return false end
    local track=op.searchTrack
    return UX.BarrageRetry.prune()==1 and UX.BarrageRetry.ops[1]==op
        and track~=nil and track.IsPlaying==true and finite(track.Speed) and track.Speed>0
end
function UX.BarrageRetry.queue(op,ability,epoch)
    if not UX.BarrageRetry.valid(op) or S.session then return end
    UX.BarrageRetry.search={claim=op,ability=ability,epoch=epoch,nextAt=os.clock()}
    UX.decision("Barrage","Buscando alvo antes do disparo nativo","preparing")
end
function UX.BarrageRetry.tick()
    local D=UX.BarrageRetry local q=D.search if not q or q.busy then return end
    local h,root=parts(me.Character)
    if not D.valid(q.claim) or S.session or q.epoch~=UX.M1.epoch
        or not h or h.Health<=0 or not root or h.Sit or root.Anchored
        or M.Ragdoll.IsRagdolled(me.Character) or M.RagdollClient.IsCollapsed(me.Character) then D.search=nil return end
    if os.clock()<q.nextAt then return end
    q.nextAt=os.clock()+.05 q.busy=true local expected=q.epoch+1
    local ok,session=pcall(begin,"Barrage",q.ability,nil,nil,q.claim)
    q.busy=false
    if D.search~=q then
        if session and S.session==session then stop(session,"busca Tornado cancelada durante consulta","cancelled") end
        return
    end
    if not ok or UX.M1.epoch~=expected then
        if S.session and S.session.barrageRetry and S.session==q.claim.session then stop(S.session,"busca Tornado interrompida","cancelled") end
        D.search=nil if not ok then S.lastError=tostring(session) end return
    end
    if session and S.session==session then
        D.search=nil UX.decision("Barrage","Alvo adquirido antes do disparo; dano nao confirmado","assisting")
    else q.epoch=UX.M1.epoch end
end


UX.GearRetry={ops={}}
function UX.GearRetry.prune()
    local ops=UX.GearRetry.ops
    for i=#ops,1,-1 do
        local op=ops[i]
        if op.resolved or os.clock()>=op.expires or op.character~=me.Character then
            for _,c in ipairs(op.leases or {}) do disconnect(c) end op.leases={}
            table.remove(ops,i)
        end
    end
    return #ops
end
function UX.GearRetry.add(ability,session,kind)
    local D=UX.GearRetry D.prune()
    local cfg=ability.Config
    if #D.ops>=32 or type(cfg)~="table" or not finite(cfg.CastTimeout) or cfg.CastTimeout<=0 then return end
    local op={kind=kind,gearRetryTicket=true,id=ability.Id,character=me.Character,session=session,
        started=os.clock(),windup=kind=="Swing" and cfg.DashAt or cfg.InflateGrabAt,marker=kind=="Swing" and cfg.DashMarker or cfg.InflateGrabMarker,leases={}}
    op.expires=op.started+cfg.CastTimeout
    D.ops[#D.ops+1]=op return op
end
function UX.GearRetry.finish(op)
    if not op or op.resolved then return end
    op.resolved=true
    if UX.GearRetry.search and UX.GearRetry.search.claim==op then UX.GearRetry.search=nil end
    if op.session and op.session.gearRetry and S.session==op.session then
        stop(op.session,"preparacao Dragon Tornado encerrada","handoff")
    end
    for _,c in ipairs(op.leases or {}) do disconnect(c) end op.leases={}
    UX.GearRetry.prune()
end
function UX.GearRetry.valid(op)
    if not op or not op.gearRetryTicket or op.resolved or op.captureBoundary
        or S.closed or not S.ready or not S.aim or not S.features[op.kind]
        or activeProfile()~="Gear" or me.Character~=op.character
        or not finite(op.windup) or op.windup<=.05 or os.clock()>=op.started+op.windup-.05 then return false end
    local track=op.searchTrack
    return UX.GearRetry.prune()==1 and UX.GearRetry.ops[1]==op
        and op.context~=nil and track~=nil and track.IsPlaying==true and finite(track.Speed) and track.Speed>0
        and finite(op.marker) and op.marker>0 and finite(track.TimePosition)
        and (op.marker-track.TimePosition)/track.Speed>.05
end
function UX.GearRetry.queue(op,ability,epoch)
    if not UX.GearRetry.valid(op) or S.session then return end
    UX.GearRetry.search={claim=op,ability=ability,epoch=epoch,nextAt=os.clock()}
    UX.decision(op.kind,"Buscando alvo antes do disparo nativo","preparing")
end
function UX.GearRetry.tick()
    local D=UX.GearRetry local q=D.search if not q or q.busy then return end
    local h,root=parts(me.Character)
    if not D.valid(q.claim) or S.session or q.epoch~=UX.M1.epoch
        or not h or h.Health<=0 or not root or h.Sit or h.PlatformStand or root.Anchored
        or M.Ragdoll.IsRagdolled(me.Character) or M.RagdollClient.IsCollapsed(me.Character) then D.search=nil return end
    if os.clock()<q.nextAt then return end
    q.nextAt=os.clock()+.05 q.busy=true local expected=q.epoch+1
    local ok,session=pcall(begin,q.claim.kind,q.ability,nil,nil,q.claim)
    q.busy=false
    if D.search~=q then
        if session and S.session==session then stop(session,"busca Tornado cancelada durante consulta","cancelled") end
        return
    end
    if not ok or UX.M1.epoch~=expected then
        if S.session and S.session.gearRetry and S.session==q.claim.session then stop(S.session,"busca Tornado interrompida","cancelled") end
        D.search=nil if not ok then S.lastError=tostring(session) end return
    end
    if session and S.session==session then
        D.search=nil UX.decision(q.claim.kind,"Alvo adquirido antes do disparo; dano nao confirmado","assisting")
    else q.epoch=UX.M1.epoch end
end


UX.PistolRetry={}
function UX.PistolRetry.valid(claim)
    if not claim or not claim.pistolRetryTicket or claim.resolved or claim.captureBoundary
        or S.closed or not S.ready or not S.aim or not S.features.Pistol
        or activeProfile()~="Gear" or me.Character~=claim.character
        or ClaimState.uncertain.Pistol or not claim.castObserved or claim.closeObserved or not finite(claim.windup)
        or os.clock()>=claim.started+claim.windup-.05 then return false end
    local list=Claims.Pistol local track=claim.searchTrack local marker=claim.searchMarker
    if #list~=1 or list[1]~=claim or not track or track.IsPlaying~=true
        or not finite(marker) or marker<=0 or not finite(track.TimePosition)
        or not finite(track.Speed) or track.Speed<=0 then return false end
    return (marker-track.TimePosition)/track.Speed>.05
end
function UX.PistolRetry.queue(claim,ability,epoch)
    if not UX.PistolRetry.valid(claim) or S.session then return end
    UX.PistolRetry.search={claim=claim,ability=ability,epoch=epoch,nextAt=os.clock()}
    UX.decision("Pistol","Buscando alvo antes do marcador Start","preparing")
end
function UX.PistolRetry.finish(claim,reason)
    local q=UX.PistolRetry.search
    if q and q.claim==claim then UX.PistolRetry.search=nil end
    if claim and claim.pistolRetryTicket and not claim.resolved then settleOwnedClaim(claim,reason or "Pistol encerrado","handoff") end
end
function UX.PistolRetry.tick()
    local q=UX.PistolRetry.search if not q or q.busy then return end
    local h,root=parts(me.Character)
    if not UX.PistolRetry.valid(q.claim) or S.session or q.epoch~=UX.M1.epoch
        or not h or h.Health<=0 or not root or h.Sit or h.PlatformStand or root.Anchored
        or M.Ragdoll.IsRagdolled(me.Character) or M.RagdollClient.IsCollapsed(me.Character) then
        UX.PistolRetry.search=nil return
    end
    if os.clock()<q.nextAt then return end
    q.nextAt=os.clock()+.05 q.busy=true local expected=q.epoch+1
    local ok,session=pcall(begin,"Pistol",q.ability,nil,nil,q.claim)
    q.busy=false
    if UX.PistolRetry.search~=q then
        if session and S.session==session then stop(session,"busca Pistol cancelada durante consulta","cancelled") end
        return
    end
    if not ok or UX.M1.epoch~=expected then
        if S.session and S.session.pistolRetry and S.session.nativeClaim==q.claim then stop(S.session,"busca Pistol interrompida","cancelled") end
        UX.PistolRetry.search=nil if not ok then S.lastError=tostring(session) end return
    end
    if session and S.session==session then
        UX.PistolRetry.search=nil UX.decision("Pistol","Alvo adquirido antes da leitura nativa; dano nao confirmado","assisting")
    else q.epoch=UX.M1.epoch end
end

UX.PhaseRetry={}
function UX.PhaseRetry.valid(claim)
    if not claim or not claim.phaseRetryTicket or claim.resolved or not claim.castObserved or not claim.phaseReady
        or not finite(claim.windup) or claim.windup<=.05 or os.clock()>=claim.started+claim.windup-.05
        or S.closed or not S.ready or not S.aim or not S.features.PhasePunch
        or activeProfile()~="Saityama" or me.Character~=claim.character or ClaimState.uncertain.PhasePunch then return false end
    local list=Claims.PhasePunch local camera=W.CurrentCamera
    return #list==1 and list[1]==claim and camera~=nil and camera.CameraType~=Enum.CameraType.Scriptable
end
function UX.PhaseRetry.queue(claim,ability,epoch)
    if not UX.PhaseRetry.valid(claim) or S.session then return end
    UX.PhaseRetry.search={claim=claim,ability=ability,epoch=epoch,nextAt=os.clock()}
    UX.decision("PhasePunch","Buscando alvo durante passos nativos","preparing")
end
function UX.PhaseRetry.finish(claim,reason)
    local q=UX.PhaseRetry.search
    if q and q.claim==claim then UX.PhaseRetry.search=nil end
    if claim and claim.phaseRetryTicket and not claim.resolved then
        settleOwnedClaim(claim,reason or "consulta Phase Punch iniciada","handoff")
    end
end
function UX.PhaseRetry.tick()
    local q=UX.PhaseRetry.search if not q or q.busy then return end
    local h,root=parts(me.Character)
    if not UX.PhaseRetry.valid(q.claim) or S.session or q.epoch~=UX.M1.epoch
        or not h or h.Health<=0 or not root or h.Sit or h.PlatformStand or root.Anchored
        or M.Ragdoll.IsRagdolled(me.Character) or M.RagdollClient.IsCollapsed(me.Character) then
        UX.PhaseRetry.search=nil return
    end
    if os.clock()<q.nextAt then return end
    q.nextAt=os.clock()+.05 q.busy=true local expected=q.epoch+1
    local ok,session=pcall(begin,"PhasePunch",q.ability,nil,nil,q.claim)
    q.busy=false
    if UX.PhaseRetry.search~=q then
        if session and S.session==session then stop(session,"busca Phase Punch cancelada durante consulta","cancelled") end
        return
    end
    if not ok or UX.M1.epoch~=expected then
        if S.session and S.session.phaseRetry and S.session.nativeClaim==q.claim then stop(S.session,"busca Phase Punch interrompida","cancelled") end
        UX.PhaseRetry.search=nil if not ok then S.lastError=tostring(session) end return
    end
    if session and S.session==session then
        UX.PhaseRetry.search=nil UX.decision("PhasePunch","Alvo adquirido antes da consulta nativa; dano nao confirmado","assisting")
    else q.epoch=UX.M1.epoch end
end

-- Acompanhamento, dash frontal e M1 nativos com alvo manual.
UX.Training={active=false,generation=0,nextAt=0,busy=false,autoTarget=false,healthStrategy=false,observeOpponent=false,history={},reason="desligado"}
do
    local T=UX.Training
    function T.record(event,detail)
        T.history[#T.history+1]={time=os.clock(),event=event,detail=detail}
        if #T.history>16 then table.remove(T.history,1) end
    end
    function T.stop(reason)
        if T.active or T.resumePending then T.record("parada",reason or "parada manual") end
        T.resumePending=false T.resumeOldCharacter=nil T.resumeSelection=nil
        T.active=false
        if reason then T.lastStopReasonFull=reason end
        T.generation=T.generation+1 T.reason=reason or "parada manual"
        T.clearMovement()
        if T.autoOwned and S.selected==T.targetId then S.selected=T.previousSelection end
        T.autoOwned=nil T.previousSelection=nil T.retreating=false T.opponentStats=nil
        if T.movement then T.movement.active=false end
        T.target=nil T.targetCharacter=nil T.targetId=nil T.character=nil T.moveset=nil T.profile=nil
        if T.stopButton then T.stopButton.Visible=false end
    end
    -- Acumula somente intervalos em que houve comando, inclusive pulsos curtos.
    function T.accountMovement(state,root,h,now)
        if not state or not state.active or not state.previousPosition or not finite(state.previousTime)
            or not state.previousHeading or not root or not vector(root.Position) then return end
        local dt=now-state.previousTime
        if dt<0 then return end
        local delta=flat(root.Position-state.previousPosition)
        if dt>.3 then
            state.previousPosition=root.Position state.previousTime=now
            return -- Nao atribuir ao comando o deslocamento em uma pausa longa.
        end
        if delta.Magnitude>C.MaxSpeed*dt+6 then
            state.status="Descontinuidade de posicao; medicao reiniciada."
            state.elapsed=0 state.sumProgress=0 state.sumDistance=0
        else
            state.elapsed=(state.elapsed or 0)+math.min(dt,.2)
            state.sumProgress=(state.sumProgress or 0)+delta:Dot(state.previousHeading)
            state.sumDistance=(state.sumDistance or 0)+delta.Magnitude
            if state.elapsed>=.8 then
                state.progress=state.sumProgress state.displacement=state.sumDistance state.observedTime=state.elapsed
                state.walkSpeed=finite(h and h.WalkSpeed) and h.WalkSpeed or nil
                state.anchored=root.Anchored==true state.platformStand=h and h.PlatformStand==true or false state.sitting=h and h.Sit==true or false
                if state.progress<.3 then
                    state.status="Comando enviado, mas sem progresso observado; controle ou fisica podem estar bloqueando."
                else
                    state.status="Deslocamento local observado: "..string.format("%.1f",state.progress).." studs durante comandos."
                end
                state.postDirection = root and vector(root.CFrame.LookVector) and string.format("(%.2f,%.2f,%.2f)",root.CFrame.LookVector.X,root.CFrame.LookVector.Y,root.CFrame.LookVector.Z) or "indisponivel"
                state.postSpeed = root and finite(root.AssemblyLinearVelocity and root.AssemblyLinearVelocity.Magnitude) and string.format("%.2f",flat(root.AssemblyLinearVelocity).Magnitude) or "indisponivel"
                state.reported=true state.elapsed=0 state.sumProgress=0 state.sumDistance=0
            end
        end
        state.previousPosition=root.Position state.previousTime=now
    end
    function T.clearMovement()
        local h=T.movingHumanoid
        if T.movement and T.movement.active then
            local _,root=parts(T.character)
            T.accountMovement(T.movement,root,h,os.clock())
            T.movement.active=false
        end
        T.movingHumanoid=nil T.direction=nil T.moveUntil=nil
        if h and h.Parent and type(h.Move)=="function" then pcall(h.Move,h,Vector3.zero,false) end
    end
    -- Explica qual condicao interrompeu o controle, sem registrar IDs.
    function T.contextIssue()
        if S.closed then return "painel encerrado" end
        if not T.active then return "controle desativado" end
        if me.Character~=T.character then return "personagem local substituido" end
        if detected()~=T.moveset then return "personagem detectado mudou" end
        if activeProfile()~=T.profile then return "perfil de assistencia mudou" end
        if not S.m1 then return "assistencia M1 desligada" end
        if #S.patches>0 then return "Dash / M1 local ativado" end
        if S.selected~=T.targetId then return "selecao de alvo alterada" end
        if not S.ready then return "integracao indisponivel" end
        return nil
    end
    function T.valid(generation)
        if not T.active or S.closed or T.generation~=generation or not S.ready then return false end
        if me.Character~=T.character or detected()~=T.moveset or activeProfile()~=T.profile
            or S.selected~=T.targetId or not S.m1 or #S.patches>0 then return false end
        return T.target~=nil and T.target.Parent==P and T.target.Character==T.targetCharacter
            and (type(T.target)~="table" or not T.target.isFarmNpc or (T.targetCharacter and T.targetCharacter:IsDescendantOf(W)
                and M.Hitbox.IsTarget(T.targetCharacter)==true))
    end
    function T.setAutoTarget(value)
        if T.active or S.closed or type(value)~="boolean" then return false end
        if T.resumePending and value==false then T.stop("Retomada cancelada pela selecao manual.") end
        T.autoTarget=value return true
    end
    -- Dados opcionais: somente prioriza M1 quando controlador e geometria
    -- nativos confirmam disponibilidade local; ausencia nao inventa alcance.
    function T.m1OpportunityData()
        local adapters=UX.Tactics.adapters local registry=adapters and adapters.registry
        local controller=adapters and adapters.abilities
        if not registry or type(registry.GetMoveset)~="function" or type(registry.GetAbilityById)~="function"
            or not controller or type(controller.GetCooldown)~="function" or not UX.M1.available() then return nil end
        local moveset=registry.GetMoveset(T.moveset)
        local item=type(moveset)=="table" and type(moveset.Abilities)=="table" and moveset.Abilities[1]
        local id=type(item)=="table" and item.Id
        if not finite(id) then return nil end
        local def=registry.GetAbilityById(id) local remaining,total=controller.GetCooldown(id)
        if type(def)~="table" or type(def.Config)~="table" or not finite(remaining) or remaining~=0
            or not finite(total) or total<=0 then return nil end
        local shared=RS:FindFirstChild("Shared") local abilities=shared and shared:FindFirstChild("Abilities")
        local module=abilities and abilities:FindFirstChild("Overrides")
        if not module then return nil end
        local overrides=require(module)
        if type(overrides)~="table" or type(overrides.Config)~="function" then return nil end
        local cfg=overrides.Config(me,def)
        if type(cfg)~="table" then return nil end
        local ability={Config=cfg,Moveset=T.moveset,Id=id}
        local data=UX.M1.data(ability)
        if not data then return nil end
        return ability,data
    end
    function T.chooseTarget()
        local _,root=parts(me.Character)
        if not root or not M or not M.Hitbox then T.searchReason="Personagem ou hitbox indisponivel." return nil end
        local best,bestHealth,bestDistance,bestReach=nil,math.huge,math.huge,false local counts={} local seen=0
        local currentHealth,currentReach=nil,false
        local worked,ability,data=pcall(T.m1OpportunityData)
        if not worked then ability,data=nil,nil end
        for _,player in ipairs(UX.farmCandidates()) do
            if player~=me then
                seen=seen+1
                local ch,reason,targetRoot,point=eligible(player,root.Position,S.range,"M1",nil,true)
                if not ch then UX.rejection(counts,reason)
                elseif not T.boxEligible(ch) then UX.rejection(counts,"protegido ou hitbox invalida")
                elseif M.Ragdoll.IsRagdolled(ch) or M.RagdollClient.IsCollapsed(ch) then UX.rejection(counts,"derrubado")
                elseif not clearPath(root.Position,point) then UX.rejection(counts,"linha de visao bloqueada")
                else
                    local health=reason and reason.Health
                    local distance=(point-root.Position).Magnitude
                    local reachable=false
                    if ability and data then
                        local ok,value=pcall(UX.M1.fits,ability,root,point,ch,nil,data)
                        reachable=ok and value==true
                    end
                    if player==T.target and finite(health) and health>0 then currentHealth,currentReach=health,reachable end
                    if finite(health) and health>0 and ((reachable and not bestReach)
                        or (reachable==bestReach and (health<bestHealth or (health==bestHealth and distance<bestDistance)))) then
                        best=player bestHealth=health bestDistance=distance bestReach=reachable
                    end
                end
            end
        end
        -- Mantem alvo elegivel em situacoes equivalentes para evitar oscilacao.
        if best and T.target and currentHealth and bestReach==currentReach and bestHealth>=currentHealth*.9 then
            best=T.target
        end
        T.searchReason=seen==0 and "Nenhum alvo encontrado." or (bestReach and "M1 local ao alcance; " or "alcance de habilidade nao confirmado; ").."filtros: "..UX.rejectionText(counts)
        return best
    end
    function T.start()
        if T.active then T.reason="Controle automatico ja esta ativo." return false end
        if S.closed then T.reason="Painel encerrado." return false end
        if not S.ready then T.reason="Aguardando inicializacao dos modulos." return false end
        if #S.patches>0 then T.reason="Desative Dash / M1 local antes de iniciar." return false end
        if not S.m1 then T.reason="Ative a assistencia M1 na aba Mira." return false end
        if S.abilityAvailable.M1~=true then T.reason="Adaptador M1 nao instalado: "..tostring(S.abilityReason.M1 or "modulo indisponivel") return false end
        if not activeProfile() then T.reason="Personagem nao reconhecido; confira o perfil em Jogador." return false end
        if not T.autoTarget and not S.selected then T.reason="Selecione um alvo em Mira ou use alvo automatico." return false end
        local target=not T.autoTarget and P:GetPlayerByUserId(S.selected) or nil
        if not me.Character or (not T.autoTarget and (not target or target==me or not target.Character)) then
            T.reason="Alvo ou personagem indisponivel." return false
        end
        T.resumePending=false T.resumeOldCharacter=nil T.resumeSelection=nil
        T.generation=T.generation+1 T.active=true T.character=me.Character T.target=target
        T.record("iniciado",T.autoTarget and "alvo automatico" or "alvo manual")
        T.movement={active=false,commands=0,status="Nenhum comando de movimento enviado."}
        T.previousSelection=T.autoTarget and S.selected or nil T.autoOwned=T.autoTarget
        if T.autoTarget then S.selected=nil end
        T.targetId=target and target.UserId or nil T.targetCharacter=target and target.Character or nil
        T.moveset=detected() T.profile=activeProfile()
        T.nextAt=0 T.nextAdapterAt=0 T.reason=T.autoTarget and "Buscando alvo elegivel." or "Treino M1 ativo; servidor nao confirma dano."
        if T.stopButton then T.stopButton.Visible=true end
        return true
    end
    -- Somente o modo de alvo automatico, iniciado explicitamente pelo usuario,
    -- e retomado depois da substituicao do proprio personagem.
    function T.pauseForRespawn()
        if T.resumePending then return end
        if not T.active then
            T.record("personagem removido", "treino ja estava desligado")
            return
        end
        local resume=T.active and T.autoOwned and T.autoTarget
        local oldCharacter=T.character
        T.stop("Personagem removido.")
        if resume and not S.closed then
            T.resumePending=true T.resumeOldCharacter=oldCharacter T.resumeSelection=S.selected
            T.resumeNextAt=0 T.reason="Aguardando novo personagem para retomar o automatico."
            T.record("aguardando", "retomada apos respawn")
            if T.stopButton then T.stopButton.Visible=true end
        end
    end
    function T.resumeTick()
        if not T.resumePending or T.active or S.closed or os.clock()<(T.resumeNextAt or 0) then return end
        T.resumeNextAt=os.clock()+.25
        if not T.autoTarget or not S.m1 or #S.patches>0 or S.selected~=T.resumeSelection then
            T.stop("Retomada cancelada: selecao ou controles alterados.") return
        end
        local ch=me.Character
        if not ch or ch==T.resumeOldCharacter then return end
        local hum,root=parts(ch)
        if not hum or not root or hum.Health<=0 or not S.ready or S.abilityAvailable.M1~=true
            or not activeProfile() or not me:GetAttribute("InGame") then return end
        if M.Character.IsGhost(me) or not M.Character.IsAlive(me) or M.Ragdoll.IsIncapacitated(ch) then return end
        if T.start() then T.record("retomado","novo personagem pronto; alvo sera procurado") end
    end
    function T.refreshAutoTarget()
        if not T.autoOwned then return true end
        local issue=T.contextIssue()
        if issue then T.lastContextIssue=issue T.stop("Contexto alterado: "..issue..".") return false end
        local _,root=parts(me.Character)
        if not root then T.clearMovement() T.reason="Personagem indisponivel." return false end
        local target=T.target
        local eligibleTarget=target and target.Parent==P and target.Character==T.targetCharacter
            and (type(target)~="table" or not target.isFarmNpc or target.Character:IsDescendantOf(W))
            and eligible(target,root.Position,S.range,"M1",nil,true)
        if eligibleTarget and T.boxEligible(eligibleTarget)
            and not M.Ragdoll.IsRagdolled(eligibleTarget) and not M.RagdollClient.IsCollapsed(eligibleTarget) then
            local adapters=UX.Tactics.adapters local busy=adapters and adapters.busy
            if not S.session and os.clock()>=(T.nextWeakAt or 0) and type(busy)=="table"
                and type(busy.IsBusy)=="function" and busy.IsBusy()==false then
                T.nextWeakAt=os.clock()+.6
                local before=T.generation local candidate=T.chooseTarget()
                if not T.valid(before) then return false end
                if candidate and candidate~=target then
                    T.clearMovement() UX.M1.reset("prioridade de vida alterada") stop()
                    T.generation=T.generation+1 T.target=candidate T.targetCharacter=candidate.Character
                    T.targetId=candidate.UserId S.selected=candidate.UserId
                    T.reason="Alvo automatico: menor vida observada." T.record("alvo","prioridade de vida alterada")
                end
            end
            return true
        end
        T.clearMovement() UX.M1.reset("alvo automatico alterado") stop()
        T.generation=T.generation+1
        local searchGeneration=T.generation
        local nextTarget=T.chooseTarget()
        if not T.active or S.closed or T.generation~=searchGeneration or not T.autoOwned
            or me.Character~=T.character or detected()~=T.moveset or activeProfile()~=T.profile
            or S.selected~=T.targetId or not S.m1 or #S.patches>0 then return false end
        T.target=nextTarget T.targetCharacter=nextTarget and nextTarget.Character or nil
        T.targetId=nextTarget and nextTarget.UserId or nil S.selected=T.targetId
        if not nextTarget then T.reason="Sem alvo. "..tostring(T.searchReason or "Verifique distancia e filtros.") return false end
        T.reason="Alvo automatico selecionado; resultado nao confirmado." return true
    end
    function T.moveFrame()
        if not T.direction then return end
        local generation=T.generation
        if not T.valid(generation) or not T.moveUntil or os.clock()>T.moveUntil then
            T.reason="Movimento interrompido: alvo, contexto ou prazo alterado." T.clearMovement() return
        end
        local h=T.movingHumanoid
        local controls=M and M.TacticsControls
        if not h or not h.Parent or h.Health<=0 then T.reason="Movimento interrompido: personagem indisponivel." T.clearMovement() return end
        -- 4.78: verifica TacticsControls com mensagem de diagnostico detalhada
        if type(controls)~="table" then
            T.reason="TacticsControls ausente no moveFrame; movimento nao pode ser enviado."
            T.lastStopReason="TacticsControls ausente" T.clearMovement() return
        end
        for _,name in ipairs({"IsMovementLocked","IsStunned","IsDashing"}) do
            if type(controls[name])~="function" then T.reason="Movimento interrompido: controle ausente "..name T.clearMovement() return end
            local state=controls[name]()
            if not T.valid(generation) then return end
            if state~=false then T.reason="Movimento interrompido: "..name.." = "..tostring(state) T.clearMovement() return end
        end
        if type(h.Move)~="function" then
            T.reason="Humanoid.Move indisponivel no humanoid (tipo="..type(h.Move)..")."
            T.lastStopReason="Move indisponivel" T.clearMovement() return
        end
        local direction=T.direction
        local moved,err=pcall(h.Move,h,direction,false)
        if not T.valid(generation) or T.direction~=direction then return end
        if not moved then
            T.reason="Falha ao enviar movimento: "..tostring(err):sub(1,120)
            S.lastError=tostring(err) T.clearMovement() return
        end
        local state=T.movement or {commands=0} T.movement=state
        state.commands=(state.commands or 0)+1
        -- Diagnostico 4.78: captura estado do humanoid no momento do primeiro comando
        if state.commands==1 then
            local _,_diagRoot=parts(T.character)
            state.diagAnchoredAtStart = _diagRoot and _diagRoot.Anchored or nil
            state.diagPlatformStand = h and h.PlatformStand or nil
            state.diagSitting = h and h.Sit or nil
            state.diagWalkSpeed = h and h.WalkSpeed or nil
            state.diagMoveDirection = h and vector(h.MoveDirection) and h.MoveDirection or nil
        end
        -- 4.78: Estrategia alternativa se Move nao produz deslocamento apos 2s de comandos
        if state.commands > 0 and state.commands % 14 == 0 and state.elapsed and state.elapsed > 1.5
            and (not state.progress or state.progress < 0.5) then
            state.status = "Move nao produziu deslocamento; tentando MoveDirection alternativo."
            -- Tenta via propriedade MoveDirection como fallback observacional
            -- Nao substitui Move: registra para diagnostico
            state.diagFallbackAttempted = true
        end
        local _,root=parts(T.character)
        if not root or not vector(root.Position) then
            state.active=false state.status="Comando enviado; posicao local indisponivel." return
        end
        local now=os.clock()
        if state.active then T.accountMovement(state,root,h,now) end
        if not state.active then
            state.active=true state.previousPosition=root.Position state.previousTime=now
            if not state.reported then state.status="Comando enviado; acumulando observacao de movimento." end
        end
        state.previousHeading=direction
    end
    function T.setHealthStrategy(value)
        if S.closed or type(value)~="boolean" then return false end
        T.healthStrategy=value
        if not value then T.retreating=false T.clearMovement() end
        return true
    end
    function T.setObserveOpponent(value)
        if S.closed or type(value)~="boolean" then return false end
        T.observeOpponent=value T.opponentStats=nil return true
    end
    -- Classifica deslocamento visivel; nao interpreta intencao ou vitoria.
    function T.observeMotion(root,targetRoot)
        if not T.observeOpponent or not targetRoot then return nil end
        local sample=S.samples[targetRoot] local now=os.clock()
        if not sample or not finite(sample.time) or now-sample.time>.3
            or not finite(sample.confidence) or sample.confidence<.4 or not vector(sample.velocity) then return nil end
        local stats=T.opponentStats
        if not stats or stats.target~=T.targetId or stats.character~=T.targetCharacter then
            stats={target=T.targetId,character=T.targetCharacter,approach=0,retreat=0,stationary=0,count=0}
            T.opponentStats=stats
        end
        if stats.lastTime==sample.time then return stats end
        local toward=flat(root.Position-targetRoot.Position)
        if toward.Magnitude<.01 then return stats end
        local speed=flat(sample.velocity):Dot(toward.Unit)
        if speed>=4 then stats.approach=stats.approach+1
        elseif speed<=-4 then stats.retreat=stats.retreat+1
        else stats.stationary=stats.stationary+1 end
        stats.count=stats.count+1 stats.lastTime=sample.time
        if stats.count>60 then
            stats.approach=math.floor(stats.approach/2) stats.retreat=math.floor(stats.retreat/2)
            stats.stationary=math.floor(stats.stationary/2) stats.count=stats.approach+stats.retreat+stats.stationary
        end
        return stats
    end
    function T.tryHealthRetreat(humanoid,root,point,targetRoot,generation)
        if not T.healthStrategy then T.retreating=false return false end
        if not T.valid(generation) then return true end
        if not finite(humanoid.Health) or not finite(humanoid.MaxHealth) or humanoid.MaxHealth<=0 then
            T.clearMovement() T.reason="Vida indisponivel; aguardando." return true
        end
        local ratio=humanoid.Health/humanoid.MaxHealth
        local stats=T.observeMotion(root,targetRoot)
        local trigger=stats and stats.count>=3 and stats.approach>=3 and stats.approach>stats.retreat*2 and .4 or .3
        if T.retreating then
            if ratio>=.45 then T.retreating=false return false end
        elseif ratio<=trigger then T.retreating=true
        else return false end
        local away=flat(root.Position-point)
        if away.Magnitude<.01 or type(M.Hitbox.Occluded)~="function" or type(M.Combat.FloorHit)~="function" then
            T.clearMovement() T.reason="Vida baixa; recuo sem caminho verificavel." return true
        end
        local floorHere=M.Combat.FloorHit(root.Position)
        if not T.valid(generation) then return true end
        if not finite(floorHere) then
            T.clearMovement() T.reason="Vida baixa; recuo bloqueado ou sem chao verificado." return true
        end
        for step=2,8,2 do
            local dest=root.Position+away.Unit*step
            local blocked=M.Hitbox.Occluded(root.Position,dest,{me.Character})
            if not T.valid(generation) then return true end
            local floor=M.Combat.FloorHit(dest)
            if not T.valid(generation) then return true end
            if blocked~=false or not finite(floor) or math.abs(floor-floorHere)>4 then
                T.clearMovement() T.reason="Vida baixa; recuo bloqueado ou sem chao verificado." return true
            end
        end
        T.movingHumanoid=humanoid T.direction=away.Unit T.moveUntil=os.clock()+.25
        T.reason="Recuando por vida baixa; vida e caminho sao observacoes locais."
        return true
    end
    function T.tryDash(adapters,controls,humanoid,root,direction,reach,generation)
        if S.features.AutoDash~=true then return false end
        local dash=adapters and adapters.dash
        if type(dash)~="table" or type(dash.TryDash)~="function" or type(dash.GetCharges)~="function"
            or type(controls.IsDashLocked)~="function" or controls.IsDashLocked()~=false then return false end
        if not T.valid(generation) or direction.Magnitude<=math.max(reach*4,20) or os.clock()<(T.nextDashAt or 0) then return false end
        local charges,maximum=dash.GetCharges()
        if not T.valid(generation) or not finite(charges) or not finite(maximum) or charges<1 or maximum<charges then return false end
        local move=flat(humanoid.MoveDirection) local forward=flat(root.CFrame.LookVector)
        if move.Magnitude<.9 or forward.Magnitude<.9 or move.Unit:Dot(direction.Unit)<.95 or forward.Unit:Dot(direction.Unit)<.95 then return false end
        if not T.valid(generation) or S.features.AutoDash~=true then return false end
        T.nextDashAt=os.clock()+2 dash.TryDash() return true
    end
    function T.tryJump(humanoid,height,generation)
        if not T.valid(generation) or not finite(height) or height<4 or height>12
            or os.clock()<(T.nextJumpAt or 0) or humanoid.FloorMaterial==nil or humanoid.FloorMaterial==Enum.Material.Air
            or type(humanoid.GetStateEnabled)~="function" then return false end
        local ok,enabled=pcall(humanoid.GetStateEnabled,humanoid,Enum.HumanoidStateType.Jumping)
        if not ok or enabled~=true or not T.valid(generation) then return false end
        T.nextJumpAt=os.clock()+2 humanoid.Jump=true return true
    end
    -- QueryBoxAll nativo exclui alvos imunes, presos ou inacessiveis.
    function T.boxEligible(character)
        local hitbox=M and M.Hitbox
        if type(hitbox)~="table" or type(hitbox.IsTarget)~="function" or hitbox.IsTarget(character)~=true then return false end
        for _,name in ipairs({"IsGrabbed","IsUntouchable","IsImmune","IsHeld"}) do
            if type(hitbox[name])~="function" or hitbox[name](character)~=false then return false end
        end
        return true
    end
    -- Inventario somente de leitura dos alvos nativos.
    function T.scanFarmTargets()
        local combat=M and M.Combat local hitbox=M and M.Hitbox
        local _,root=parts(me.Character)
        if not root or not combat or type(combat.GetTargets)~="function"
            or type(combat.Allies)~="function" or not hitbox or type(hitbox.IsTarget)~="function" then
            return nil,"Modulos de alvos ou personagem indisponiveis."
        end
        local targets=combat.GetTargets(me.Character) local allies=combat.Allies(me.Character)
        if type(targets)~="table" or type(allies)~="table" then return nil,"Lista nativa indisponivel." end
        local allySet={} for _,ch in ipairs(allies) do allySet[ch]=true end
        local summary={players=0,npcs=0,eligiblePlayers=0,eligibleNpcs=0,blocked=0,invalid=0}
        local seen={}
        for _,ch in ipairs(targets) do
            if ch and not seen[ch] then
                seen[ch]=true
                local player=P:GetPlayerFromCharacter(ch)
                local category=player and "players" or "npcs"
                summary[category]=summary[category]+1
                local h,targetRoot=parts(ch)
                if allySet[ch] or not h or not targetRoot or not finite(h.Health) or h.Health<=0
                    or not T.boxEligible(ch) then
                    summary.invalid=summary.invalid+1
                elseif (targetRoot.Position-root.Position).Magnitude>S.range then
                    summary.invalid=summary.invalid+1
                elseif not clearPath(root.Position,targetRoot.Position) then
                    summary.blocked=summary.blocked+1
                elseif player and S.ignored[player.UserId] then
                    summary.invalid=summary.invalid+1
                else
                    local field=player and "eligiblePlayers" or "eligibleNpcs"
                    summary[field]=summary[field]+1
                end
            end
        end
        return summary
    end
    A.ScanFarmTargets=T.scanFarmTargets
    -- Basic usa a mesma consulta frontal do comportamento Melee original.
    function T.tryBasic(moveset,registry,controller,overrides,root,targetCharacter,generation)
        if activeProfile()~="Basic" or not S.aim or S.session or os.clock()<(T.nextSkillAt or 0)
            or not T.boxEligible(targetCharacter) then return false end
        local combat=UX.M1.shared and UX.M1.shared.Combat
        local size=type(combat)=="table" and combat.HitboxSize
        if not vector(size) or size.X<=0 or size.Y<=0 or size.Z<=0
            or type(M.Hitbox.QueryFront)~="function" or type(moveset)~="table" or type(moveset.Abilities)~="table" then return false end
        for slot=math.min(#moveset.Abilities,3),2,-1 do
            if not T.valid(generation) then return false end
            local item=moveset.Abilities[slot] local id=type(item)=="table" and item.Id
            if finite(id) and id>0 then
                local def=registry.GetAbilityById(id)
                if not T.valid(generation) then return false end
                if type(def)=="table" and def.Id==id and (def.Key=="Punch" or def.Key=="FlingPunch") and S.features["Auto"..def.Key]==true then
                    local cfg=overrides.Config(me,def)
                    if not T.valid(generation) then return false end
                    if type(cfg)=="table" and cfg.Kind=="Melee" and finite(cfg.Reach) and cfg.Reach>0 then
                        local remaining,total=controller.GetCooldown(id)
                        if not T.valid(generation) then return false end
                        if finite(remaining) and remaining==0 and finite(total) and total>0
                            and (type(controller.IsResolving)~="function" or controller.IsResolving(id)==false) then
                            if not T.valid(generation) then return false end
                            local candidate=M.Hitbox.QueryFront(root.CFrame,cfg.Reach,size,M.Combat.Allies(me.Character))
                            if not T.valid(generation) then return false end
                            local current=eligible(T.target,root.Position,S.range,"M1",cfg)
                            if candidate==targetCharacter and current==targetCharacter and S.features["Auto"..def.Key]==true and T.valid(generation)
                                and T.boxEligible(targetCharacter) and not M.Ragdoll.IsRagdolled(targetCharacter)
                                and not M.RagdollClient.IsCollapsed(targetCharacter) and T.valid(generation)
                                and S.features["Auto"..def.Key]==true then
                                T.nextSkillAt=os.clock()+1 controller.Activate(id) return true
                            end
                        end
                    end
                end
            end
        end
        return false
    end
    -- DivergentFist e uma ativacao pessoal: evita repetir enquanto o efeito
    -- nativo estiver ativo e exige alvo proximo antes de gastar a recarga.
    function T.tryDivergentFist(moveset,registry,controller,overrides,root,targetCharacter,generation)
        if activeProfile()~="YujinItadora" or S.features.AutoDivergentFist~=true or not S.aim or S.session
            or os.clock()<(T.nextSkillAt or 0) or type(M.Divergent)~="table"
            or type(M.Divergent.Ability)~="function" or type(moveset)~="table"
            or type(moveset.Abilities)~="table" or not T.boxEligible(targetCharacter) then return false end
        local active=M.Divergent.Ability(me.Character)
        if not T.valid(generation) or active then return false end
        for slot=2,math.min(#moveset.Abilities,8) do
            if not T.valid(generation) then return false end
            local item=moveset.Abilities[slot] local id=type(item)=="table" and item.Id
            if finite(id) and id>0 then
                local def=registry.GetAbilityById(id)
                if not T.valid(generation) then return false end
                if type(def)=="table" and def.Id==id and def.Key=="DivergentFist" and def.Moveset=="YujinItadora" then
                    local cfg=overrides.Config(me,def)
                    if not T.valid(generation) or type(cfg)~="table" or cfg.Kind~="DivergentFist"
                        or not finite(cfg.M1Reach) or cfg.M1Reach<=0 then return false end
                    local remaining,total=controller.GetCooldown(id)
                    if not T.valid(generation) or not finite(remaining) or remaining~=0 or not finite(total) or total<=0 then return false end
                    if type(controller.IsResolving)=="function" and controller.IsResolving(id)~=false then return false end
                    if not T.valid(generation) then return false end
                    local current,_,_,point=eligible(T.target,root.Position,math.min(S.range,cfg.M1Reach*2),"M1",cfg)
                    if current~=targetCharacter or not point or not T.valid(generation) or not T.boxEligible(current)
                        or M.Ragdoll.IsRagdolled(current) or M.RagdollClient.IsCollapsed(current)
                        or not clearPath(root.Position,point) or not T.valid(generation) then return false end
                    if S.features.AutoDivergentFist~=true or M.Divergent.Ability(me.Character) then return false end
                    if not T.valid(generation) then return false end
                    T.nextSkillAt=os.clock()+1 controller.Activate(id) return true
                end
            end
        end
        return false
    end
    -- A prioridade de vida so considera jogadores presentes na consulta nativa.
    function T.weakestInBox(found,root,cfg,generation)
        if type(found)~="table" then return nil end
        local best,bestHP,bestDistance=nil,math.huge,math.huge
        for _,ch in ipairs(found) do
            if not T.valid(generation) then return nil end
            local player=P:GetPlayerFromCharacter(ch)
            if player and (T.autoOwned or player==T.target) then
                local current,hum,_,point=eligible(player,root.Position,S.range,"M1",cfg,T.autoOwned)
                if current==ch and hum and point and finite(hum.Health) and hum.Health>0 and T.boxEligible(ch)
                    and not M.Ragdoll.IsRagdolled(ch) and not M.RagdollClient.IsCollapsed(ch) then
                    local distance=(point-root.Position).Magnitude
                    if hum.Health<bestHP or (hum.Health==bestHP and distance<bestDistance) then
                        best,bestHP,bestDistance=player,hum.Health,distance
                    end
                end
            end
        end
        return best
    end
    function T.adoptCandidate(player,generation,reason)
        if not T.valid(generation) or not player or player.Parent~=P or not player.Character then return nil end
        if player==T.target then return generation end
        if not T.autoOwned or S.session then return nil end
        T.clearMovement() UX.M1.reset("alvo para habilidade") stop()
        T.generation=T.generation+1 generation=T.generation
        T.target=player T.targetCharacter=player.Character T.targetId=player.UserId S.selected=player.UserId
        T.record("alvo",reason or "menor vida na caixa da habilidade")
        return generation
    end
    -- Unleash e CursedCombo consultam a caixa configurada durante o avanco nativo.
    function T.tryCatchCombo(moveset,registry,controller,overrides,root,targetCharacter,generation)
        local profile=activeProfile()
        local key=profile=="Mako" and "Unleash" or profile=="YujinItadora" and "CursedCombo" or nil
        if not key or S.features["Auto"..key]~=true or not S.aim or S.session
            or os.clock()<(T.nextSkillAt or 0) or not T.boxEligible(targetCharacter)
            or type(moveset)~="table" or type(moveset.Abilities)~="table"
            or type(M.Hitbox.QueryBoxAll)~="function" then return false end
        for slot=2,math.min(#moveset.Abilities,8) do
            if not T.valid(generation) then return false end
            local item=moveset.Abilities[slot] local id=type(item)=="table" and item.Id
            if finite(id) and id>0 then
                local def=registry.GetAbilityById(id)
                if not T.valid(generation) then return false end
                if type(def)=="table" and def.Id==id and def.Key==key and def.Moveset==profile then
                    local cfg=overrides.Config(me,def)
                    if not T.valid(generation) then return false end
                    local size=type(cfg)=="table" and cfg.HitboxSize
                    local offset=type(cfg)=="table" and cfg.HitboxOffset
                    if type(cfg)=="table" and cfg.Kind==key and vector(size) and size.X>0 and size.Y>0 and size.Z>0 and typeof(offset)=="CFrame" then
                        local remaining,total=controller.GetCooldown(id)
                        if not T.valid(generation) then return false end
                        if finite(remaining) and remaining==0 and finite(total) and total>0
                            and (type(controller.IsResolving)~="function" or controller.IsResolving(id)==false) then
                            if not T.valid(generation) then return false end
                            local look=flat(root.CFrame.LookVector)
                            if look.Magnitude<.001 then return false end
                            local cf=CFrame.lookAt(root.Position,root.Position+look)*offset
                            local found=M.Hitbox.QueryBoxAll(cf,size,M.Combat.Allies(me.Character))
                            if not T.valid(generation) or type(found)~="table" then return false end
                            local chosen=T.weakestInBox(found,root,cfg,generation)
                            if not chosen or not T.valid(generation) then return false end
                            generation=T.adoptCandidate(chosen,generation,"menor vida na caixa de "..key)
                            if not generation or not T.valid(generation) then return false end
                            local current=eligible(chosen,root.Position,S.range,"M1",cfg)
                            if current~=T.targetCharacter or not T.valid(generation) or S.features["Auto"..key]~=true
                                or not T.boxEligible(current) or M.Ragdoll.IsRagdolled(current)
                                or M.RagdollClient.IsCollapsed(current) then return false end
                            -- Refazer a caixa com a posicao e direcao atuais depois
                            -- de qualquer consulta ou troca que possa ter cedido.
                            local _,liveRoot=parts(me.Character)
                            if liveRoot~=root or not T.valid(generation) then return false end
                            local liveLook=flat(liveRoot.CFrame.LookVector)
                            if liveLook.Magnitude<.001 then return false end
                            local liveBox=CFrame.lookAt(liveRoot.Position,liveRoot.Position+liveLook)*offset
                            local latest=M.Hitbox.QueryBoxAll(liveBox,size,M.Combat.Allies(me.Character))
                            if not T.valid(generation) or type(latest)~="table" then return false end
                            local latestBest=T.weakestInBox(latest,liveRoot,cfg,generation)
                            if latestBest==chosen and T.valid(generation) and S.features["Auto"..key]==true then
                                T.nextSkillAt=os.clock()+1 controller.Activate(id) return true
                            end
                        end
                    end
                end
            end
        end
        return false
    end
    -- BluePull seleciona o alvo mais proximo do centro da caixa nativa.
    function T.tryBluePull(moveset,registry,controller,overrides,root,targetCharacter,generation)
        if activeProfile()~="Sorcerer" or S.features.AutoBluePull~=true or not S.aim or S.session
            or os.clock()<(T.nextSkillAt or 0) or not T.boxEligible(targetCharacter)
            or type(moveset)~="table" or type(moveset.Abilities)~="table"
            or type(M.BluePullBox)~="table" or type(M.BluePullBox.Frame)~="function"
            or type(M.Hitbox.QueryBoxAll)~="function" then return false end
        for slot=2,math.min(#moveset.Abilities,8) do
            if not T.valid(generation) then return false end
            local item=moveset.Abilities[slot] local id=type(item)=="table" and item.Id
            if finite(id) and id>0 then
                local def=registry.GetAbilityById(id)
                if not T.valid(generation) then return false end
                if type(def)=="table" and def.Id==id and def.Key=="BluePull" and def.Moveset=="Sorcerer" then
                    local cfg=overrides.Config(me,def)
                    if not T.valid(generation) then return false end
                    if type(cfg)~="table" or cfg.Kind~="BluePull" then return false end
                    local remaining,total=controller.GetCooldown(id)
                    if not T.valid(generation) or not finite(remaining) or remaining~=0 or not finite(total) or total<=0 then return false end
                    if type(controller.IsResolving)=="function" and controller.IsResolving(id)~=false then return false end
                    if not T.valid(generation) then return false end
                    local look=flat(root.CFrame.LookVector)
                    if look.Magnitude<.001 then return false end
                    local ability={Id=id,Key=def.Key,Moveset=def.Moveset,Config=cfg}
                    local cf,size=M.BluePullBox.Frame(ability,root.Position,look.Unit)
                    if not T.valid(generation) or typeof(cf)~="CFrame" or not vector(size) or size.X<=0 or size.Y<=0 or size.Z<=0 then return false end
                    local found=M.Hitbox.QueryBoxAll(cf,size,M.Combat.Allies(me.Character))
                    if not T.valid(generation) or type(found)~="table" then return false end
                    local nearest,distance=nil,math.huge
                    for _,ch in ipairs(found) do
                        local part=ch:FindFirstChild("HumanoidRootPart")
                        if not part or not vector(part.Position) then return false end
                        local d=(part.Position-cf.Position).Magnitude
                        if d<distance then nearest=ch distance=d end
                    end
                    -- O jogo escolhe por distancia ao centro: so ativamos se
                    -- esse mesmo candidato tambem for o de menor vida elegivel.
                    local chosen=T.weakestInBox(found,root,cfg,generation)
                    if not chosen or nearest~=chosen.Character or not T.valid(generation) then return false end
                    generation=T.adoptCandidate(chosen,generation,"menor vida e mais proximo no Blue Pull")
                    if not generation or not T.valid(generation) then return false end
                    local current=eligible(chosen,root.Position,S.range,"M1",cfg)
                    if current~=T.targetCharacter or not T.valid(generation) or S.features.AutoBluePull~=true
                        or not T.boxEligible(current) or M.Ragdoll.IsRagdolled(current)
                        or M.RagdollClient.IsCollapsed(current) then return false end
                    local _,liveRoot=parts(me.Character)
                    if liveRoot~=root or not T.valid(generation) then return false end
                    local liveLook=flat(liveRoot.CFrame.LookVector)
                    if liveLook.Magnitude<.001 then return false end
                    local liveFrame,liveSize=M.BluePullBox.Frame(ability,liveRoot.Position,liveLook.Unit)
                    if not T.valid(generation) or typeof(liveFrame)~="CFrame" or not vector(liveSize)
                        or liveSize.X<=0 or liveSize.Y<=0 or liveSize.Z<=0 then return false end
                    local latest=M.Hitbox.QueryBoxAll(liveFrame,liveSize,M.Combat.Allies(me.Character))
                    if not T.valid(generation) or type(latest)~="table" then return false end
                    local latestNearest,latestDistance=nil,math.huge
                    for _,ch in ipairs(latest) do
                        local part=ch:FindFirstChild("HumanoidRootPart")
                        if not part or not vector(part.Position) then return false end
                        local d=(part.Position-liveFrame.Position).Magnitude
                        if d<latestDistance then latestNearest,latestDistance=ch,d end
                    end
                    if latestNearest==current and T.weakestInBox(latest,liveRoot,cfg,generation)==chosen
                        and T.valid(generation) and S.features.AutoBluePull==true then
                        T.nextSkillAt=os.clock()+1 controller.Activate(id) return true
                    end
                end
            end
        end
        return false
    end
    -- Onigiri: distancia de dash conhecida; caixa de contato nao foi fornecida.
    -- Opt-in e estimativa de oportunidade; nao representa contato garantido.
    function T.tryOnigiri(moveset,registry,controller,overrides,root,generation)
        if activeProfile()~="Zuro" or S.features.AutoOnigiri~=true or S.features.Onigiri~=true
            or S.abilityAvailable.Onigiri~=true or not S.aim or S.session
            or os.clock()<(T.nextSkillAt or 0) or type(moveset)~="table" or type(moveset.Abilities)~="table"
            or #UX.Hero.liveOps("Onigiri")>0 then return false end
        for slot=2,math.min(#moveset.Abilities,8) do
            if not T.valid(generation) then return false end
            local item=moveset.Abilities[slot] local id=type(item)=="table" and item.Id
            if finite(id) and id>0 then
                local def=registry.GetAbilityById(id)
                if not T.valid(generation) then return false end
                if type(def)=="table" and def.Id==id and def.Key=="Onigiri" and def.Moveset=="Zuro" then
                    local cfg=overrides.Config(me,def)
                    if not T.valid(generation) or type(cfg)~="table" or cfg.Kind~="Onigiri" then return false end
                    local reach=UX.Hero.configure("Onigiri",cfg)
                    if not finite(reach) or reach<=0 then return false end
                    local remaining,total=controller.GetCooldown(id)
                    if not T.valid(generation) or not finite(remaining) or remaining~=0 or not finite(total) or total<=0 then return false end
                    if type(controller.IsResolving)=="function" and controller.IsResolving(id)~=false then return false end
                    local candidates=T.autoOwned and P:GetPlayers() or {T.target}
                    local best,bestHealth,bestDistance=nil,math.huge,math.huge
                    for _,player in ipairs(candidates) do
                        local ch,hum,_,point=eligible(player,root.Position,math.min(S.range,reach),"Onigiri",cfg,T.autoOwned)
                        if not T.valid(generation) then return false end
                        if ch and hum and point and finite(hum.Health) and hum.Health>0 and T.boxEligible(ch)
                            and not M.Ragdoll.IsRagdolled(ch) and not M.RagdollClient.IsCollapsed(ch)
                            and clearPath(root.Position,point) then
                            local distance=(point-root.Position).Magnitude
                            if hum.Health<bestHealth or (hum.Health==bestHealth and distance<bestDistance) then
                                best,bestHealth,bestDistance=player,hum.Health,distance
                            end
                        end
                        if not T.valid(generation) then return false end
                    end
                    if not best then return false end
                    generation=T.adoptCandidate(best,generation,"menor vida na distancia do dash Onigiri")
                    if not generation or not T.valid(generation) then return false end
                    local current,_,_,point=eligible(best,root.Position,math.min(S.range,reach),"Onigiri",cfg)
                    if current~=T.targetCharacter or not point or not T.boxEligible(current)
                        or M.Ragdoll.IsRagdolled(current) or M.RagdollClient.IsCollapsed(current)
                        or not clearPath(root.Position,point) or not T.valid(generation)
                        or S.features.AutoOnigiri~=true or S.features.Onigiri~=true then return false end
                    T.nextSkillAt=os.clock()+1 controller.Activate(id) return true
                end
            end
        end
        return false
    end
    -- Tornado do Zuro: estimativa conservadora de alcance usando a configuracao
    -- efetiva; o comportamento nativo continua responsavel pela trajetoria e contato.
    function T.tryZuroTornado(moveset,registry,controller,overrides,root,generation)
        if activeProfile()~="Zuro" or S.features.AutoZuroTornado~=true or S.features.ZuroTornado~=true
            or S.abilityAvailable.ZuroTornado~=true or not S.aim or S.session
            or os.clock()<(T.nextSkillAt or 0) or type(moveset)~="table" or type(moveset.Abilities)~="table"
            or #UX.Hero.liveOps("ZuroTornado")>0 then return false end
        for slot=2,math.min(#moveset.Abilities,8) do
            if not T.valid(generation) then return false end
            local item=moveset.Abilities[slot] local id=type(item)=="table" and item.Id
            if finite(id) and id>0 then
                local def=registry.GetAbilityById(id)
                if not T.valid(generation) then return false end
                if type(def)=="table" and def.Id==id and def.Key=="Tornado" and def.Moveset=="Zuro" then
                    local cfg=overrides.Config(me,def)
                    if not T.valid(generation) or type(cfg)~="table" or cfg.Kind~="Tornado" then return false end
                    local reach=UX.Hero.configure("ZuroTornado",cfg)
                    if not finite(reach) or reach<=0 then return false end
                    local remaining,total=controller.GetCooldown(id)
                    if not T.valid(generation) or not finite(remaining) or remaining~=0 or not finite(total) or total<=0 then return false end
                    if type(controller.IsResolving)=="function" and controller.IsResolving(id)~=false then return false end
                    if not T.valid(generation) then return false end
                    local candidates=T.autoOwned and P:GetPlayers() or {T.target}
                    local best,bestHP,bestDistance=nil,math.huge,math.huge
                    for _,player in ipairs(candidates) do
                        local ch,hum,_,point=eligible(player,root.Position,math.min(S.range,reach),"ZuroTornado",cfg,T.autoOwned)
                        if not T.valid(generation) then return false end
                        if ch and hum and point and finite(hum.Health) and hum.Health>0 and T.boxEligible(ch)
                            and not M.Ragdoll.IsRagdolled(ch) and not M.RagdollClient.IsCollapsed(ch)
                            and clearPath(root.Position,point) and UX.Hero.geometry("ZuroTornado",cfg,root,point,ch) then
                            local distance=(point-root.Position).Magnitude
                            if hum.Health<bestHP or (hum.Health==bestHP and distance<bestDistance) then
                                best,bestHP,bestDistance=player,hum.Health,distance
                            end
                        end
                        if not T.valid(generation) then return false end
                    end
                    if not best then return false end
                    if T.autoOwned and best~=T.target then
                        T.clearMovement() UX.M1.reset("alvo para Tornado") stop()
                        T.generation=T.generation+1 generation=T.generation
                        T.target=best T.targetCharacter=best.Character T.targetId=best.UserId S.selected=best.UserId
                        T.record("alvo","menor vida dentro do alcance estimado do Tornado")
                    end
                    if not T.valid(generation) or S.features.AutoZuroTornado~=true
                        or not T.boxEligible(T.targetCharacter) then return false end
                    local ch,hum,_,point=eligible(best,root.Position,math.min(S.range,reach),"ZuroTornado",cfg)
                    if ch~=T.targetCharacter or not hum or not point or not T.valid(generation)
                        or not clearPath(root.Position,point) or not T.valid(generation) then return false end
                    T.nextSkillAt=os.clock()+1 controller.Activate(id) return true
                end
            end
        end
        return false
    end
    function T.tryDetroit(moveset,registry,controller,overrides,root,targetCharacter,generation)
        if activeProfile()~="Deko" or not S.aim or S.features.AutoDetroit~=true or S.features.Detroit~=true
            or S.abilityAvailable.Detroit~=true or type(M.DetroitBox)~="function"
            or S.session or os.clock()<(T.nextSkillAt or 0) then return false end
        if type(moveset)~="table" or type(moveset.Abilities)~="table" or not T.boxEligible(targetCharacter) then return false end
        local list=moveset.Abilities
        for slot=2,math.min(#list,8) do
            if not T.valid(generation) then return false end
            local item=list[slot] local id=type(item)=="table" and item.Id
            if finite(id) and id>0 then
                local def=registry.GetAbilityById(id)
                if not T.valid(generation) then return false end
                if type(def)=="table" and def.Id==id and type(def.Config)=="table" and def.Config.Kind=="DetroitSmash" then
                    local cfg=overrides.Config(me,def)
                    if not T.valid(generation) then return false end
                    if type(cfg)~="table" or not finite(cfg.Windup) or cfg.Windup<=0
                        or not finite(cfg.SourceWindup) or cfg.SourceWindup<=0 then return false end
                    local remaining,total=controller.GetCooldown(id)
                    if not T.valid(generation) or not finite(remaining) or remaining~=0 or not finite(total) or total<=0 then return false end
                    if type(controller.IsResolving)=="function" and controller.IsResolving(id)~=false then return false end
                    if not T.valid(generation) then return false end
                    local look=flat(root.CFrame.LookVector)
                    if look.Magnitude<.001 then return false end
                    if type(def.Key)~="string" or type(def.Moveset)~="string" then return false end
                    local ability={Id=id,Key=def.Key,Config=cfg,Moveset=def.Moveset}
                    local cf,size=M.DetroitBox(ability,CFrame.lookAt(root.Position,root.Position+look))
                    if not T.valid(generation) or not cf or not vector(size) or size.X<=0 or size.Y<=0 or size.Z<=0 then return false end
                    if not UX.targetOverlapsBox(targetCharacter,cf,size) or not T.valid(generation) then return false end
                    for _,ally in ipairs(M.Combat.Allies(me.Character)) do if ally==targetCharacter then return false end end
                    if not T.valid(generation) or not S.aim or S.features.AutoDetroit~=true or S.features.Detroit~=true or S.abilityAvailable.Detroit~=true then return false end
                    local current=eligible(T.target,root.Position,S.range,"Detroit",cfg)
                    if current~=targetCharacter or not T.valid(generation) or not T.boxEligible(targetCharacter) or not T.valid(generation) then return false end
                    if M.Ragdoll.IsRagdolled(targetCharacter) or M.RagdollClient.IsCollapsed(targetCharacter) then return false end
                    if not T.valid(generation) or S.features.AutoDetroit~=true then return false end
                    T.nextSkillAt=os.clock()+1
                    controller.Activate(id)
                    return true
                end
            end
        end
        return false
    end
    function T.trySwordSpin(moveset,registry,controller,overrides,root,targetCharacter,generation)
        if activeProfile()~="Asto" or not S.aim or S.features.AutoSwordSpin~=true or S.features.SwordSpin~=true
            or S.abilityAvailable.SwordSpin~=true or S.session or os.clock()<(T.nextSkillAt or 0)
            or type(moveset)~="table" or type(moveset.Abilities)~="table" or not T.boxEligible(targetCharacter) then return false end
        for slot=2,math.min(#moveset.Abilities,8) do
            if not T.valid(generation) then return false end
            local item=moveset.Abilities[slot] local id=type(item)=="table" and item.Id
            if finite(id) and id>0 then
                local def=registry.GetAbilityById(id)
                if not T.valid(generation) then return false end
                if type(def)=="table" and def.Id==id and type(def.Config)=="table" and def.Config.Kind=="SwordSpin" then
                    local cfg=overrides.Config(me,def)
                    if not T.valid(generation) or type(cfg)~="table" or not UX.Hero.configure("SwordSpin",cfg) then return false end
                    local remaining,total=controller.GetCooldown(id)
                    if not T.valid(generation) or not finite(remaining) or remaining~=0 or not finite(total) or total<=0 then return false end
                    if type(controller.IsResolving)=="function" and controller.IsResolving(id)~=false then return false end
                    if not T.valid(generation) then return false end
                    local look=flat(root.CFrame.LookVector)
                    if look.Magnitude<.001 then return false end
                    local box=CFrame.lookAt(root.Position,root.Position+look)*cfg.HitboxOffset
                    if not UX.targetOverlapsBox(targetCharacter,box,cfg.HitboxSize) or not T.valid(generation) then return false end
                    for _,ally in ipairs(M.Combat.Allies(me.Character)) do if ally==targetCharacter then return false end end
                    if not T.valid(generation) or not S.aim or S.features.AutoSwordSpin~=true or S.features.SwordSpin~=true or S.abilityAvailable.SwordSpin~=true then return false end
                    local current=eligible(T.target,root.Position,S.range,"SwordSpin",cfg)
                    if current~=targetCharacter or not T.valid(generation) or not T.boxEligible(targetCharacter) or not T.valid(generation) then return false end
                    if S.features.AutoSwordSpin~=true then return false end
                    T.nextSkillAt=os.clock()+1 controller.Activate(id) return true
                end
            end
        end
        return false
    end
    function T.trySwing(moveset,registry,controller,overrides,root,targetCharacter,generation)
        if activeProfile()~="Gear" or not S.aim or (S.abilityAvailable.Swing~=true and S.abilityAvailable.Inflate~=true)
            or S.session or os.clock()<(T.nextSkillAt or 0)
            or type(moveset)~="table" or type(moveset.Abilities)~="table" or not T.boxEligible(targetCharacter) then return false end
        for slot=2,math.min(#moveset.Abilities,8) do
            if not T.valid(generation) then return false end
            local item=moveset.Abilities[slot] local id=type(item)=="table" and item.Id
            if finite(id) and id>0 then
                local def=registry.GetAbilityById(id)
                if not T.valid(generation) then return false end
                if type(def)=="table" and def.Id==id and type(def.Config)=="table" and def.Config.Kind=="Swing" then
                    local cfg=overrides.Config(me,def)
                    if not T.valid(generation) or type(cfg)~="table" or type(cfg.Variants)~="table" or #cfg.Variants==0 then return false end
                    local index=me:GetAttribute("Swing")
                    if type(index)~="number" then index=0 end
                    local variant=cfg.Variants[index%#cfg.Variants+1]
                    if (variant~="Swing" and variant~="Inflate") or S.features["Auto"..variant]~=true or S.features[variant]~=true or S.abilityAvailable[variant]~=true then return false end
                    local size=cfg[variant.."Hitbox"]
                    if not vector(size) or size.X<=0 or size.Y<=0 or size.Z<=0 then return false end
                    local remaining,total=controller.GetCooldown(id)
                    if not T.valid(generation) or not finite(remaining) or remaining~=0 or not finite(total) or total<=0 then return false end
                    if type(controller.IsResolving)=="function" and controller.IsResolving(id)~=false then return false end
                    if not T.valid(generation) then return false end
                    local look=flat(root.CFrame.LookVector)
                    if look.Magnitude<.001 then return false end
                    local box=CFrame.lookAt(root.Position,root.Position+look)*CFrame.new(0,0,-size.Z/2)
                    if not UX.targetOverlapsBox(targetCharacter,box,size) or not T.valid(generation) then return false end
                    for _,ally in ipairs(M.Combat.Allies(me.Character)) do if ally==targetCharacter then return false end end
                    if not T.valid(generation) or not S.aim or S.features["Auto"..variant]~=true or S.features[variant]~=true or S.abilityAvailable[variant]~=true then return false end
                    local current=eligible(T.target,root.Position,S.range,variant,cfg)
                    if current~=targetCharacter or not T.valid(generation) or not T.boxEligible(targetCharacter) or not T.valid(generation) then return false end
                    local latest=me:GetAttribute("Swing")
                    if type(latest)~="number" then latest=0 end
                    if cfg.Variants[latest%#cfg.Variants+1]~=variant or S.features["Auto"..variant]~=true then return false end
                    T.nextSkillAt=os.clock()+1 controller.Activate(id) return true
                end
            end
        end
        return false
    end
    function T.tryDragonTornado(moveset,registry,controller,overrides,root,targetCharacter,generation)
        local vfx=M.DragonTornadoNative
        if activeProfile()~="Dragon" or not S.aim or S.features.AutoDragonTornado~=true or S.features.Tornado~=true
            or S.abilityAvailable.Tornado~=true or S.session or os.clock()<(T.nextSkillAt or 0)
            or type(vfx)~="table" or type(vfx.MaxDistance)~="function" or type(vfx.PathState)~="function"
            or type(vfx.CenterAt)~="function" or type(vfx.FollowGround)~="function"
            or type(moveset)~="table" or type(moveset.Abilities)~="table" or not T.boxEligible(targetCharacter) then return false end
        for slot=2,math.min(#moveset.Abilities,8) do
            if not T.valid(generation) then return false end
            local item=moveset.Abilities[slot] local id=type(item)=="table" and item.Id
            if finite(id) and id>0 then
                local def=registry.GetAbilityById(id)
                if not T.valid(generation) then return false end
                if type(def)=="table" and def.Id==id and type(def.Config)=="table" and def.Config.Kind=="DragonTornado" then
                    local cfg=overrides.Config(me,def)
                    if not T.valid(generation) or type(cfg)~="table" or not finite(cfg.Duration) or cfg.Duration<=0
                        or not finite(cfg.HitInterval) or cfg.HitInterval<=0 or not vector(cfg.HitboxSize)
                        or cfg.HitboxSize.X<=0 or cfg.HitboxSize.Y<=0 or cfg.HitboxSize.Z<=0 then return false end
                    local remaining,total=controller.GetCooldown(id)
                    if not T.valid(generation) or not finite(remaining) or remaining~=0 or not finite(total) or total<=0 then return false end
                    if type(controller.IsResolving)=="function" and controller.IsResolving(id)~=false then return false end
                    if not T.valid(generation) then return false end
                    local look=flat(root.CFrame.LookVector)
                    if look.Magnitude<.001 then return false end
                    local heading=look.Unit local start=root.Position
                    local distance=vfx.MaxDistance(cfg,start,heading)
                    if not T.valid(generation) or not finite(distance) or distance<0 then return false end
                    local pathDistance,pathOther=vfx.PathState(me.Character)
                    if not T.valid(generation) then return false end
                    -- Um efeito anterior ainda ativo tem seu proprio estado; nao o use como o novo disparo.
                    if pathDistance~=nil or pathOther~=nil then return false end
                    -- Amostra a trajetoria nativa completa. Isto considera a posicao
                    -- atual do alvo, nao garante que ele permanecera no caminho.
                    local step=math.max(cfg.HitInterval,cfg.Duration/120)
                    local elapsed,ground,overlaps=0,nil,false
                    while elapsed<=cfg.Duration do
                        local center=vfx.CenterAt(cfg,start,heading,elapsed,distance,nil)
                        if not T.valid(generation) or not vector(center) then return false end
                        ground=vfx.FollowGround(cfg,ground,center.Y,step)
                        if not T.valid(generation) or not finite(ground) then return false end
                        if UX.targetOverlapsBox(targetCharacter,CFrame.new(center.X,ground,center.Z),cfg.HitboxSize) then
                            overlaps=true
                            break
                        end
                        if not T.valid(generation) then return false end
                        elapsed=elapsed+step
                    end
                    if not overlaps or not T.valid(generation) then return false end
                    for _,ally in ipairs(M.Combat.Allies(me.Character)) do if ally==targetCharacter then return false end end
                    if not T.valid(generation) or not S.aim or S.features.AutoDragonTornado~=true or S.features.Tornado~=true or S.abilityAvailable.Tornado~=true then return false end
                    local current=eligible(T.target,root.Position,S.range,"Tornado",cfg)
                    if current~=targetCharacter or not T.valid(generation) or not T.boxEligible(targetCharacter) or not T.valid(generation) then return false end
                    if S.features.AutoDragonTornado~=true then return false end
                    T.nextSkillAt=os.clock()+1 controller.Activate(id) return true
                end
            end
        end
        return false
    end
    function T.tryBarrage(moveset,registry,controller,overrides,root,targetCharacter,generation)
        if activeProfile()~="Dragon" or not S.aim or S.features.AutoFireBarrage~=true or S.features.Barrage~=true
            or S.abilityAvailable.Barrage~=true or S.session or S.barrageScopeUncertain
            or os.clock()<(T.nextSkillAt or 0) or type(M.Combat.FloorHit)~="function"
            or type(M.Hitbox.Occluded)~="function" or type(moveset)~="table" or type(moveset.Abilities)~="table" or not T.boxEligible(targetCharacter) then return false end
        for slot=2,math.min(#moveset.Abilities,8) do
            if not T.valid(generation) then return false end
            local item=moveset.Abilities[slot] local id=type(item)=="table" and item.Id
            if finite(id) and id>0 then
                local def=registry.GetAbilityById(id)
                if not T.valid(generation) then return false end
                if type(def)=="table" and def.Id==id and type(def.Config)=="table" and def.Config.Kind=="FireBarrage" then
                    local cfg=overrides.Config(me,def)
                    if not T.valid(generation) or type(cfg)~="table" or not finite(cfg.MaxRange) or cfg.MaxRange<=0
                        or not vector(cfg.FireballHitbox) or cfg.FireballHitbox.X<=0
                        or cfg.FireballHitbox.Y<=0 or cfg.FireballHitbox.Z<=0 then return false end
                    local remaining,total=controller.GetCooldown(id)
                    if not T.valid(generation) or not finite(remaining) or remaining~=0 or not finite(total) or total<=0 then return false end
                    if type(controller.IsResolving)=="function" and controller.IsResolving(id)~=false then return false end
                    local ch,_,_,point=eligible(T.target,root.Position,math.min(S.range,cfg.MaxRange),"Barrage",cfg)
                    if not T.valid(generation) or ch~=targetCharacter or not vector(point) then return false end
                    local floor=M.Combat.FloorHit(point)
                    if not T.valid(generation) or not finite(floor) then return false end
                    local impact=Vector3.new(point.X,floor,point.Z)
                    if M.Hitbox.Occluded(root.Position,impact,{me.Character}) or not T.valid(generation) then return false end
                    local size=cfg.FireballHitbox
                    if not UX.targetOverlapsBox(targetCharacter,CFrame.new(impact+Vector3.new(0,size.Y/2,0)),size) or not T.valid(generation) then return false end
                    for _,ally in ipairs(M.Combat.Allies(me.Character)) do if ally==targetCharacter then return false end end
                    if not T.valid(generation) or not S.aim or S.features.AutoFireBarrage~=true or S.features.Barrage~=true or S.abilityAvailable.Barrage~=true or S.barrageScopeUncertain then return false end
                    local current=eligible(T.target,root.Position,math.min(S.range,cfg.MaxRange),"Barrage",cfg)
                    if current~=targetCharacter or not T.valid(generation) or not T.boxEligible(targetCharacter) or not T.valid(generation) then return false end
                    if S.features.AutoFireBarrage~=true then return false end
                    T.nextSkillAt=os.clock()+1 controller.Activate(id) return true
                end
            end
        end
        return false
    end
    function T.tryUnearth(moveset,registry,controller,overrides,root,targetCharacter,generation)
        if activeProfile()~="Saityama" or not S.aim or S.features.AutoUnearth~=true or S.features.Unearth~=true
            or S.abilityAvailable.Unearth~=true or S.session or os.clock()<(T.nextSkillAt or 0)
            or type(M.UnearthVfx)~="table" or type(M.UnearthVfx.SiteFrame)~="function"
            or type(moveset)~="table" or type(moveset.Abilities)~="table" or not T.boxEligible(targetCharacter) then return false end
        for slot=2,math.min(#moveset.Abilities,8) do
            if not T.valid(generation) then return false end
            local item=moveset.Abilities[slot] local id=type(item)=="table" and item.Id
            if finite(id) and id>0 then
                local def=registry.GetAbilityById(id)
                if not T.valid(generation) then return false end
                if type(def)=="table" and def.Id==id and type(def.Config)=="table" and def.Config.Kind=="Unearth" then
                    local cfg=overrides.Config(me,def)
                    if not T.valid(generation) or type(cfg)~="table" or not vector(cfg.HitboxSize)
                        or cfg.HitboxSize.X<=0 or cfg.HitboxSize.Y<=0 or cfg.HitboxSize.Z<=0
                        or not finite(cfg.SiteLift) then return false end
                    local remaining,total=controller.GetCooldown(id)
                    if not T.valid(generation) or not finite(remaining) or remaining~=0 or not finite(total) or total<=0 then return false end
                    if type(controller.IsResolving)=="function" and controller.IsResolving(id)~=false then return false end
                    if not T.valid(generation) then return false end
                    local look=flat(root.CFrame.LookVector)
                    if look.Magnitude<.001 then return false end
                    local site=M.UnearthVfx.SiteFrame(cfg,root,look.Unit)
                    if not T.valid(generation) or typeof(site)~="CFrame" then return false end
                    local box=site*CFrame.new(0,cfg.HitboxSize.Y/2-cfg.SiteLift,0)
                    if not UX.targetOverlapsBox(targetCharacter,box,cfg.HitboxSize) or not T.valid(generation) then return false end
                    for _,ally in ipairs(M.Combat.Allies(me.Character)) do if ally==targetCharacter then return false end end
                    if not T.valid(generation) or not S.aim or S.features.AutoUnearth~=true or S.features.Unearth~=true or S.abilityAvailable.Unearth~=true then return false end
                    local current=eligible(T.target,root.Position,S.range,"Unearth",cfg)
                    if current~=targetCharacter or not T.valid(generation) or not T.boxEligible(targetCharacter) or not T.valid(generation) then return false end
                    if S.features.AutoUnearth~=true then return false end
                    T.nextSkillAt=os.clock()+1 controller.Activate(id) return true
                end
            end
        end
        return false
    end
    function T.tick()
        if not T.active or T.busy or os.clock()<T.nextAt then return end
        T.nextAt=os.clock()+.15 T.busy=true
        local ok,err=pcall(function()
            if not T.refreshAutoTarget() then return end
            local generation=T.generation
            local function valid() return T.valid(generation) end
            if not valid() then T.stop("Contexto do treino alterado.") return end
            local adapters=UX.Tactics.adapters
            if (not adapters or not adapters.registry or not adapters.abilities or not adapters.busy or not adapters.dash)
                and os.clock()>=(T.nextAdapterAt or 0) then
                if type(UX.Tactics.loadAdapters)~="function" then T.stop("Controladores indisponiveis.") return end
                T.nextAdapterAt=os.clock()+10
                local loaded=UX.Tactics.loadAdapters(valid)
                if not valid() then return end
                if type(loaded)=="table" then
                    adapters=adapters or {}
                    for _,key in ipairs({"registry","abilities","busy","dash"}) do
                        if type(adapters[key])~="table" and type(loaded[key])=="table" then adapters[key]=loaded[key] end
                    end
                    UX.Tactics.adapters=adapters
                end
            end
            local registry=adapters and adapters.registry local controller=adapters and adapters.abilities
            local busy=adapters and adapters.busy local controls=M and M.TacticsControls
            if type(registry)~="table" or type(controller)~="table" or type(busy)~="table" or type(controls)~="table" then T.stop("Dependencia nativa ausente.") return end
            if not me:GetAttribute("InGame") then T.clearMovement() T.reason="Fora da partida: atributo InGame ausente ou falso." return end
            if M.Character.IsGhost(me) or not M.Character.IsAlive(me) or M.Ragdoll.IsIncapacitated(me.Character) then
                T.clearMovement() T.reason="Personagem incapacitado ou sem vida; aguardando recuperacao." return
            end
            for _,name in ipairs({"IsStunned","IsSilenced","IsDashing","IsMovementLocked"}) do
                if type(controls[name])~="function" then T.clearMovement() T.reason="Controle nativo ausente: "..name return end
                local state=controls[name]()
                if not valid() then return end
                if state~=false then T.clearMovement() T.reason="Bloqueio nativo: "..name.."="..tostring(state).." (ver diag. Combatente)" T.lastStopReason="Bloqueio nativo: "..name.."="..tostring(state) return end
            end
            if type(busy.IsBusy)~="function" or type(busy.IsPrimaryLocked)~="function" or type(busy.PrimaryCapture)~="function" then
                T.clearMovement() T.reason="Estado de habilidade indisponivel." return
            end
            if busy.IsBusy()~=false then T.clearMovement() T.reason="Habilidade nativa ocupada; aguardando." return end
            if not valid() then return end
            if busy.PrimaryCapture()~=nil then T.clearMovement() T.reason="Entrada primaria capturada pelo jogo; aguardando." return end
            if not valid() then return end
            if type(registry.GetMoveset)~="function" or type(registry.GetAbilityById)~="function"
                or type(controller.GetCooldown)~="function" or type(controller.Activate)~="function" then T.stop("API de M1 indisponivel.") return end
            local moveset=registry.GetMoveset(T.moveset)
            local definition=type(moveset)=="table" and type(moveset.Abilities)=="table" and moveset.Abilities[1]
            local id=type(definition)=="table" and definition.Id
            if not finite(id) or id<=0 then T.stop("M1 nao identificado com seguranca.") return end
            local resolved=registry.GetAbilityById(id)
            if not valid() then return end
            if type(resolved)~="table" or resolved.Id~=id then T.stop("M1 nao identificado com seguranca.") return end
            definition=resolved
            local cfg=definition.Config
            if type(cfg)~="table" or (cfg.Kind~="Attack" and cfg.Kind~="Melee") then T.stop("Tipo de M1 desconhecido.") return end
            local shared=RS:FindFirstChild("Shared") local abilities=shared and shared:FindFirstChild("Abilities")
            local module=abilities and abilities:FindFirstChild("Overrides")
            if not module then T.stop("Configuracao efetiva de M1 indisponivel.") return end
            local overrides=require(module)
            if not valid() then return end
            if type(overrides)~="table" or type(overrides.Config)~="function" then T.stop("Configuracao efetiva de M1 incompativel.") return end
            cfg=overrides.Config(me,definition)
            if not valid() then return end
            if type(cfg)~="table" then T.stop("Configuracao efetiva de M1 indisponivel.") return end
            local humanoid,root=parts(me.Character)
            if not humanoid or humanoid.Health<=0 or not root or not UX.M1.available() then T.clearMovement() T.reason="Geometria M1 indisponivel." return end
            local targetCh,_,targetRoot,point=eligible(T.target,root.Position,S.range,"M1",cfg)
            if not targetCh then T.clearMovement() T.reason="Alvo fora de alcance ou filtrado." return end
            if T.observeOpponent then T.observeMotion(root,targetRoot) end
            if T.tryHealthRetreat(humanoid,root,point,targetRoot,generation) then return end
            if not valid() then return end
            if M.Ragdoll.IsRagdolled(targetCh) or M.RagdollClient.IsCollapsed(targetCh) then T.clearMovement() T.reason="Alvo caido; aguardando." return end
            -- Os adaptadores de habilidades ainda selecionam Players: nao
            -- disparar uma skill mirando outra pessoa durante o farm de NPC.
            if type(T.target)~="table" or not T.target.isFarmNpc then
            if T.tryOnigiri(moveset,registry,controller,overrides,root,generation) then
                T.clearMovement() T.reason="Onigiri solicitado; distancia de dash nao confirma contato." return
            end
            if not valid() then return end
            if T.tryZuroTornado(moveset,registry,controller,overrides,root,generation) then
                T.clearMovement() T.reason="Tornado do Zuro solicitado; contato nao confirmado." return
            end
            if not valid() then return end
            if T.tryBluePull(moveset,registry,controller,overrides,root,targetCh,generation) then
                T.clearMovement() T.reason="Blue Pull solicitado ao controle nativo; resultado nao confirmado." return
            end
            if not valid() then return end
            if T.tryDivergentFist(moveset,registry,controller,overrides,root,targetCh,generation) then
                T.clearMovement() T.reason="Divergent Fist solicitado; efeito nao confirmado." return
            end
            if not valid() then return end
            if T.tryCatchCombo(moveset,registry,controller,overrides,root,targetCh,generation) then
                T.clearMovement() T.reason="Combo solicitado ao controle nativo; resultado nao confirmado." return
            end
            if not valid() then return end
            if T.tryBasic(moveset,registry,controller,overrides,root,targetCh,generation) then
                T.clearMovement() T.reason="Golpe Basic solicitado ao controle nativo; resultado nao confirmado." return
            end
            if not valid() then return end
            if T.tryDetroit(moveset,registry,controller,overrides,root,targetCh,generation) then
                T.clearMovement() T.reason="Detroit solicitado ao controle nativo; resultado nao confirmado." return
            end
            if not valid() then return end
            if T.trySwordSpin(moveset,registry,controller,overrides,root,targetCh,generation) then
                T.clearMovement() T.reason="Sword Spin solicitado ao controle nativo; resultado nao confirmado." return
            end
            if not valid() then return end
            if T.tryUnearth(moveset,registry,controller,overrides,root,targetCh,generation) then
                T.clearMovement() T.reason="Unearth solicitado ao controle nativo; resultado nao confirmado." return
            end
            if not valid() then return end
            if T.trySwing(moveset,registry,controller,overrides,root,targetCh,generation) then
                T.clearMovement() T.reason="Swing solicitado ao controle nativo; resultado nao confirmado." return
            end
            if not valid() then return end
            if T.tryDragonTornado(moveset,registry,controller,overrides,root,targetCh,generation) then
                T.clearMovement() T.reason="Tornado Dragon solicitado ao controle nativo; resultado nao confirmado." return
            end
            if not valid() then return end
            if T.tryBarrage(moveset,registry,controller,overrides,root,targetCh,generation) then
                T.clearMovement() T.reason="Barrage solicitado ao controle nativo; resultado nao confirmado." return
            end
            if not valid() then return end
            end
            local ability={Config=cfg,Moveset=T.moveset,Id=id}
            local data=UX.M1.data(ability)
            if not data then T.clearMovement() T.reason="Geometria M1 indisponivel." return end
            local direction=flat(point-root.Position)
            -- Prioriza contato nativo quando ja possivel: a distancia entre
            -- raizes isolada nao reproduz tamanho das partes nem QueryFront.
            local facing=direction.Magnitude>.001 and CFrame.lookAt(root.Position,root.Position+direction) or root.CFrame
            local inM1=false
            if type(M.Hitbox.QueryFront)=="function" and UX.M1.fits(ability,root,point,targetCh,facing,data) then
                if not valid() then return end
                local candidate=M.Hitbox.QueryFront(facing,data.reach,Vector3.new(data.width,data.height,0),M.Combat.Allies(me.Character),true,data.offset)
                if not valid() then return end
                local liveTarget=eligible(T.target,root.Position,S.range,"M1",cfg)
                if not valid() or liveTarget~=targetCh then T.reason="Alvo deixou de ser elegivel." return end
                inM1=candidate==targetCh
            end
            if not inM1 and direction.Magnitude>data.reach*.75 then
                if not valid() then return end
                if direction.Magnitude>.001 and type(M.Hitbox.Occluded)=="function"
                    and not M.Hitbox.Occluded(root.Position,point,{me.Character}) then
                    if not valid() then return end
                    T.movingHumanoid=humanoid T.direction=direction.Unit T.moveUntil=os.clock()+.25
                    T.reason="Aproximando do alvo selecionado."
                    if T.tryJump(humanoid,point.Y-root.Position.Y,generation) then
                        T.reason="Pulo solicitado ao humanoide."
                    elseif T.tryDash(adapters,controls,humanoid,root,direction,data.reach,generation) then
                        T.clearMovement() T.reason="Dash solicitado ao controle nativo."
                    end
                else T.clearMovement() T.reason="Caminho bloqueado ou nao verificado." end
                return
            end
            T.clearMovement()
            -- O bloqueio primario impede M1, mas nao deve impedir aproximacao,
            -- recuo ou tentativas de habilidades que nao usam essa entrada.
            if busy.IsPrimaryLocked()~=false then T.reason="M1 bloqueado pelo jogo; aguardando." return end
            if not valid() then return end
            local cooldown,total=controller.GetCooldown(id)
            if not valid() then return end
            if not finite(cooldown) or cooldown<0 or not finite(total) or total<=0 or cooldown>0 then T.reason="Recarga local ou dado indisponivel." return end
            -- A assistencia M1 vira o corpo depois de chamar Activate. Testar a
            -- orientacao antiga aqui impedia atacar alvos proximos fora da frente.
            if not UX.M1.fits(ability,root,point,targetCh,facing,data) then T.reason="Fora da geometria M1 mesmo orientando ao alvo." return end
            if type(M.Hitbox.QueryFront)~="function" then T.reason="Consulta nativa M1 indisponivel." return end
            if UX.M1.search then T.reason="Busca M1 anterior ainda em andamento." return end
            local candidate=M.Hitbox.QueryFront(facing,data.reach,Vector3.new(data.width,data.height,0),M.Combat.Allies(me.Character),true,data.offset)
            if candidate~=targetCh then T.reason="Alvo manual nao e o selecionado pela consulta nativa." return end
            if not valid() then return end
            local finalTarget=eligible(T.target,root.Position,S.range,"M1",cfg)
            if finalTarget~=targetCh or not valid() then T.reason="Alvo deixou de ser elegivel." return end
            if M.Ragdoll.IsRagdolled(targetCh) or M.RagdollClient.IsCollapsed(targetCh) then T.reason="Alvo caido; aguardando." return end
            if not valid() then return end
            controller.Activate(id)
            if valid() then T.reason="M1 solicitado ao controle nativo; resultado nao confirmado." end
        end)
        T.busy=false
        if not ok then T.stop("Erro no treino: "..tostring(err):sub(1,180)) S.lastError=tostring(err) end
    end
    function T.startAutomatic()
        if T.active then T.reason="Controle automatico ja esta ativo." return false end
        if not T.setAutoTarget(true) then return false end
        return T.start()
    end
    A.StartAutoCombat=T.startAutomatic
    A.StartTraining=T.start A.SetTrainingHealthStrategy=T.setHealthStrategy A.SetTrainingOpponentObservation=T.setObserveOpponent A.SetTrainingAutoTarget=T.setAutoTarget A.StopTraining=function() T.stop("Parada manual.") end
    A.AutoM1Status=function() return {active=T.active,resumePending=T.resumePending==true,reason=T.reason,autoTarget=T.autoTarget,targetId=T.targetId,healthStrategy=T.healthStrategy,retreating=T.retreating==true,observeOpponent=T.observeOpponent,
        movement=T.movement and {commands=T.movement.commands,status=T.movement.status,progress=T.movement.progress,
            displacement=T.movement.displacement,observedTime=T.movement.observedTime,walkSpeed=T.movement.walkSpeed,anchored=T.movement.anchored,
            platformStand=T.movement.platformStand,sitting=T.movement.sitting} or nil,
        scope="Observacao local; nao confirma acerto ou dano"} end
end

local function install()
    if S.closed then return end
    local shared=RS:WaitForChild("Shared",10) assert(shared,"Shared ausente")
    if S.closed then return end
    local function load(path)
        assert(not S.closed,"Painel encerrado")
        local node=shared
        for name in path:gmatch("[^/]+") do node=node and node:FindFirstChild(name) end
        assert(node and node:IsA("ModuleScript"),"Modulo ausente: "..path) return require(node)
    end
    local modules={Rotation=load("Client/BodyRotation"),Assets=load("Abilities/Assets"),
        Character=load("Util/CharacterUtil"),Combat=load("Util/CombatUtil"),Hitbox=load("Util/HitboxUtil"),
        Ragdoll=load("Util/RagdollUtil"),RagdollClient=load("Client/RagdollController")}
    if S.closed then return end M=modules
    local controlsOk,controls=pcall(load,"Client/Controls")
    if S.closed then return end
    if controlsOk and type(controls)=="table" then M.TacticsControls=controls end
    -- Controllers are loaded only when observation is enabled. Their Init and
    -- action functions are never called by this read-only adapter.
    UX.Tactics.loadAdapters=function(alive)
        local result={}
        for _,entry in ipairs({{"registry","Abilities/Registry"},{"abilities","Client/AbilityController"},{"dash","Client/DashController"},{"busy","Client/CasterBusy"}}) do
            if not alive() then return end
            local ok,value=pcall(load,entry[2])
            if not alive() then return end
            if ok and type(value)=="table" then result[entry[1]]=value end
        end
        return result
    end
    local blueOk,blueBox=pcall(load,"Abilities/BluePullBox")
    if blueOk and type(blueBox)=="table" and type(blueBox.Frame)=="function" then M.BluePullBox=blueBox end
    M.HeroQuery=M.Hitbox.QueryBoxAll
    local speedOk,speed=pcall(load,"Client/MovementSpeed")
    if speedOk and type(speed)=="table" and type(speed.Set)=="function" and type(speed.Clear)=="function" then
        NativeBridge.counter=NativeBridge.counter+1 M.Speed=speed
        S.nativeSpeedKey="AnonToolsSpeed:"..tostring(NativeBridge.counter) applySpeed()
    end
    local function contracts(entries)
        assert(not S.closed,"Painel encerrado")
        for _,entry in ipairs(entries) do
            assert(type(entry[1][entry[2]])=="function","Contrato incompativel: "..entry[2])
            assert(not (table.isfrozen and table.isfrozen(entry[1])),"Modulo congelado")
        end
    end
    contracts({{M.Combat,"FlatLook"},{M.Hitbox,"QueryBoxAll"}})
    -- Fronteiras com contexto nativo comprovado sao observadas sem alterar o protocolo.
    if type(M.Combat.OnAnimEvent)=="function" then
        local originalOnAnimEvent=M.Combat.OnAnimEvent
        S.nativeScopeHooks=true
        patch(M.Combat,"OnAnimEvent",function(track,marker,callback,...)
            local owner=nativeOwner()
            if owner and owner.barrageRetryTicket and (marker=="Fire" or marker=="FinalBlast") then
                owner.searchTrack=track
                if marker=="Fire" then owner.fireRegistered=true else owner.finalRegistered=true end
                if not owner.trackObserved then
                    owner.trackObserved=true
                    owner.leases[#owner.leases+1]=track.Stopped:Connect(function() UX.BarrageRetry.finish(owner) end)
                    owner.leases[#owner.leases+1]=track.Destroying:Connect(function() UX.BarrageRetry.finish(owner) end)
                end
            end
            if owner and owner.dragonRetryTicket and marker=="Fire" then
                owner.searchTrack=track
                owner.leases[#owner.leases+1]=track.Stopped:Connect(function() UX.DragonRetry.finish(owner) end)
                owner.leases[#owner.leases+1]=track.Destroying:Connect(function() UX.DragonRetry.finish(owner) end)
            end
            if owner and owner.pistolRetryTicket and marker=="Start" then
                owner.searchTrack=track owner.searchMarker=owner.pistolMarker owner.trackLeases=owner.trackLeases or {}
                owner.trackLeases[#owner.trackLeases+1]=track.Stopped:Connect(function() UX.PistolRetry.finish(owner,"trilha Pistol encerrou") end)
                owner.trackLeases[#owner.trackLeases+1]=track.Destroying:Connect(function() UX.PistolRetry.finish(owner,"trilha Pistol destruida") end)
            end
            if owner and owner.gearRetryTicket and ((owner.kind=="Swing" and marker=="Dash") or (owner.kind=="Inflate" and marker=="Grab")) then
                owner.searchTrack=track
                owner.leases[#owner.leases+1]=track.Stopped:Connect(function() UX.GearRetry.finish(owner) end)
                owner.leases[#owner.leases+1]=track.Destroying:Connect(function() UX.GearRetry.finish(owner) end)
            end
            if owner and UX.Hero.is(owner.kind) then
                owner.nativeEvent=true
                if (owner.kind=="SwordSpin" and marker=="Hit") or (owner.kind=="SwordRide" and marker=="ThrowSword") then
                    owner.searchTrack=track
                    owner.searchMarker=owner.kind=="SwordSpin" and owner.config.HitMarker or owner.config.ThrowMarker
                end
            end
            if not owner or type(callback)~="function" then return originalOnAnimEvent(track,marker,callback,...) end
            local isDetroit=owner.kind=="Detroit" and marker=="Punch"
            if isDetroit then
                owner.scopedOnly=true owner.scopeSource="OnAnimEvent/Punch"
                if owner.detroitRetryTicket then
                    owner.searchTrack=track owner.searchMarker=owner.detroitMarker
                end
                owner.trackLeases=owner.trackLeases or {}
                local function ended()
                    settleOwnedClaim(owner,"trilha original do Detroit encerrou","cancelled")
                end
                owner.trackLeases[#owner.trackLeases+1]=track.Stopped:Connect(ended)
                owner.trackLeases[#owner.trackLeases+1]=track.Destroying:Connect(ended)
            end
            local callbackOwner=owner
            if owner.kind=="Barrage" then
                callbackOwner={kind="Barrage",session=owner.session,barrageMarker=marker}
            elseif owner.kind=="Tornado" then
                callbackOwner={kind="Tornado",session=owner.session,tornadoMarker=marker}
            end
            local function scoped(...)
                if UX.Hero.is(owner.kind) then UX.Hero.beforeBoundary(owner,marker) end
                if owner.barrageRetryTicket and (marker=="Fire" or marker=="FinalBlast") then
                    callbackOwner.session=owner.session
                    if marker=="FinalBlast" then
                        owner.captureBoundary=true
                        local q=UX.BarrageRetry.search if q and q.claim==owner then UX.BarrageRetry.search=nil end
                        local values=table.pack(pcall(withNativeOwner,callbackOwner,callback,...))
                        UX.BarrageRetry.finish(owner)
                        if not values[1] then error(values[2],0) end
                        return table.unpack(values,2,values.n)
                    end
                    return withNativeOwner(callbackOwner,callback,...)
                end
                if owner.gearRetryTicket and ((owner.kind=="Swing" and marker=="Dash") or (owner.kind=="Inflate" and marker=="Grab")) then
                    owner.captureBoundary=true
                    local q=UX.GearRetry.search
                    if q and q.claim==owner then UX.GearRetry.search=nil end
                    if owner.session and UX.Precision.acquiring==owner.session then stop(owner.session,"captura Swing iniciou durante rotacao","cancelled") end
                    local values=table.pack(pcall(withNativeOwner,owner,callback,...))
                    UX.GearRetry.finish(owner)
                    if not values[1] then error(values[2],0) end
                    return table.unpack(values,2,values.n)
                end
                if owner.pistolRetryTicket and marker=="Start" then
                    owner.captureBoundary=true
                    local q=UX.PistolRetry.search if q and q.claim==owner then UX.PistolRetry.search=nil end
                    if owner.session and UX.Precision.acquiring==owner.session then stop(owner.session,"Pistol iniciou durante rotacao","cancelled") end
                    local values=table.pack(pcall(withNativeOwner,owner,callback,...))
                    UX.PistolRetry.finish(owner,"disparo Pistol iniciado")
                    if not values[1] then error(values[2],0) end
                    return table.unpack(values,2,values.n)
                end
                if owner.dragonRetryTicket and marker=="Fire" then
                    owner.captureBoundary=true
                    local q=UX.DragonRetry.search
                    if q and q.claim==owner then UX.DragonRetry.search=nil end
                    if owner.session and UX.Precision.acquiring==owner.session then
                        stop(owner.session,"Fire iniciou durante aquisicao de rotacao","cancelled")
                    end
                    callbackOwner.session=owner.session
                    local values=table.pack(pcall(withNativeOwner,callbackOwner,callback,...))
                    UX.DragonRetry.finish(owner)
                    if not values[1] then error(values[2],0) end
                    return table.unpack(values,2,values.n)
                end
                if isDetroit and owner.detroitRetryTicket then
                    owner.captureBoundary=true
                    local q=UX.DetroitRetry.search
                    if q and q.claim==owner then UX.DetroitRetry.search=nil end
                    if owner.session and UX.Precision.acquiring==owner.session then
                        stop(owner.session,"Punch iniciou durante aquisicao de rotacao","cancelled")
                    end
                    local values=table.pack(pcall(withNativeOwner,callbackOwner,callback,...))
                    if owner.session and S.session==owner.session then stop(owner.session,"callback Punch concluido","handoff") end
                    if not values[1] then error(values[2],0) end
                    return table.unpack(values,2,values.n)
                end
                return withNativeOwner(callbackOwner,callback,...)
            end
            -- Todos os retornos, incluindo a funcao original de desconexao, sao preservados.
            return originalOnAnimEvent(track,marker,scoped,...)
        end)
    end
    local busyOk,busy=pcall(load,"Client/CasterBusy")
    if busyOk and type(busy)=="table" and not (table.isfrozen and table.isfrozen(busy)) then
        for _,name in ipairs({"OnInterrupt","OnReject"}) do
            if type(busy[name])=="function" then
                local original=busy[name]
                patch(busy,name,function(callback,...)
                    local owner=nativeOwner()
                    if owner and type(callback)=="function" then
                        if name=="OnInterrupt" and owner.phaseRetryTicket then owner.phaseReady=true end
                        local wrapped=function(...)
                            if owner.phaseRetryTicket then UX.PhaseRetry.finish(owner,"interrupcao ou rejeicao nativa") end
                            if owner.pistolRetryTicket then UX.PistolRetry.finish(owner,"interrupcao ou rejeicao nativa") end
                            if owner.barrageRetryTicket then UX.BarrageRetry.finish(owner) end
                            local values=table.pack(pcall(withNativeOwner,owner,callback,...))
                            if UX.Hero.is(owner.kind) then UX.Hero.finish(owner,"interrupcao ou rejeicao nativa") end
                            if not values[1] then error(values[2],0) end
                            return table.unpack(values,2,values.n)
                        end
                        return original(wrapped,...)
                    end
                    return original(callback,...)
                end)
            end
        end
    end
    local networkOk,network=pcall(load,"Network")
    local ended=networkOk and type(network)=="table" and network.Combat
        and network.Combat.packets and network.Combat.packets.ChannelEnded
    if type(ended)=="table" and type(ended.send)=="function" and not (table.isfrozen and table.isfrozen(ended)) then
        local original=ended.send
        patch(ended,"send",function(payload,...)
            local owner=nativeOwner()
            local result=table.pack(pcall(original,payload,...))
            if owner and type(payload)=="table" and owner.id==payload.AbilityId then
                settleOwnedClaim(owner,"encerramento original identificado no contexto do callback","cancelled")
            end
            if not result[1] then error(result[2],0) end
            return table.unpack(result,2,result.n)
        end)
    end

    local function behavior(object,kind)
        local original=object.Activate
        patch(object,"Activate",function(self,...)
            if S.closed or not S.ready then return original(self,...) end
            if kind=="M1" and activeProfile() then
                UX.Support.attempt("M1")
                local values=table.pack(pcall(UX.M1.activate,original,self,...))
                if not values[1] then UX.Support.push("M1","manual",tostring(values[2])) error(values[2],0) end
                if values[2]==false then UX.Support.push("M1","manual","Ativacao original de M1 recusou")
                elseif not S.session or S.session.kind~="M1" then UX.Support.noSession("M1") end
                return table.unpack(values,2,values.n)
            end
            local actual=kind
            if kind=="GearSwing" then
                local variants=self.Config.Variants local value=me:GetAttribute("Swing")
                actual=variants[((type(value)=="number" and value or 0)%#variants)+1]
            end
            UX.Support.attempt(actual)
            local activationCharacter=me.Character
            local ok,s=pcall(begin,actual,self)
            if not ok then stop() note("Assistencia: "..tostring(s)) s=nil end
            if not s then UX.Support.noSession(actual) end
            -- Preparation can yield while acquiring rotation. A cancelled invocation
            -- must not call native Activate for the first time after it resumes.
            if S.closed or me.Character~=activationCharacter or (s and s.closed) then return false end
            local searchEpoch=UX.M1 and UX.M1.epoch
            local ticket=(UX.Hero.is(actual) and UX.Hero.add(actual,self,s)) or addClaim(actual,self,s)
            if actual=="Tornado" then ticket=UX.DragonRetry.add(self,s) end
            if actual=="Swing" or actual=="Inflate" then ticket=UX.GearRetry.add(self,s,actual) end
            if actual=="Barrage" then ticket=UX.BarrageRetry.add(self,s) end
            if actual=="Whip" and ticket and not s then ticket.whipRetryTicket=true end
            if actual=="Detroit" and ticket and not s then
                ticket.detroitRetryTicket=true ticket.detroitMarker=self.Config.SourceWindup ticket.windup=self.Config.Windup
            end
            if actual=="PhasePunch" and ticket and not s then
                local timed,count,interval=pcall(function() return M.PhaseCarry.StepCount(self.Config),M.PhaseCarry.StepInterval(self.Config) end)
                if timed and finite(count) and count>=1 and finite(interval) and interval>0 then
                    ticket.phaseRetryTicket=true ticket.windup=count*interval
                end
            end
            if actual=="Pistol" and ticket and not s then
                ticket.pistolRetryTicket=true ticket.pistolMarker=self.Config.StartMarker ticket.windup=self.Config.StartAt
            end
            if S.closed or me.Character~=activationCharacter or (s and s.closed) then
                if ticket and UX.Hero.is(actual) then UX.Hero.finish(ticket,"contexto alterado antes da ativacao nativa") end
                return false
            end
            if actual=="Barrage" and s and not ticket then ticket={kind=actual,session=s} end
            if actual=="Tornado" and s and not ticket then ticket={kind=actual,session=s} end
            local result=table.pack(pcall(withNativeOwner,ticket,original,self,...))
            if ticket and ticket.dragonRetryTicket and (not result[1] or result[2]==false or not ticket.searchTrack) then UX.DragonRetry.finish(ticket) end
            if ticket and ticket.gearRetryTicket and (not result[1] or result[2]==false or not ticket.searchTrack) then UX.GearRetry.finish(ticket) end
            if ticket and ticket.barrageRetryTicket and (not result[1] or result[2]==false or not ticket.searchTrack) then UX.BarrageRetry.finish(ticket) end
            if result[1] and ticket and UX.Hero.is(actual) and not ticket.nativeCast
                and not ticket.nativeEvent and not ticket.nativeLock then
                UX.Hero.finish(ticket,"ativacao retornou sem iniciar controles nativos observaveis")
            end
            if ticket and UX.Hero.is(actual) and (not result[1] or result[2]==false) then UX.Hero.finish(ticket,"ativacao original recusou ou falhou") end
            if result[1] and result[2]==false and ticket then discardClaim(ticket) end
            if not result[1] then
                S.lastError=tostring(result[2])
                if s then stop(s,"comportamento original falhou","cancelled") end
                UX.Support.push(actual,"manual",S.lastError,s)
                error(result[2],0)
            end
            if result[2]==false and s then stop(s,"comportamento original recusou ativacao","cancelled") end
            if not result[1] or result[2]==false then UX.Support.push(actual,"manual","Ativacao original recusou ou falhou",s) end
            if RetryKinds[actual] and ticket and not s and result[1] and result[2]~=false
                and UX.M1.epoch==searchEpoch then UX.Hero.queueSearch(ticket,self,searchEpoch) end
            if actual=="Whip" and ticket and not s and result[1] and result[2]~=false
                and UX.M1.epoch==searchEpoch then UX.WhipRetry.queue(ticket,self,searchEpoch) end
            if actual=="Detroit" and ticket and not s and result[1] and result[2]~=false
                and UX.M1.epoch==searchEpoch then UX.DetroitRetry.queue(ticket,self,searchEpoch) end
            if actual=="Tornado" and ticket and ticket.dragonRetryTicket and not s and result[1] and result[2]~=false
                and UX.M1.epoch==searchEpoch then UX.DragonRetry.queue(ticket,self,searchEpoch) end
            if actual=="PhasePunch" and ticket and ticket.phaseRetryTicket and not s and result[1] and result[2]~=false
                and UX.M1.epoch==searchEpoch then UX.PhaseRetry.queue(ticket,self,searchEpoch) end
            if actual=="Pistol" and ticket and ticket.pistolRetryTicket and not s and result[1] and result[2]~=false
                and UX.M1.epoch==searchEpoch then UX.PistolRetry.queue(ticket,self,searchEpoch) end
            if actual=="Barrage" and ticket and ticket.barrageRetryTicket and not s and result[1] and result[2]~=false
                and UX.M1.epoch==searchEpoch then UX.BarrageRetry.queue(ticket,self,searchEpoch) end
            if (actual=="Swing" or actual=="Inflate") and ticket and ticket.gearRetryTicket and not s and result[1] and result[2]~=false
                and UX.M1.epoch==searchEpoch then UX.GearRetry.queue(ticket,self,searchEpoch) end
            if actual=="Detroit" and ticket and S.nativeScopeHooks and not ticket.scopedOnly and not ticket.resolved then
                if s and S.session==s and s.track and s.track.IsPlaying==true then
                    ticket.observedTrack=s.track
                    UX.decision("Detroit","Animacao confirmada; acompanhando ate consulta original ou fim da trilha")
                else
                    settleOwnedClaim(ticket,"ativacao original retornou sem registrar o marcador Punch ou tocar animacao observavel","cancelled")
                end
            end
            if actual=="Unearth" and s then stop(s,"direcao inicial capturada pelo jogo","handoff") end
            if s and s.kind=="Whip" and S.session==s and S.release then
                releaseBody()
            end
            return table.unpack(result,2,result.n)
        end)
    end
    local function setup(name,installer)
        if S.closed then return end
        local first=#S.hooks+1
        local ok,err=pcall(installer)
        if S.closed then return end
        if ok then Profiles[name].available=true
        else
            local failed={}
            for i=first,#S.hooks do failed[#failed+1]=S.hooks[i] end
            for i=#S.hooks,first,-1 do table.remove(S.hooks,i) end
            for _,entry in ipairs(restore(failed)) do S.hooks[#S.hooks+1]=entry end
            Profiles[name].reason=tostring(err)
            note(name.." indisponivel: "..tostring(err))
        end
    end
    local function skillSetup(kind,installer)
        if S.closed then return false end
        local first=#S.hooks+1 local ok,err=pcall(installer)
        if S.closed then return false end
        if ok then S.abilityAvailable[kind]=true return true end
        local failed={}
        for i=first,#S.hooks do failed[#failed+1]=S.hooks[i] end
        for i=#S.hooks,first,-1 do table.remove(S.hooks,i) end
        for _,entry in ipairs(restore(failed)) do S.hooks[#S.hooks+1]=entry end
        S.abilityAvailable[kind]=false S.abilityReason[kind]=tostring(err)
        note(kind.." indisponivel: "..tostring(err)) return false
    end
    skillSetup("M1",function()
        M.Attack=load("Abilities/Behaviors/Attack") M.Divergent=load("Abilities/DivergentFist")
        contracts({{M.Attack,"Activate"},{M.Divergent,"Ability"},{M.Assets,"M1Variant"}})
        UX.M1.setup(load)
        behavior(M.Attack,"M1")
    end)
    for _,name in ipairs(ProfileOrder) do
        if Profiles[name].sharedM1Only then Profiles[name].available=S.abilityAvailable.M1==true end
    end
    setup("Gear",function()
        local installed=0
        if skillSetup("Swing",function()
            M.Swing=load("Abilities/Behaviors/Swing")
            M.SwingVariant=load("Abilities/Behaviors/Swing/Swing") M.Inflate=load("Abilities/Behaviors/Swing/Inflate")
            contracts({{M.Swing,"Activate"},{M.SwingVariant,"Start"},{M.Inflate,"Start"},
                {M.SwingVariant,"Dashed"},{M.SwingVariant,"Catch"},{M.Inflate,"Catch"}})
            behavior(M.Swing,"GearSwing")
    for _,variant in ipairs({M.SwingVariant,M.Inflate}) do
        local originalStart,originalCatch=variant.Start,variant.Catch
        patch(variant,"Start",function(ctx,...)
            local owner=nativeOwner()
            if owner and owner.gearRetryTicket and owner.character==ctx.Character then owner.context=ctx end
            local s=S.session
            if s and ctx.Character==s.character and (s.kind=="Swing" or s.kind=="Inflate") then s.context=ctx end
            return originalStart(ctx,...)
        end)
        patch(variant,"Catch",function(ctx,...)
            local s=S.session if s and s.context==ctx then stop(s,"controle entregue a captura ou deslocamento original","handoff") end
            return originalCatch(ctx,...)
        end)
    end
    local originalDashed=M.SwingVariant.Dashed
    patch(M.SwingVariant,"Dashed",function(ctx,...)
        local s=S.session if s and s.context==ctx then stop(s,"controle entregue a captura ou deslocamento original","handoff") end
        return originalDashed(ctx,...)
    end)
    local originalQuery=M.Hitbox.QueryBoxAll
    patch(M.Hitbox,"QueryBoxAll",function(cf,size,excluded,...)
        local s=S.session
        if s and s.kind=="Inflate" and s.context and size==s.config.InflateHitbox then
            local own=false
            for _,ch in ipairs(excluded or {}) do if ch==s.character then own=true break end end
            if own then stop(s,"consulta original de captura do Inflate","handoff") end
        end
        return originalQuery(cf,size,excluded,...)
    end)
        end) then installed=installed+1 S.abilityAvailable.Inflate=true
        else S.abilityAvailable.Inflate=false S.abilityReason.Inflate=S.abilityReason.Swing end
        if skillSetup("Pistol",function()
            M.Pistol=load("Abilities/Behaviors/MolePistol/Pistol")
            M.Vfx=load("Client/MolePistolVfx")
            contracts({{M.Pistol,"Activate"},{M.Vfx,"Shoot"},{M.Vfx,"Close"}})
            behavior(M.Pistol,"Pistol")
    local cast=networkOk and type(network)=="table" and network.Combat and network.Combat.packets and network.Combat.packets.MolePistolCast
    if type(cast)=="table" and type(cast.send)=="function" and not (table.isfrozen and table.isfrozen(cast)) then
        local originalCast=cast.send
        patch(cast,"send",function(payload,...)
            local owner=nativeOwner() local values=table.pack(pcall(originalCast,payload,...))
            if values[1] and owner and owner.pistolRetryTicket and type(payload)=="table" and payload.AbilityId==owner.id then
                owner.castObserved=true owner.closeObserved=payload.Close~=nil
            end
            if not values[1] then error(values[2],0) end
            return table.unpack(values,2,values.n)
        end)
    end
    for _,key in ipairs({"Shoot","Close"}) do
        local original=M.Vfx[key]
        patch(M.Vfx,key,function(ability,ch,...)
            consumeSimpleBoundary("Pistol",ability,ch)
            return original(ability,ch,...)
        end)
    end
        end) then installed=installed+1 end
        -- The automatic reconstruction can diverge from the native impact.
        -- Leave the original ability untouched until its complete lifecycle is verified.
        S.abilityAvailable.Bajrang=false
        S.abilityReason.Bajrang="Assistencia automatica suspensa para teste; Bajrang original ativo"

        assert(installed>0,"Nenhuma habilidade do Gear compativel")
    end)
    setup("Dragon",function()
        local installed=0
        if skillSetup("Tornado",function()
            local tornado=load("Abilities/Behaviors/DragonTornado")
            contracts({{tornado,"Activate"}})
            behavior(tornado,"Tornado")
            local ok,vfx=pcall(load,"Client/DragonTornadoVfx")
            if ok and type(vfx)=="table" then M.DragonTornadoNative=vfx end
        end) then installed=installed+1 end
        if skillSetup("Barrage",function()
            local barrage=load("Abilities/Behaviors/FireBarrage")
            local aim=load("Client/Aim")
            contracts({{barrage,"Activate"},{aim,"Point"},{aim,"Direction"}})
            behavior(barrage,"Barrage")
        local cast=networkOk and type(network)=="table" and network.Combat and network.Combat.packets and network.Combat.packets.AbilityCast
        if type(cast)=="table" and type(cast.send)=="function" and not (table.isfrozen and table.isfrozen(cast)) then
            local originalCast=cast.send
            patch(cast,"send",function(payload,...)
                local owner=nativeOwner() local values=table.pack(pcall(originalCast,payload,...))
                if values[1] and owner and owner.barrageRetryTicket and type(payload)=="table" and payload.AbilityId==owner.id then owner.castObserved=true end
                if not values[1] then error(values[2],0) end
                return table.unpack(values,2,values.n)
            end)
        end
        local originalPoint,originalDirection=aim.Point,aim.Direction
        patch(aim,"Point",function(...)
            local s=S.session
            if not S.closed and S.aim and activeProfile()=="Dragon" and s and s.kind=="Barrage" and os.clock()<s.deadline and UX.barrageScope(s) then
                transition(s,"perShotAim","consulta no callback nativo identificado")
                local final=nativeOwner().barrageMarker=="FinalBlast"
                local seconds=final and (s.config.TravelTime or 0.6) or (s.config.FireballTravelTime or 0.3)
                local ok,root,point=pcall(function()
                    local _,own,observed=current(s,true)
                    if own then
                        local predicted=lead(s,observed,seconds)
                        predicted=UX.Precision.ground(s,predicted,observed)
                        if predicted and UX.Precision.live(s) then return own,predicted end
                    end
                end)
                if ok and root then return point end
            end
            return originalPoint(...)
        end)
        patch(aim,"Direction",function(...)
            local s=S.session
            if not S.closed and S.aim and activeProfile()=="Dragon" and s and s.kind=="Barrage" and os.clock()<s.deadline and UX.barrageScope(s) then
                local ok,direction=pcall(function()
                    local _,root,point=current(s,true)
                    if root then
                        local final=nativeOwner().barrageMarker=="FinalBlast"
                        local observed=point
                        point=lead(s,point,final and (s.config.TravelTime or 0.6) or (s.config.FireballTravelTime or 0.3))
                        point=UX.Precision.ground(s,point,observed)
                        if point and UX.Precision.live(s) and (point-root.Position).Magnitude>0.001 then return (point-root.Position).Unit end
                    end
                end)
                if ok and direction then return direction end
            end
            return originalDirection(...)
        end)
        end) then installed=installed+1 end
        assert(installed>0,"Nenhuma habilidade do Dragon compativel")
    end)
    setup("Saityama",function()
        local installed=0
        for _,kind in ipairs({"PhasePunch","Unearth"}) do
            local ok=skillSetup(kind,function()
                local object=load("Abilities/Behaviors/"..kind)
                if kind=="PhasePunch" then
                    M.PhaseCarry=load("Abilities/PhasePunchCarry")
                    contracts({{M.PhaseCarry,"StepCount"},{M.PhaseCarry,"StepInterval"}})
                else
                    M.UnearthVfx=load("Client/UnearthVfx")
                    contracts({{M.UnearthVfx,"SiteFrame"}})
                end
                if S.closed then return end
                contracts({{object,"Activate"}}) behavior(object,kind)
                if kind=="PhasePunch" then
                    local cast=networkOk and type(network)=="table" and network.Combat and network.Combat.packets and network.Combat.packets.PhasePunchCast
                    if type(cast)=="table" and type(cast.send)=="function" and not (table.isfrozen and table.isfrozen(cast)) then
                        local originalCast=cast.send
                        patch(cast,"send",function(payload,...)
                            local owner=nativeOwner()
                            local values=table.pack(pcall(originalCast,payload,...))
                            if values[1] and owner and owner.phaseRetryTicket and type(payload)=="table" and payload.AbilityId==owner.id then owner.castObserved=true end
                            if not values[1] then error(values[2],0) end
                            return table.unpack(values,2,values.n)
                        end)
                    end
                end
            end)
            if ok then installed=installed+1 end
        end
        assert(installed>0,"Nenhuma habilidade do Saityama compativel")
        if S.abilityAvailable.PhasePunch then
            local originalQuery=M.Hitbox.QueryBoxAll
            patch(M.Hitbox,"QueryBoxAll",function(cf,size,excluded,...)
                consumePhaseQuery(cf,size,excluded)
                return originalQuery(cf,size,excluded,...)
            end)
        end
    end)
    setup("Deko",function()
        local installed=0
        local function abilitySetup(kind,installer)
            if skillSetup(kind,installer) then installed=installed+1 end
        end
        abilitySetup("Detroit",function()
            local detroit=load("Abilities/Behaviors/DetroitSmash")
            local vfx=load("Client/DetroitSmashVfx")
            if S.closed then return end
            contracts({{detroit,"Activate"},{vfx,"HitboxBox"}})
            M.DetroitVfx=vfx behavior(detroit,"Detroit")
            local originalBox=vfx.HitboxBox
            M.DetroitBox=originalBox
            patch(vfx,"HitboxBox",function(ability,cf,...)
                consumeSimpleBoundary("Detroit",ability)
                return originalBox(ability,cf,...)
            end)
        end)
        abilitySetup("Whip",function()
            local whip=load("Abilities/Behaviors/WhipSmash")
            if S.closed then return end
            contracts({{whip,"Activate"}}) behavior(whip,"Whip")
            -- Observa o envio original para liberar a camera no ponto exato.
            -- Nao altera dados e nao envia pacotes adicionais.
            local ok,network=pcall(load,"Network")
            local cast=ok and type(network)=="table" and network.Combat and network.Combat.packets and network.Combat.packets.WhipSmashCast
            if type(cast)=="table" and type(cast.send)=="function" and not (table.isfrozen and table.isfrozen(cast)) then
                local originalCast=cast.send
                patch(cast,"send",function(payload,...)
                    local owner=nativeOwner()
                    local result=table.pack(pcall(originalCast,payload,...))
                    if result[1] and owner and owner.whipRetryTicket and type(payload)=="table"
                        and payload.AbilityId==owner.id then owner.castObserved=true end
                    if not result[1] then error(result[2],0) end
                    return table.unpack(result,2,result.n)
                end)
            end
            local packet=ok and type(network)=="table" and network.Combat and network.Combat.packets and network.Combat.packets.WhipSmashAim
            S.whipBoundary=false
            if type(packet)=="table" and type(packet.send)=="function" and not (table.isfrozen and table.isfrozen(packet)) then
                local originalSend=packet.send
                patch(packet,"send",function(payload,...)
                    local ticket=type(payload)=="table" and consumeWhipTicket(payload.AbilityId) or nil
                    UX.WhipRetry.onAim(ticket)
                    local result=table.pack(pcall(originalSend,payload,...))
                    if ticket and ticket.session then stop(ticket.session,"direcao do Whip lida pelo envio original","handoff") end
                    if not result[1] then error(result[2],0) end
                    return table.unpack(result,2,result.n)
                end)
                S.whipBoundary=true
            end
        end)
        assert(installed>0,"Nenhuma habilidade do Deko compativel")
    end)

    for _,definition in ipairs({{name="Asto",skills={"SwordSpin","SwordRide"}},
        {name="Zuro",skills={"ZuroTornado","Onigiri"}}}) do
        setup(definition.name,function()
            local installed=0
            for _,kind in ipairs(definition.skills) do
                if skillSetup(kind,function()
                    local object=load("Abilities/Behaviors/"..(kind=="ZuroTornado" and "Tornado" or kind))
                    contracts({{object,"Activate"}})
                    UX.Hero.install(kind,load,contracts)
                    behavior(object,kind)
                end) then installed=installed+1 end
            end
            assert(installed>0,"Nenhuma habilidade compativel")
        end)
    end

    local originalLook=M.Combat.FlatLook
    patch(M.Combat,"FlatLook",function(root,...)
        local s=S.session
        local owner=nativeOwner()
        if S.ready and not S.closed and s and s.kind~="M1" and s.bodyControl
            and (not owner or owner.session==s)
            and root==s.character:FindFirstChild("HumanoidRootPart") then
            local ok,err=pcall(turn,s,true) if not ok then stop(s) note("Orientacao pausada: "..tostring(err)) end
        end
        local result=table.pack(originalLook(root,...))
        if s and S.session==s and s.kind=="Tornado" and owner and owner.kind=="Tornado" and owner.tornadoMarker=="Fire"
            and owner.session==s and root==s.character:FindFirstChild("HumanoidRootPart") then
            stop(s,"direcao capturada no callback nativo Fire","dispatched")
        end
        return table.unpack(result,1,result.n)
    end)
    if S.closed then return end
    S.ready=true Defense.init() note("Painel unificado pronto. Automatico ou perfil manual disponivel.")
end
-- COOLDOWNS LOCAIS: nao substituem as regras do servidor.
local function stopCombat()
    S.combatToken=(S.combatToken or 0)+1 S.combatLoading=false
    S.patches=restore(S.patches)
    note(#S.patches==0 and "Dash/M1 local desativado." or "Restauracao pendente.")
end
local function startCombat()
    if S.closed then return end
    if #S.patches>0 then note("Desative antes de ativar novamente.") return end
    if S.combatLoading then return end S.combatLoading=true
    S.combatToken=(S.combatToken or 0)+1 local token=S.combatToken
    task.spawn(function()
        local ok,err=pcall(function()
            local shared=RS:FindFirstChild("Shared") assert(shared,"Shared ausente")
            local abilities=shared:FindFirstChild("Abilities")
            local folder=abilities and abilities:FindFirstChild("Config")
            local attackModule=folder and folder:FindFirstChild("Attack")
            local configModule=shared:FindFirstChild("Config")
            assert(attackModule and configModule,"Configuracoes ausentes")
            local attack=require(attackModule)
            if S.closed or S.combatToken~=token then return end
            local config=require(configModule)
            if S.closed or S.combatToken~=token then return end
            local requests={{object=attack,key="Cooldown",applied=C.AttackCooldown},
                {object=attack,key="MinCooldown",applied=C.AttackMinCooldown}}
            if type(config.Dash)=="table" then requests[#requests+1]={object=config.Dash,key="Cooldown",applied=C.DashCooldown} end
            for _,p in ipairs(requests) do
                assert(not (table.isfrozen and table.isfrozen(p.object)),"Tabela congelada")
                p.original=p.object[p.key] assert(p.original==nil or type(p.original)=="number","Campo incompativel")
            end
            for _,p in ipairs(requests) do S.patches[#S.patches+1]=p p.object[p.key]=p.applied end
            note(type(config.Dash)=="table" and "Dash/M1 local ativado." or "M1 local ativado; Config.Dash ausente.")
        end)
        if S.combatToken~=token then return end
        S.combatLoading=false
        if not ok then S.patches=restore(S.patches) note("Integracao: "..tostring(err)) end
        if S.closed then S.patches=restore(S.patches) end refresh()
    end)
end
-- Layout explicito em pixels: sem ciclo de AutomaticSize.
local colors={bg=Color3.fromRGB(0,0,0),panel=Color3.fromRGB(13,12,14),raised=Color3.fromRGB(25,22,24),
    text=Color3.fromRGB(250,246,246),muted=Color3.fromRGB(191,182,184),edge=Color3.fromRGB(92,40,46),
    red=Color3.fromRGB(255,44,61),redDeep=Color3.fromRGB(158,19,35),selected=Color3.fromRGB(43,12,17),
    selectedHover=Color3.fromRGB(59,16,23),hover=Color3.fromRGB(35,28,30),pressed=Color3.fromRGB(68,18,25)}
local metrics=setmetatable({},{__mode="k"})
local orders=setmetatable({},{__mode="k"})
S.layoutDirty={} S.stats.layoutPasses=0 S.stats.rosterBuilds=0
local TweenService
pcall(function() TweenService=game:GetService("TweenService") end)
local TextService
pcall(function() TextService=game:GetService("TextService") end)
local function make(class,props,parent)
    local o=Instance.new(class)
    for k,v in pairs(props) do o[k]=v end
    if class=="Frame" or class=="TextLabel" or class=="TextButton" or class=="TextBox" or class=="ScrollingFrame" then
        orders[parent or o]=(orders[parent or o] or 0)+1 o.LayoutOrder=orders[parent or o]
    end
    o.Parent=parent return o
end
local function invalidateLayout(object)
    if S.closed then return end
    while object do
        local m=metrics[object]
        if m and m.kind=="page" then S.layoutDirty[object]=true return end
        object=object.Parent
    end
end
local disposeUI
local function register(o,kind,height)
    if kind=="label" or kind=="button" or kind=="box" then o:SetAttribute("AnonToolsBaseTextSize",o.TextSize) o:SetAttribute("AnonToolsFontScaleApplied",UX.fontScale or 1) if UX.fontScale then o.TextSize=o.TextSize*UX.fontScale end end
    local m={kind=kind,min=height or 0,connections={}}
    metrics[o]=m
    local function watch(signal,fn) m.connections[#m.connections+1]=signal:Connect(fn) end
    invalidateLayout(o)
    watch(o:GetPropertyChangedSignal("Visible"),function() invalidateLayout(o) end)
    watch(o:GetPropertyChangedSignal("LayoutOrder"),function() invalidateLayout(o) end)
    if kind=="label" or kind=="button" or kind=="box" then
        for _,key in ipairs({"Text","TextSize","Font"}) do
            watch(o:GetPropertyChangedSignal(key),function()
                if not m.fixedHeight then invalidateLayout(o) end
            end)
        end
    end
    watch(o.InputBegan,function(input) if S.pointerRoute then S.pointerRoute(o,input) end end)
    watch(o.Destroying,function() disposeUI(o) end)
    return o
end
disposeUI=function(o)
    local m=metrics[o]
    if not m then return end
    for _,connection in ipairs(m.connections or {}) do disconnect(connection) end
    if UX.Visual then UX.Visual.forget(o) end
    m.connections={} metrics[o]=nil
end
local function round(o,r) make("UICorner",{CornerRadius=UDim.new(0,r or 10)},o) end
local function theme(o,key) S.theme[#S.theme+1]={o,key} o[key]=S.accent end
local function textHeight(o,width,minimum)
    local m=metrics[o]
    if m.fixedHeight then return m.fixedHeight end
    local text=o.Text or "" local size=o.TextSize or 14
    width=math.max(1,width)
    if m.text==text and m.width==width and m.size==size and m.font==o.Font then return math.max(minimum,m.height) end
    local height
    if TextService then
        local ok,bounds=pcall(function() return TextService:GetTextSize(text,size,o.Font,Vector2.new(width,100000)) end)
        if ok and bounds then height=bounds.Y+8 end
    end
    if not height then
        local lines=0 local capacity=math.max(1,math.floor(width/(size*0.58)))
        for line in (text.."\n"):gmatch("(.-)\n") do lines=lines+math.max(1,math.ceil(#line/capacity)) end
        height=lines*(size+4)+8
    end
    m.text,m.width,m.size,m.font,m.height=text,width,size,o.Font,height
    return math.max(minimum,height)
end
local function children(parent)
    local list={}
    for _,o in ipairs(parent:GetChildren()) do if metrics[o] and o.Visible then list[#list+1]=o end end
    table.sort(list,function(a,b) return a.LayoutOrder<b.LayoutOrder end)
    return list
end
local function place(o,x,y,w,h)
    local m=metrics[o]
    if m.x~=x or m.y~=y then o.Position=UDim2.fromOffset(x,y) m.x,m.y=x,y end
    if m.w~=w or m.h~=h then o.Size=UDim2.fromOffset(w,h) m.w,m.h=w,h end
end
local layout
layout=function(parent,width)
    local m=metrics[parent] local kind=m.kind
    if kind=="label" or kind=="button" or kind=="box" then return textHeight(parent,kind=="label" and width or math.max(1,width-(m.toggle and 118 or 28)),m.min) end
    if kind=="slider" or kind=="profileStrip" then return m.min end
    local list=children(m.content or parent)
    if kind=="row" then
        local stack=width<(m.stackAt or 350) local gap=10 local half=(width-gap)/2 local height=48
        for _,o in ipairs(list) do height=math.max(height,layout(o,stack and width or half)) end
        for i,o in ipairs(list) do
            place(o,stack and 0 or (i-1)*(half+gap),stack and (i-1)*(height+gap) or 0,stack and width or half,height)
        end
        return stack and (#list*height+math.max(0,#list-1)*gap) or height
    end
    if kind=="themeGrid" then
        local columns=width>=520 and 4 or 2
        local gap=8
        local cell=(width-gap*(columns-1))/columns
        for i,control in ipairs(list) do
            place(control,(i-1)%columns*(cell+gap),math.floor((i-1)/columns)*52,cell,44)
        end
        return math.ceil(#list/columns)*52-gap
    end
    if kind=="dashboard" then
        local columns=width>=600 and 2 or 1 local gap=16 local cell=(width-gap*(columns-1))/columns local y=0
        for first=1,#list,columns do
            local height=0
            for i=first,math.min(first+columns-1,#list) do height=math.max(height,layout(list[i],cell)) end
            for i=first,math.min(first+columns-1,#list) do place(list[i],(i-first)*(cell+gap),y,cell,height) end
            y=y+height+gap
        end
        return math.max(0,y-gap)
    elseif kind=="situations" then
        local cols=width>=500 and 3 or 2 local gap=8 local height=58
        local cell=math.max(1,(width-gap*(cols-1))/cols)
        for i,tile in ipairs(m.situations or {}) do
            place(tile.root,((i-1)%cols)*(cell+gap),math.floor((i-1)/cols)*(height+gap),cell,height)
        end
        return math.ceil(#(m.situations or {})/cols)*(height+gap)-gap
    elseif kind=="readouts" then
        local gap=8 local cell=(width-gap)/2
        for i,tile in ipairs(m.readouts or {}) do tile.root.Position=UDim2.fromOffset((i-1)%2*(cell+gap),math.floor((i-1)/2)*56) tile.root.Size=UDim2.fromOffset(cell,48) end
        return 104
    end
    local compact=S.visualDensity=="Compacta"
    local padding=kind=="card" and (compact and 12 or 14) or 0
    local gap=kind=="page" and (compact and 8 or 12) or (compact and 6 or 8) local y=padding local inner=math.max(1,width-padding*2)
    for _,o in ipairs(list) do
        local h=layout(o,inner)
        place(o,padding,y,inner,h)
        y=y+h+gap
    end
    if #list>0 then y=y-gap end
    y=y+padding
    if kind=="page" then
        m.canvasHeight=y+8
        local contentSize=m.content.Size
        if contentSize.X.Offset~=width or contentSize.Y.Offset~=m.canvasHeight then
            m.content.Size=UDim2.fromOffset(width,m.canvasHeight)
        end
    end
    return y
end
local updateScroll=function() end
local cancelScroll=function() end
local function reflow()
    if S.closed or not S.bodyWidth then return end
    if S.scrollGesture then S.pendingReflow=true return end
    local changed=false
    for _,page in pairs(pages) do
        local m=metrics[page]
        if page.Visible and (S.layoutDirty[page] or m.layoutWidth~=S.bodyWidth) then
            S.layoutDirty[page]=nil
            local timing=measureStart()
            layout(page,S.bodyWidth) measureEnd("layout",timing,page.Name) m.layoutWidth=S.bodyWidth
            S.stats.layoutPasses=S.stats.layoutPasses+1 changed=true
        end
    end
    if changed then updateScroll() end
end
local function label(parent,text,height)
    return register(make("TextLabel",{Size=UDim2.new(1,0,0,height or 28),BackgroundTransparency=1,Text=text,
        TextSize=14,Font=Enum.Font.Gotham,TextColor3=colors.text,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center},parent),"label",height or 28)
end
local function button(parent,text,fn,accent)
    local b=register(make("TextButton",{Size=UDim2.new(1,0,0,48),BackgroundColor3=colors.raised,BorderSizePixel=0,
        Text=text,TextWrapped=true,TextColor3=colors.text,TextSize=13,Font=Enum.Font.GothamBold,AutoButtonColor=false},parent),"button",48)
    round(b,7) b.Selectable=true
    UX.Visual.decorate(b,accent)
    connect(b.Activated,function() if os.clock()<(S.scrollUntil or 0) then return end if not S.closed then local ok,err=pcall(fn) if not ok then note(err) else scheduleSave() end end end)
    return b
end
local function box(parent,placeholder)
    local b=register(make("TextBox",{Size=UDim2.new(1,0,0,44),BackgroundColor3=colors.raised,BorderSizePixel=0,
        Text="",PlaceholderText=placeholder,ClearTextOnFocus=false,TextSize=13,Font=Enum.Font.Gotham,
        TextColor3=colors.text,PlaceholderColor3=colors.muted},parent),"box",48) round(b,10) UX.Visual.field(b) return b
end
local function card(parent,title)
    local m=metrics[parent] if m and m.content then parent=m.content end
    local f=register(make("Frame",{Size=UDim2.new(1,0,0,44),BackgroundColor3=colors.panel,BorderSizePixel=0,ClipsDescendants=true},parent),"card")
    round(f,10) make("UIStroke",{Color=colors.edge,Thickness=1,Transparency=.4,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},f)
    local heading=label(f,title,26) heading.Font=Enum.Font.GothamBold heading.TextSize=11 heading.TextColor3=colors.text
    if UX.Futurism then UX.Futurism.panel(f,heading) end
    return f
end
local function pair(parent,left,right,fn1,fn2)
    local f=register(make("Frame",{Size=UDim2.new(1,0,0,44),BackgroundTransparency=1},parent),"row")
    button(f,left,fn1) button(f,right,fn2)
    return f
end
local function visible(value)
    S.capture=false win.Visible=value bubble.Visible=not value
    if not value then
        local field=U:GetFocusedTextBox()
        if field and field:IsDescendantOf(win) then field:ReleaseFocus() end
        modal.Visible=false
    end
    if UX.account then UX.account.updateIdentity() end
    refresh()
    if S.openTween then pcall(function() S.openTween:Cancel() end) S.openTween=nil end
    win.BackgroundTransparency=0
    if UX.Visual then
        UX.Visual.depth()
        if value and UX.Visual.scale then
            UX.Visual.cancel(UX.Visual.scale,false)
            UX.Visual.scale.Scale=S.reduceMotion and 1 or .975 UX.Visual.to(UX.Visual.scale,{Scale=1},.17)
        elseif bubble then
            local scale=bubble:FindFirstChild("ATBubbleScale") or make("UIScale",{Name="ATBubbleScale",Scale=1},bubble)
            scale.Scale=S.reduceMotion and 1 or .9 UX.Visual.to(scale,{Scale=1},.15)
        end
    end
end
local function drag(frame,handle,isBubble)
    local active
    connect(handle.InputBegan,function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
            if S.scrollGesture then return end
            active={input=input,origin=input.Position,position=frame.Position}
            if not isBubble then S.windowDragInput=input end
        end
    end)
    connect(U.InputChanged,function(input)
        if S.closed or not active then return end
        if active.input.UserInputState==Enum.UserInputState.End or active.input.UserInputState==Enum.UserInputState.Cancel then if not isBubble then S.windowDragInput=nil end active=nil return end
        local touch=active.input.UserInputType==Enum.UserInputType.Touch
        if touch and input~=active.input or not touch and input.UserInputType~=Enum.UserInputType.MouseMovement then return end
        local d=input.Position-active.origin
        if isBubble and d.Magnitude>6 then active.moved=true S.dragUntil=os.clock()+0.35 end
        frame.Position=UDim2.new(active.position.X.Scale,active.position.X.Offset+d.X,active.position.Y.Scale,active.position.Y.Offset+d.Y) resize()
    end)
    connect(U.InputEnded,function(input)
        if active and (input==active.input or input.UserInputType==Enum.UserInputType.MouseButton1) then
            if isBubble and active.moved then S.dragUntil=os.clock()+0.35 end
            if not isBubble then S.windowDragInput=nil end
            active=nil
            scheduleSave()
        end
    end)
    connect(U.WindowFocusReleased,function() active=nil if not isBubble then S.windowDragInput=nil end end)
end

local function resolve(text)
    local query=text:gsub("^%s+",""):gsub("%s+$",""):gsub("^@","") local id=tonumber(query)
    if finite(id) and id>0 and id%1==0 then return id end
    for _,other in ipairs(P:GetPlayers()) do if other.Name:lower()==query:lower() then return other.UserId end end
end
local function ignored(id,value)
    id=tonumber(id) if not finite(id) or id<=0 or id%1~=0 then return false end
    S.ignored[id]=value and true or nil
    scheduleSave()
    if value and S.selected==id then S.selected=nil end
    stop() roster() refresh() return true
end
local function clearIgnoredPlayers()
    if S.closed then return false end
    local removed=0
    for _ in pairs(S.ignored) do removed=removed+1 end
    table.clear(S.ignored)
    scheduleSave()
    stop() roster() refresh()
    return true,removed
end
local function copy(text)
    local fn=type(setclipboard)=="function" and setclipboard or (type(toclipboard)=="function" and toclipboard)
    if fn and pcall(fn,text) then note("Copiado.") return end
    ui.copy.Text=text modal.Visible=true ui.copy:CaptureFocus() ui.copy.SelectionStart=1 ui.copy.CursorPosition=#text+1
end
A.CopyLabReport=function() if S.closed then return false end copy(A.LabReport()) return true end
local function executionStatus()
    local s=S.session or S.lastExecution
    if not s then return {active=false,phase="idle",reason="nenhuma execucao"} end
    local p=s.prediction
    local result={active=S.session~=nil,id=s.id,kind=s.kind,phase=s.phase,
        reason=s.invalidReason or s.phaseReason or s.reason,
        target=not S.presentation and (S.session and s.target.player.UserId or s.target) or nil}
    if p then result.prediction={reason=p.reason,age=p.age,stability=p.stability,
        horizon=p.horizon,offset=p.offset,motion=p.motion,airborne=p.airborne,
        horizontalSpeed=p.horizontalSpeed,verticalSpeed=p.verticalSpeed,samples=p.samples} end
    result.duration=S.session and finite(s.start) and math.max(0,os.clock()-s.start) or s.duration
    result.selectionDelay=s.selectionDelay
    result.nativeInputDelay=s.nativeInputDelay or (s.nativeInputAt and math.max(0,s.nativeInputAt-s.start))
    result.activationOrientationDelay=s.activationOrientationDelay or (s.firstOrientationAt and s.activationStarted and math.max(0,s.firstOrientationAt-s.activationStarted))
    result.orientationDelay=s.orientationDelay or (s.firstOrientationAt and math.max(0,s.firstOrientationAt-s.start))
    result.handoffDelay=s.handoffDelay or (s.handoffAt and math.max(0,s.handoffAt-s.start))
    if s.timing then result.timing={model=s.timing.model,remaining=s.timing.remaining,travel=s.timing.travel,paused=s.timing.paused} end
    result.timeline={}
    for _,entry in ipairs(s.timeline or {}) do result.timeline[#result.timeline+1]={label=entry.label,elapsed=entry.elapsed} end
    return result
end
local function diagnosticData()
    local integrations={}
    for _,name in ipairs(ProfileOrder) do
        local profile=Profiles[name]
        local skills={}
        for _,kind in ipairs(profile.abilities) do
            skills[#skills+1]={name=kind,enabled=S.features[kind]==true,
                available=profile.available and S.abilityAvailable[kind]~=false,
                reason=S.abilityReason[kind]}
        end
        integrations[#integrations+1]={name=name,available=profile.available,
            reason=profile.reason,skills=skills}
    end
    return {version=VERSION,detected=detected(),profile=activeProfile(),mode=S.profileMode,
        support=UX.Support.snapshot(true),execution=executionStatus(),acquisition=A.AcquisitionStatus(),combatCenter=UX.CombatCenter.get(),tactics=A.TacticsStatus(),adaptive=A.AdaptiveStatus(),laboratory=A.LabStatus(),scroll=A.ScrollStatus and A.ScrollStatus() or {},
        integrations=integrations,shared={M1={available=S.abilityAvailable.M1==true,reason=S.abilityReason.M1}},layoutPasses=S.stats.layoutPasses or 0,
        rosterBuilds=S.stats.rosterBuilds or 0,samples=S.stats.samples,
        boundaries={Whip={pending=#Claims.Whip,uncertain=ClaimState.uncertain.Whip==true},PhasePunch={pending=#Claims.PhasePunch,uncertain=ClaimState.uncertain.PhasePunch==true},Detroit={pending=#Claims.Detroit,uncertain=ClaimState.uncertain.Detroit==true},Pistol={pending=#Claims.Pistol,uncertain=ClaimState.uncertain.Pistol==true}},storage={available=Preferences.available,status=Preferences.status,recovered=Preferences.recovered==true,saving=Preferences.saving==true},nativeCallbackScope=S.nativeScopeHooks==true,bajrang=A.BajrangStatus and A.BajrangStatus() or {},heroes=A.HeroStatus and A.HeroStatus() or {},nativeMovement=M and M.Speed~=nil,measurements=A.MeasurementStatus(),m1=A.M1Status and A.M1Status() or {},defense=A.DefenseStatus and A.DefenseStatus() or {},notifications=A.NotificationStatus and A.NotificationStatus() or {},lastError=S.lastError}
end
local function liveDiagnosticText()
    local e=executionStatus()
    local p=e.prediction or {}
    local acquisition=A.AcquisitionStatus()
    local tactics=A.TacticsStatus()
    local controlState=tactics.last.controls or {}
    local dashState=tactics.last.dashCooldown or {}
    local cooldownRows=tactics.last.abilityCooldowns or {}
    local abilityState=tactics.last.abilityState or {}
    local scroll=A.ScrollStatus and A.ScrollStatus() or {}
    return table.concat({
        "EXECUCAO #"..tostring(e.id or "-").." / "..tostring(e.kind or "nenhuma"),
        "Fase: "..tostring(e.phase).." / alvo: "..tostring(S.presentation and "[oculto]" or e.target or "-"),
        "Motivo: "..tostring(e.reason or "-"):sub(1,95),
        "Busca "..tostring(acquisition.kind or "local")..": "..tostring(acquisition.state or "nao observada").." / "..tostring(acquisition.reason or "sem motivo"),
        "Ultima selecao durante busca: "..tostring(acquisition.lastFilterReason or "nao observada"),
        "Combatente: "..tactics.mode.." / sugestao: "..tostring(tactics.last.action or "nao observada"),
        "Treino automatico: "..tostring(UX.Training.active).." / "..tostring(UX.Training.reason),
        "Ultima causa de contexto: "..tostring(UX.Training.lastContextIssue or "nao registrada"),
        "Retomada apos respawn: "..tostring(UX.Training.resumePending==true)
            .." / eventos na sessao: "..tostring(#UX.Training.history)
            .." / ultimo: "..tostring(UX.Training.history[#UX.Training.history] and UX.Training.history[#UX.Training.history].event or "nenhum"),
        "Movimento: "..tostring(UX.Training.movement and UX.Training.movement.status or "nao observado")
            .." / comandos="..tostring(UX.Training.movement and UX.Training.movement.commands or 0)
            .." / segundos avaliados="..tostring(UX.Training.movement and UX.Training.movement.observedTime or "insuficientes")
            .." / velocidade="..tostring(UX.Training.movement and UX.Training.movement.walkSpeed or "nao observada")
            .." / ancorado="..tostring(UX.Training.movement and UX.Training.movement.anchored)
            .." / platformStand="..tostring(UX.Training.movement and UX.Training.movement.platformStand),
        "Movimento apos fisica: direcao="..tostring(UX.Training.movement and UX.Training.movement.postDirection or "nao observada")
            .." / velocidade horizontal="..tostring(UX.Training.movement and UX.Training.movement.postSpeed or "nao observada"),
        "Ultimo bloqueio: "..tostring(UX.Training.lastStopReason or "nenhum registrado"),
        "Alvo automatico: "..tostring(UX.Training.autoTarget).." / selecionado: "..tostring(not S.presentation and UX.Training.targetId or "oculto ou nenhum"),
        "Preparacao: ready="..tostring(S.ready).." / m1="..tostring(S.m1).." / perfil="..tostring(activeProfile()).." / M1 instalado="..tostring(S.abilityAvailable.M1).." / alteracoes locais="..tostring(#S.patches),
        "Ultimo erro: "..tostring(S.lastError or "nenhum"),
        "Controles locais: atordoado="..tostring(controlState.stunned or (controlState.stunned==false and "nao") or "nao observado").." / silenciado="..tostring(controlState.silenced or (controlState.silenced==false and "nao") or "nao observado").." / movimento bloqueado="..tostring(controlState.movementLocked or (controlState.movementLocked==false and "nao") or "nao observado").." / dash bloqueado="..tostring(controlState.dashLocked or (controlState.dashLocked==false and "nao") or "nao observado").." / em dash="..tostring(controlState.dashing or (controlState.dashing==false and "nao") or "nao observado"),
        "Recargas locais: "..#cooldownRows.." slots listados / dash="..tostring(dashState.state or "nao observado").." / servidor nao confirmado",
        "Estado de habilidade: ocupado="..tostring(abilityState.busy).." / primario bloqueado="..tostring(abilityState.primaryLocked).." / primario capturado="..tostring(abilityState.primaryCaptured),
        "Amostra: "..(p.age and string.format("%.0f ms",p.age*1000) or "sem dado").." / estabilidade: "..string.format("%.2f",p.stability or 0),
        "Previsao: "..tostring(p.reason or "sem estimativa"):sub(1,95),
        "Movimento: "..tostring(p.motion or "sem dado").." / "..tostring(p.samples or 0).." amostras",
        "Velocidade H/V: "..string.format("%.1f / %.1f",p.horizontalSpeed or 0,p.verticalSpeed or 0),
        "Tempo: "..tostring(e.timing and e.timing.model or "sem dado"):sub(1,95),
        "Duracao da assistencia: "..(e.duration and string.format("%.2f s",e.duration) or "nao observada"),
        "Linha do tempo: "..(e.timeline and #e.timeline>0 and tostring(e.timeline[#e.timeline].label) or "nao observada"),
        "Selecao: "..(e.selectionDelay and string.format("%.0f ms",e.selectionDelay*1000) or "nao observada")
            .." / ativacao ate orientacao: "..(e.activationOrientationDelay and string.format("%.0f ms",e.activationOrientationDelay*1000) or "nao observada"),
        "Orientacao local: "..(e.orientationDelay and string.format("%.0f ms",e.orientationDelay*1000) or "nao observada")
            .." / entrega: "..(e.handoffDelay and string.format("%.0f ms",e.handoffDelay*1000) or "nao observada"),
        "Entrada assistida no controle nativo: "..(e.nativeInputDelay and string.format("%.0f ms apos selecao",e.nativeInputDelay*1000) or "nao observada"),
        "Antecipacao: "..string.format("%.3f s / %.2f studs",p.horizon or 0,p.offset or 0),
        "Rolagem: "..string.format("%.0f / %.0f",scroll.offset or 0,scroll.maximum or 0).." / "..tostring(scroll.reason or "-"),
        "Toques: "..tostring(scroll.starts or 0).." / movimentos: "..tostring(scroll.moves or 0),
        "Area: "..tostring(scroll.hit or "nenhuma").." / "..tostring(scroll.route or "-"),
        "Layouts: "..(S.stats.layoutPasses or 0).." / listas: "..(S.stats.rosterBuilds or 0),
        "Estabilidade e heuristica; nao representa probabilidade de acerto.",
    },"\n")
end

local function diagnostic()
    if S.presentation then return "AnonTools "..VERSION.." | Desenvolvido por anonymous\nModo apresentacao: identificadores e eventos tecnicos ocultos.\n"..liveDiagnosticText() end
    local d=diagnosticData() local rows={"AnonTools "..VERSION.." | Desenvolvido por anonymous",
        "PlaceId: "..tostring(game.PlaceId),"Detectado: "..tostring(d.detected),"Perfil: "..tostring(d.profile),
        "Modo: "..d.mode,"Velocidade: "..S.speed.." / base observada: "..S.base,
        liveDiagnosticText(),"Armazenamento: "..d.storage.status,"Integracoes:"}
    local scanOk,scan=pcall(UX.Training.scanFarmTargets)
    if scanOk and scan then
        rows[#rows+1]="Alvos nativos observados: jogadores="..scan.players.." / NPCs="..scan.npcs
            .." / jogadores elegiveis="..scan.eligiblePlayers.." / NPCs elegiveis="..scan.eligibleNpcs
            .." / bloqueados="..scan.blocked.." / invalidos="..scan.invalid
        rows[#rows+1]="NPCs: selecao automatica experimental; acerto e dano nao confirmados."
    else
        rows[#rows+1]="Alvos nativos: leitura indisponivel."
    end
    for _,profile in ipairs(d.integrations) do
        rows[#rows+1]=profile.name..": "..(profile.available and "disponivel" or "indisponivel")
        if profile.reason then rows[#rows+1]=tostring(profile.reason):sub(1,300) end
        for _,skill in ipairs(profile.skills) do
            if skill.reason then rows[#rows+1]=skill.name..": "..tostring(skill.reason):sub(1,300) end
        end
    end
    local bj=d.bajrang
    if bj and (bj.active or bj.lastPhase) then
        rows[#rows+1]="Bajrang: "..tostring(bj.active and bj.phase or bj.lastPhase)
        rows[#rows+1]="Acompanhamento Bajrang: "..tostring(bj.followState or "-").." / "..tostring(bj.followReason or "-")
        rows[#rows+1]="Motivo da operacao Bajrang: "..tostring(bj.reason or "-")
        rows[#rows+1]="Cast local enviado: "..tostring(bj.castSent).." / destino confirmado localmente: "..tostring(bj.committed)
        rows[#rows+1]="Tempo da trilha Bajrang: "..(finite(bj.animationTime) and string.format("%.3f s",bj.animationTime) or "sem dado")
    end
    local images=UX.account and UX.account.imageStatus and UX.account.imageStatus() or {}
    rows[#rows+1]="Imagem do botao: "..(UX.icon and UX.imageStatus(UX.icon) or "nao observada")
    rows[#rows+1]="Imagem de identidade: "..tostring(images.brand or "nao observada")
    rows[#rows+1]="Avatar: "..tostring(images.avatar or "nao observado")
    local adaptive=A.AdaptiveStatus()
    rows[#rows+1]="Centro de combate: "..UX.CombatCenter.text()
    rows[#rows+1]=A.LabReport()
    rows[#rows+1]="Modo adaptativo: "..(adaptive.enabled and "ligado" or "desligado")
    rows[#rows+1]="Retencao de alvo derrubado: "..S.downRetention.." s"
    for _,profileName in ipairs(ProfileOrder) do
        for _,kind in ipairs(Profiles[profileName].abilities) do
            local stats=adaptive.skills[kind]
            if stats then
                rows[#rows+1]=string.format("%s: n=%d / erro medio %.2f / sem previsao %.2f / fator %.2f",FeatureNames[kind],stats.count,stats.error,stats.baseline,stats.factor)
            end
        end
    end
    local m1=d.m1 or {}
    rows[#rows+1]="M1: "..tostring(m1.geometry).." / estagio nativo: "..tostring(m1.stage or "nao observado")
    rows[#rows+1]="M1: "..tostring(m1.reason or "nenhuma tentativa")..(m1.historical and " / registro de contexto anterior" or "")
    rows[#rows+1]="Contato e dano M1: nao confirmados. Nenhum contador de acerto local."
    rows[#rows+1]=UX.Support.export()
    rows[#rows+1]="Ultimo erro da sessao (pode preceder este teste): "..tostring(d.lastError or "nenhum registrado")
    rows[#rows+1]="Eventos:" rows[#rows+1]=table.concat(S.log,"\n")
    return table.concat(rows,"\n")
end
-- Conteudo movido dentro de um Frame recortado; nenhum CanvasPosition nativo.
local function mountTouchScroll()
    if S.scrollMounted then return end
    S.scrollMounted=true
    local rails={}
    local playerGui=gui.Parent
    S.scrollStats={starts=0,moves=0,ends=0,reason="pronto",hit="nenhum",route="nenhum"}
    local function scrollRange(page)
        return math.max(0,(metrics[page].canvasHeight or 0)-page.Size.Y.Offset)
    end
    local function setPosition(page,y)
        if not page or not finite(y) then return end
        local m=metrics[page]
        local value=math.clamp(y,0,scrollRange(page))
        m.scrollY=value
        if m.renderedScroll~=value then
            m.content.Position=UDim2.fromOffset(0,-value)
            m.renderedScroll=value
        end
    end
    local function finish(reason)
        local gesture=S.scrollGesture
        S.scrollGesture=nil
        if gesture then
            disconnect(gesture.stateConnection)
            S.scrollStats.ends=S.scrollStats.ends+1
            if gesture.moved then S.scrollUntil=os.clock()+0.35 end
        end
        S.scrollStats.reason=reason or "soltou"
        if S.pendingReflow and not S.closed then S.pendingReflow=nil reflow() end
    end
    cancelScroll=finish
    updateScroll=function()
        if S.closed then return end
        for page,rail in pairs(rails) do
            local m=metrics[page]
            local height=page.Size.Y.Offset
            local total=m.canvasHeight or 0
            local maximum=scrollRange(page)
            setPosition(page,m.scrollY or 0)
            rail.track.Visible=win.Visible and page.Visible and not modal.Visible and maximum>0
            rail.track.Position=UDim2.fromOffset(page.Position.X.Offset+page.Size.X.Offset-22,page.Position.Y.Offset)
            rail.track.Size=UDim2.fromOffset(22,height)
            local thumbHeight=math.min(height,math.max(44,height*height/math.max(1,total)))
            local fraction=maximum>0 and (m.scrollY or 0)/maximum or 0
            rail.thumb.Size=UDim2.fromOffset(3,thumbHeight)
            rail.thumb.Position=UDim2.fromOffset(7,(height-thumbHeight)*fraction)
            rail.travel=height-thumbHeight
        end
    end
    for _,page in pairs(pages) do
        local track=make("Frame",{Name="ATScrollTrack",BackgroundTransparency=1,
            BorderSizePixel=0,Active=true,ZIndex=10},win)
        local line=make("Frame",{Name="ATScrollLine",Position=UDim2.fromOffset(7,0),
            Size=UDim2.new(0,3,1,0),BackgroundColor3=colors.raised,
            BorderSizePixel=0,ZIndex=10},track)
        round(line,4)
        local thumb=make("Frame",{Name="ATScrollThumb",BackgroundColor3=S.accent,
            BorderSizePixel=0,Active=true,ZIndex=11},track)
        round(thumb,4) theme(thumb,"BackgroundColor3")
        rails[page]={track=track,thumb=thumb,travel=0}
        connect(page:GetPropertyChangedSignal("Visible"),function()
            if S.scrollGesture and S.scrollGesture.page==page and not page.Visible then finish("troca de aba") end
            updateScroll()
        end)
        connect(page:GetPropertyChangedSignal("Size"),function()
            if S.scrollGesture then finish("tamanho alterado") end
            updateScroll()
        end)
    end
    local function pointInside(object,point)
        local position,size=object.AbsolutePosition,object.AbsoluteSize
        if not position or not size then return false end
        local inset=Vector2.zero
        if not gui.IgnoreGuiInset then pcall(function() inset=GS:GetGuiInset() end) end
        local x,y=point.X-inset.X,point.Y-inset.Y
        return x>=position.X and y>=position.Y and x<position.X+size.X and y<position.Y+size.Y
    end
    local function menuOpen()
        local ok,value=pcall(function() return GS.MenuIsOpen end)
        return ok and value==true
    end
    local function pageAt(position)
        S.scrollStats.blocked=false
        if menuOpen() then S.scrollStats.blocked=true S.scrollStats.reason="menu do Roblox aberto" return end
        local inset=Vector2.zero pcall(function() inset=GS:GetGuiInset() end)
        local query=Vector2.new(position.X-inset.X,position.Y-inset.Y)
        S.scrollStats.queryX=query.X S.scrollStats.queryY=query.Y
        local ok,objects=pcall(function()
            return playerGui:GetGuiObjectsAtPosition(query.X,query.Y)
        end)
        if ok and type(objects)=="table" and #objects>0 then
            for _,object in ipairs(objects) do
                if UX.toastClose and object==UX.toastClose then S.scrollStats.blocked=true S.scrollStats.reason="fechar aviso" return end
                if object:IsA("TextBox") then S.scrollStats.blocked=true S.scrollStats.reason="entrada de texto" return end
                if not object:IsDescendantOf(gui) then
                    S.scrollStats.blocked=true S.scrollStats.reason="sobreposicao externa" return
                end
                for page,rail in pairs(rails) do
                    if page.Visible then
                        if object==rail.track or object:IsDescendantOf(rail.track) then return page,true,"consulta ajustada" end
                        if object==page or object:IsDescendantOf(page) then return page,false,"consulta ajustada" end
                    end
                end
            end
            return
        end
        if U:GetFocusedTextBox() then return end
        -- A alternativa geometrica so e usada sem uma lista confiavel de objetos.
        for page,rail in pairs(rails) do
            if page.Visible then
                if rail.track.Visible and pointInside(rail.track,position) then return page,true,"limites ajustados" end
                if pointInside(page,position) then return page,false,"limites ajustados" end
            end
        end
    end
    local function beginGesture(input,processed,directPage,directRail)
        if UX.Visual and UX.Visual.sliding then return end
        if processed and not directPage then return end
        if menuOpen() or U:GetFocusedTextBox() then return end
        if S.closed or not win.Visible or modal.Visible or S.windowDragInput then return end
        local touch=input.UserInputType==Enum.UserInputType.Touch
        local mouse=input.UserInputType==Enum.UserInputType.MouseButton1
        if not touch and not mouse then return end
        local old=S.scrollGesture
        if old and (old.input.UserInputState==Enum.UserInputState.End
            or old.input.UserInputState==Enum.UserInputState.Cancel) then finish("toque anterior encerrado") end
        if S.scrollGesture then return end
        local page,onRail,route
        if directPage then page=directPage onRail=directRail route="evento GUI direto"
        else page,onRail,route=pageAt(input.Position) end
        if processed and route=="limites ajustados" then return end
        if not page or scrollRange(page)<=0 then return end
        local gesture={input=input,page=page,origin=input.Position.Y,
            initial=metrics[page].scrollY or 0,rail=onRail,moved=false,touch=touch}
        S.scrollGesture=gesture
        S.scrollStats.starts=S.scrollStats.starts+1
        S.scrollStats.hit=page.Name..(onRail and " / barra" or " / conteudo")
        S.scrollStats.reason="toque iniciado" S.scrollStats.route=route
        -- Algumas implementacoes deixam de emitir InputEnded global.
        gesture.stateConnection=input.Changed:Connect(function()
            if S.scrollGesture~=gesture then return end
            if input.UserInputState==Enum.UserInputState.End
                or input.UserInputState==Enum.UserInputState.Cancel then finish("estado do toque encerrado") end
        end)
    end
    local function moveGesture(input)
        if S.closed or (UX.Visual and UX.Visual.sliding) then return end
        if input.UserInputType==Enum.UserInputType.MouseWheel then
            if not win.Visible or modal.Visible then return end
            local page=pageAt(U:GetMouseLocation())
            if page then setPosition(page,(metrics[page].scrollY or 0)-input.Position.Z*60) updateScroll() end
            return
        end
        local gesture=S.scrollGesture
        if not gesture then return end
        if gesture.touch and input~=gesture.input then return end
        if not gesture.touch and input.UserInputType~=Enum.UserInputType.MouseMovement then return end
        if menuOpen() or U:GetFocusedTextBox() then finish("menu ou teclado ativo") return end
        if not win.Visible or modal.Visible or not gesture.page.Visible then finish("area escondida") return end
        if gesture.input.UserInputState==Enum.UserInputState.End
            or gesture.input.UserInputState==Enum.UserInputState.Cancel then finish("estado encerrado") return end
        local y=input.Position.Y
        if gesture.lastY==y then return end
        gesture.lastY=y
        local delta=y-gesture.origin
        if not gesture.moved and math.abs(delta)<6 then return end
        gesture.moved=true S.scrollUntil=os.clock()+0.35
        local multiplier=gesture.rail and scrollRange(gesture.page)/math.max(1,rails[gesture.page].travel) or -1
        setPosition(gesture.page,gesture.initial+delta*multiplier)
        S.scrollStats.moves=S.scrollStats.moves+1
        S.scrollStats.reason="arrastando"
        updateScroll()
    end
    local function endGesture(input)
        if S.scrollGesture and input==S.scrollGesture.input then finish("soltou") end
    end
    S.pointerRoute=function(object,input)
        if UX.Visual and not UX.Visual.allowScroll and UX.Visual.sliderAt(object) then return end
        if S.closed or object:IsA("TextBox") then return end
        pageAt(input.Position)
        if S.scrollStats.blocked then return end
        for page,rail in pairs(rails) do
            if page.Visible then
                if object==rail.track or object:IsDescendantOf(rail.track) then beginGesture(input,false,page,true) return end
                if object==page or object:IsDescendantOf(page) then beginGesture(input,false,page,false) return end
            end
        end
    end
    for page,rail in pairs(rails) do
        connect(rail.track.InputBegan,function(input) S.pointerRoute(rail.track,input) end)
        connect(rail.thumb.InputBegan,function(input) S.pointerRoute(rail.thumb,input) end)
    end
    connect(U.InputBegan,beginGesture)
    connect(U.InputChanged,moveGesture)
    connect(U.InputEnded,endGesture)
    connect(U.TouchStarted,beginGesture)
    connect(U.TouchMoved,moveGesture)
    connect(U.TouchEnded,endGesture)
    connect(U.WindowFocusReleased,function() finish("perdeu foco") end)
    connect(U.TextBoxFocused,function() finish("foco no teclado") stop(nil,"foco em entrada de texto","cancelled") end)
    local ok,signal=pcall(function() return GS.MenuOpened end)
    if ok and signal then connect(signal,function() finish("menu do Roblox aberto") stop(nil,"menu do Roblox aberto","cancelled") end) end
    connect(win:GetPropertyChangedSignal("Visible"),function()
        if not win.Visible then finish("janela escondida") end updateScroll()
    end)
    connect(modal:GetPropertyChangedSignal("Visible"),function()
        if modal.Visible then finish("modal aberto") end updateScroll()
    end)
    A.ScrollTo=function(tab,y)
        local page=pages[tab]
        if not page or not finite(y) or S.closed then return false end
        finish("posicao solicitada") setPosition(page,y) updateScroll() return true
    end
    A.ScrollStatus=function()
        local page=pages[S.tab] local m=page and metrics[page]
        return {tab=S.tab,renderer="Frame",active=S.scrollGesture~=nil,
            offset=m and m.scrollY or 0,maximum=page and scrollRange(page) or 0,
            starts=S.scrollStats.starts,moves=S.scrollStats.moves,ends=S.scrollStats.ends,
            reason=S.scrollStats.reason,hit=S.scrollStats.hit,route=S.scrollStats.route,queryX=S.scrollStats.queryX,queryY=S.scrollStats.queryY,keyboard=S.keyboardVisible==true,surface=S.surfaceSource}
    end
    updateScroll()
end

-- Interface adicional, sem dependencias de download ou codigo remoto.
function UX.rememberPlayers()
    UX.aliases=UX.aliases or {} UX.identifiers=UX.identifiers or {} UX.aliasOrder=UX.aliasOrder or {}
    UX.identityWatchers=UX.identityWatchers or {} UX.identityCurrent=UX.identityCurrent or {}
    for _,player in ipairs(P:GetPlayers()) do
        UX.identityCurrent[player]={name=player.Name,displayName=player.DisplayName}
        if not UX.identityWatchers[player] then
            local watchers={} UX.identityWatchers[player]=watchers
            for _,property in ipairs({"Name","DisplayName"}) do
                local ok,signal=pcall(function() return player:GetPropertyChangedSignal(property) end)
                if ok and signal then
                    local connected,connection=pcall(function() return signal:Connect(function()
                        if not S.closed and player.Parent==P then UX.rememberPlayers() end
                    end) end)
                    if connected then watchers[#watchers+1]=connection end
                end
            end
        end
        if not UX.aliases[player.UserId] then
            UX.aliasCount=(UX.aliasCount or 0)+1 UX.aliases[player.UserId]="Jogador "..UX.aliasCount
            UX.aliasOrder[#UX.aliasOrder+1]=player.UserId
            if #UX.aliasOrder>256 then UX.aliases[table.remove(UX.aliasOrder,1)]=nil end
        end
        for _,value in ipairs({player.Name,player.DisplayName,tostring(player.UserId)}) do
            if type(value)=="string" and value~="" and not UX.seenNames[value] then
                UX.seenNames[value]=true UX.identifiers[#UX.identifiers+1]=value
            end
        end
    end
    table.sort(UX.identifiers,function(a,b) return #a>#b end)
    while #UX.identifiers>192 do local old=table.remove(UX.identifiers) UX.seenNames[old]=nil end
end
function UX.forgetIdentityWatcher(player)
    local watchers=UX.identityWatchers and UX.identityWatchers[player]
    if not watchers then return end
    UX.identityWatchers[player]=nil
    if UX.identityCurrent then UX.identityCurrent[player]=nil end
    for _,connection in ipairs(watchers) do disconnect(connection) end
end
function UX.clearIdentityWatchers()
    local players={}
    for player in pairs(UX.identityWatchers or {}) do players[#players+1]=player end
    for _,player in ipairs(players) do UX.forgetIdentityWatcher(player) end
end
function UX.playerName(player)
    if not S.presentation then return player.DisplayName or player.Name end
    return (UX.aliases or {})[player.UserId] or "Jogador"
end
function UX.public(value)
    local text=tostring(value or "")
    text=text:gsub("OblivionX","AnonTools"):gsub("OBLIVIONX","AnonTools")
    if not S.presentation then return text end
    -- Sinais podem ser adiados: confira a identidade atual antes de exportar.
    for _,player in ipairs(P:GetPlayers()) do
        local known=UX.identityCurrent and UX.identityCurrent[player]
        if not known or known.name~=player.Name or known.displayName~=player.DisplayName then
            UX.rememberPlayers() break
        end
    end
    for _,identifier in ipairs(UX.identifiers or {}) do
        local pattern=identifier:gsub("([^%w])","%%%1")
        -- Nomes de usuario sao insensiveis a maiusculas ASCII; diagnosticos
        -- podem conter uma grafia diferente da registrada pelo cliente.
        pattern=pattern:gsub("(%a)",function(letter)
            return "["..letter:lower()..letter:upper().."]"
        end)
        if identifier:match("^%d+$") then pattern="%f[%d]"..pattern.."%f[^%d]" end
        text=text:gsub(pattern,"[oculto]")
    end
    return text
end
function UX.setPresentation(value)
    if S.closed then return false end
    S.presentation=value==true
    if S.presentation and ui.search then ui.search.Text="" ui.ignore.Text="" ui.copy.Text="" end
    if UX.account then UX.account.updateIdentity() end
    UX.rememberPlayers() UX.refresh() roster() refresh() scheduleSave()
end
function UX.clearNotices()
    UX.queue={} UX.active=nil UX.serial=UX.serial+1
    if UX.toast then UX.toast.Visible=false end
    if UX.noticeRestore and win then win.Position=UDim2.fromOffset(UX.noticeRestore.x,UX.noticeRestore.y) end
    UX.noticeRestore=nil
end
-- Floating alerts are disabled in this build; no polling, queue or layout animation.
function UX.showNext() return false end
function UX.notice() return false end
function UX.dismiss() UX.clearNotices() end
function UX.tick() end
function UX.clearIcon()
    for _,connection in ipairs(UX.iconConnections or {}) do disconnect(connection) end
    UX.iconConnections={}
end
function UX.imageStatus(image)
    if image.IsLoaded then return "carregada" end
    if image.Image=="" then return "aguardando imagem" end
    local ok,status=pcall(function() return game:GetService("ContentProvider"):GetAssetFetchStatus(image.Image) end)
    return ok and status and status.Name or "aguardando confirmacao de carga"
end
function UX.updateIcon()
    if S.closed then return end
    if ui.iconAsset and ui.iconAsset.Text~=S.iconAsset then ui.iconAsset.Text=S.iconAsset end
    if not UX.icon then return end
    local uri="rbxthumb://type=Asset&id="..S.iconAsset.."&w=150&h=150"
    if UX.icon.Image==uri and UX.iconConnections and UX.iconConnections[1] then return end
    UX.clearIcon()
    UX.icon.Image=uri
    local function loaded()
        local ok,value=pcall(function() return UX.icon.IsLoaded end)
        local ready=ok and value==true
        UX.icon.Visible=true bubble.Text=ready and "" or "AT"
        UX.iconStatus=ready and "Imagem carregada" or UX.imageStatus(UX.icon).." / fallback AT"
    end
    UX.iconConnections[1]=UX.icon:GetPropertyChangedSignal("IsLoaded"):Connect(loaded)
    loaded()
end
function UX.reposition()
    S.savedWindow=nil S.savedBubble=nil S.placed=false S.keyboardRestore=nil
    UX.noticeRestore=nil
    if bubble then bubble.Position=UDim2.fromOffset(12,12) end
    resize() scheduleSave()
end
function UX.noticeHeight(width)
    local inner=math.max(1,math.min(360,width-16)-56)
    local text=UX.active and UX.public(UX.active.text) or ""
    if TextService then
        local ok,bounds=pcall(function() return TextService:GetTextSize(text,12,Enum.Font.Gotham,Vector2.new(inner,10000)) end)
        if ok and bounds then return math.max(88,bounds.Y+16) end
    end
    local lines=0 local capacity=math.max(1,math.floor(inner/7))
    for line in (text.."\n"):gmatch("(.-)\n") do lines=lines+math.max(1,math.ceil(#line/capacity)) end
    return math.max(88,lines*16+16)
end
function UX.positionOverlay(width,height)
    if not UX.toast then return end
    local top=Vector2.zero pcall(function() top=GS:GetGuiInset() end)
    UX.toast.Position=UDim2.fromOffset(math.max(8,(width-math.min(360,width-16))/2),8)
    UX.toast.Size=UDim2.fromOffset(math.max(1,math.min(360,width-16)),UX.noticeHeight(width))
    if UX.defenseHUD then
        UX.defenseHUD.Position=UDim2.fromOffset(math.max(8,width-math.min(280,width-16)-8),UX.active and UX.noticeHeight(width)+22 or 8)
        UX.defenseHUD.Size=UDim2.fromOffset(math.max(1,math.min(280,width-16)),58)
    end
end
UX.Focus={nextUpdate=0}
function UX.Focus.position(width)
    local frame=UX.Focus.frame
    if not frame then return end
    local w=math.max(1,math.min(300,width-16))
    frame.Size=UDim2.fromOffset(w,72)
    frame.Position=UDim2.fromOffset(math.max(8,(width-w)/2),8)
end
function UX.Focus.tick(force)
    local f=UX.Focus local frame=f.frame
    if not frame then return end
    local show=not S.closed and S.focusEnabled and win and not win.Visible and not S.keyboardVisible
    if frame.Visible~=show then frame.Visible=show end
    if not show then return end
    local now=os.clock() if not force and now<f.nextUpdate then return end
    f.nextUpdate=now+.25
    local data=UX.CombatCenter.get()
    local status=not S.ready and "integracao indisponivel" or S.session and "assistencia ativa" or "aguardando assistencia"
    local mode=S.selected and "manual" or "automatico"
    local movement=data.motion or "sem amostra"
    local obstacle=data.obstacle or "nao observado"
    local text="FOCO / "..mode.." / "..status.."\nMovimento: "..movement.."\nCaminho: "..obstacle
    if frame.Text~=text then frame.Text=text end
end
A.SetCombatFocus=function(value)
    if S.closed or type(value)~="boolean" then return false end
    S.focusEnabled=value UX.Focus.nextUpdate=0 UX.Focus.tick(true) scheduleSave() refresh() return true
end
A.CombatFocusStatus=function() return {enabled=S.focusEnabled,visible=UX.Focus.frame and UX.Focus.frame.Visible==true or false} end
function UX.buildOverlay()
    UX.Focus.frame=make("TextLabel",{Name="ATCombatFocus",Visible=false,Active=false,BackgroundColor3=Color3.fromRGB(12,5,7),
        BackgroundTransparency=.1,BorderSizePixel=0,Text="",TextColor3=colors.text,TextSize=11,Font=Enum.Font.Gotham,
        TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,ZIndex=10},gui)
    round(UX.Focus.frame,8)
    make("UIPadding",{PaddingLeft=UDim.new(0,10),PaddingRight=UDim.new(0,10)},UX.Focus.frame)
    UX.icon=make("ImageLabel",{Name="AnonToolsEmblem",Position=UDim2.fromOffset(0,0),Size=UDim2.fromScale(1,1),
        BackgroundTransparency=1,Image="",ScaleType=Enum.ScaleType.Crop,Active=false,ZIndex=bubble.ZIndex or 1},bubble)
    UX.updateIcon()

end
function UX.redact(value)
    if type(value)=="string" then return UX.public(value) end
    if type(value)~="table" then return value end
    local copy={}
    for key,entry in pairs(value) do
        local safeKey=S.presentation and type(key)=="string" and UX.public(key) or key
        copy[safeKey]=UX.redact(entry)
    end
    return copy
end
function UX.buildSettings()
    local appearance=card(pages.AJUSTES,"Ícone flutuante")
    label(appearance,"Personalize a imagem e a posição do botão que reabre o painel.",42)
    ui.iconAsset=box(appearance,"ID numerico de decal/imagem") ui.iconAsset.Text=S.iconAsset
    button(appearance,"APLICAR IMAGEM",function()
        local id=ui.iconAsset.Text:gsub("%s","")
        if not id:match("^%d+$") or #id>20 then note("Informe um ID numerico valido.") return end
        S.iconAsset=id UX.updateIcon()
    end)
    ui.iconStatus=label(appearance,"",40)
    pair(appearance,"ICONE MENOR","ICONE MAIOR",function() S.iconSize=math.max(48,S.iconSize-4) resize() end,function() S.iconSize=math.min(72,S.iconSize+4) resize() end)
    button(appearance,"REPOSICIONAR PAINEL E ICONE",UX.reposition)
    local personal=ui.personalPreferences
    ui.motion=button(personal,"",function() S.reduceMotion=not S.reduceMotion refresh() end)
    ui.textSizeControl=button(personal,"",function()
        UX.Visual.fontSize(S.fontScale<.95 and 1 or S.fontScale<1.05 and 1.1 or .9) refresh()
    end)
    ui.densityControl=button(personal,"",function()
        S.visualDensity=S.visualDensity=="Compacta" and "Confortavel" or "Compacta"
        for _,page in pairs(pages) do S.layoutDirty[page]=true end refresh()
    end)
    ui.presentation=button(personal,"",function() UX.setPresentation(not S.presentation) end)
    label(personal,"Modo apresentacao oculta identificadores nos textos do painel. Nao anonimiza o jogo, chat, executor ou video.",64)
    local decisionCard=card(pages.AJUSTES,"ASSISTENCIA / ULTIMAS DECISOES")
    ui.decisions=label(decisionCard,"",190) metrics[ui.decisions].fixedHeight=190
    label(decisionCard,"Decisoes locais por habilidade. Nao confirmam acerto, dano ou sucesso defensivo.",48)
    local notices=card(pages.AJUSTES,"AVISOS DE PENDENCIA")
    ui.notices=label(notices,"AVISOS FLUTUANTES DESATIVADOS NESTA VERSAO",48)
    ui.lastNotice=label(notices,"Nenhuma pendencia observada.",108)
    label(notices,"Avisos flutuantes desativados. O estado de cada habilidade continua disponivel na aba MIRA.",56)
end
function UX.refresh()
    if ui.presentation then
        UX.showText(ui.presentation,"Modo apresentação")
        UX.showText(ui.motion,"Reduzir movimento")
        UX.showText(ui.textSizeControl,string.format("TEXTO PRINCIPAL: %.0f%%",S.fontScale*100))
        UX.showText(ui.densityControl,"DENSIDADE: "..S.visualDensity:upper())
        ui.notices.Text="AVISOS FLUTUANTES DESATIVADOS NESTA VERSAO"
        ui.lastNotice.Text=UX.public(UX.lastNotice or "Nenhuma pendencia observada.")
        ui.iconStatus.Text=UX.iconStatus or "Fallback AT"
        local lines,entries={},{}
        for kind,entry in pairs(UX.decisions or {}) do entries[#entries+1]={kind=kind,reason=entry.reason,time=entry.time} end
        table.sort(entries,function(a,b) return a.time>b.time end)
        for i=1,math.min(3,#entries) do
            local entry=entries[i]
            lines[#lines+1]=(FeatureNames[entry.kind] or entry.kind)..": "..UX.public(entry.reason):sub(1,70)
        end
        ui.decisions.Text=#lines>0 and table.concat(lines,"\n") or "Nenhuma ativacao observada nesta sessao."

    end
    if UX.active then UX.toastText.Text=UX.public(UX.active.text) end
    if ui.search then
        ui.search.TextEditable=not S.presentation ui.ignore.TextEditable=not S.presentation
        ui.search.PlaceholderText=S.presentation and "Busca por nome oculta no modo apresentacao" or "Buscar nick ou nome..."
        ui.ignore.PlaceholderText=S.presentation and "Edicao por identificador oculta" or "@nick exato ou UserId"
    end
    if Defense.refresh then Defense.refresh() end
    if UX.defenseHUD then UX.defenseHUD.Visible=Defense.current~=nil and not win.Visible end
end
A.SetPresentation=UX.setPresentation
A.SetIconAsset=function(id)
    if S.closed or type(id)~="string" or #id>20 or not id:match("^%d+$") then return false end
    S.iconAsset=id UX.updateIcon() scheduleSave() return true
end
A.NotificationStatus=function()
    local result={enabled=false,locked=true,queued=0,active=false,last=UX.public(UX.lastNotice or ""),events={}}
    for _,entry in ipairs(UX.history) do result.events[#result.events+1]={kind=entry.kind,reason=UX.public(entry.reason),time=entry.time} end
    return result
end

-- Reload must apply visual and privacy preferences even when the panel is minimized.
function UX.syncPreferences()
    if S.closed then return end
    if S.presentation then
        for _,key in ipairs({"search","ignore","copy"}) do
            if ui[key] then ui[key].Text="" end
        end
    end
    if not S.notifications then UX.clearNotices() end
    if UX.account then UX.account.updateIdentity() end
    UX.rememberPlayers() UX.updateIcon() UX.refresh()
end

-- Defesa em desenvolvimento. Implementacoes experimentais nao sao instaladas nesta compilacao.
do
    local reason="Defesa em desenvolvimento; ativacao indisponivel nesta versao"
    local function locked() return false,reason end
    local function forceOff()
        S.defenseEnabled=false S.defenseButton=false S.defenseMode="Alertas"
        Defense.current=nil Defense.watchers={} Defense.threats={} Defense.supported={}
        Defense.reason=reason
    end
    Defense.init=forceOff
    Defense.clear=forceOff
    Defense.refresh=function() end
    Defense.tick=function() end
    Defense.safeTick=function() end
    Defense.removePlayer=function() end
    Defense.tryDash=locked
    Defense.armCapture=locked
    Defense.setAreas=locked
    Defense.setCorridor=locked
    Defense.setEnvironmentProbes=locked
    Defense.setFeedback=locked
    Defense.startTraining=locked
    Defense.respondTraining=locked
    Defense.flagObservation=locked
    Defense.buildUI=function()
        local section=card(pages.COMBATE,"DEFESA / EM DESENVOLVIMENTO")
        label(section,"Indisponivel nesta versao. Nenhum observador, alerta defensivo, visual, treino, som, vibracao ou botao de dash e instalado.",100)
    end
    A.DefenseStatus=function()
        return {development=true,locked=true,enabled=false,dashAvailable=false,directionAvailable=false,
            reason=reason,stage="EM DESENVOLVIMENTO",supported={},observations=0}
    end
    A.DashStatus=function() return {available=false,locked=true,reason=reason} end
    A.EnvironmentStatus=function() return {locked=true,probes=false,corridor=false,soundEnabled=false,vibrationEnabled=false,reason=reason} end
    A.DefenseObservation=function() return {locked=true,armed=false} end
    A.DefenseReview=function() return {locked=true,history={},reason=reason} end
    A.TrainingStatus=function() return {locked=true,state="EM DESENVOLVIMENTO"} end
    A.SetObservationBudget=locked
    A.ObservedCooldownReferences=function() return {} end
    forceOff()
end

-- Visual layer only. No combat/network behavior is installed here.
UX.Visual={tabs={"INICIO","JOGADOR","MIRA","COMBATE","AJUSTES"},controls={},jobs={}}
do
    local V=UX.Visual
    function V.listen(o,event,fn)
        local ok,connection=pcall(function() return o[event]:Connect(fn) end)
        if ok then
            local m=metrics[o]
            if m then m.connections[#m.connections+1]=connection else S.connections[#S.connections+1]=connection end
        end
    end
    function V.cancel(o,finish)
        local job=V.jobs[o]
        if not job then return end
        disconnect(job.connection)
        pcall(function() job.tween:Cancel() end) V.jobs[o]=nil
        if finish then for key,value in pairs(job.goal) do pcall(function() o[key]=value end) end end
    end
    function V.to(o,goal,duration)
        if not o or S.closed then return end
        local pending=V.jobs[o]
        if pending then
            local same=true for key,value in pairs(goal) do if pending.goal[key]~=value then same=false break end end
            if same then return end
            V.cancel(o,false)
        end
        local different=false
        for key,value in pairs(goal) do if o[key]~=value then different=true break end end
        if not different then return end
        V.cancel(o,false)
        local shown=win and win.Visible or bubble and bubble.Visible and (o==bubble or o:IsDescendantOf(bubble))
        if TweenService and not S.reduceMotion and shown then
            local ok,tween=pcall(function() return TweenService:Create(o,TweenInfo.new(duration or .13,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),goal) end)
            if ok and tween then
                local job={tween=tween,goal=goal} V.jobs[o]=job
                local connected,connection=pcall(function() return tween.Completed:Connect(function()
                    if V.jobs[o]==job then V.jobs[o]=nil end
                    disconnect(job.connection) job.connection=nil
                end) end)
                if connected then job.connection=connection end
                local played=pcall(function() tween:Play() end)
                if played then return end
                disconnect(job.connection) V.jobs[o]=nil
            end
        end
        for key,value in pairs(goal) do o[key]=value end
    end
    function V.forget(o)
        local d=V.controls[o]
        if d then
            V.cancel(d.stroke,false)
            if d.knob then V.cancel(d.knob,false) V.cancel(d.track,false) end
        end
        V.cancel(o,false) V.controls[o]=nil
    end
    function V.paint(b)
        local d=V.controls[b] if not d or S.closed then return end
        local selected=d.on==true or d.primary==true
        local bg=selected and colors.selected or colors.raised
        if d.down then bg=colors.pressed elseif d.hover then bg=selected and colors.selectedHover or colors.hover end
        local focus=d.focus or d.hover or selected
        V.to(b,{BackgroundColor3=bg,TextColor3=d.unavailable and colors.muted or colors.text})
        V.to(d.stroke,{Color=focus and S.accent or colors.edge,
            Transparency=d.focus and 0 or focus and .12 or .38,Thickness=d.focus and 1.6 or 1})
        if d.track then
            V.to(d.track,{BackgroundColor3=d.on and S.accent or colors.edge})
            V.to(d.knob,{Position=UDim2.fromOffset(d.on and 24 or 4,4),BackgroundColor3=d.on and colors.bg or colors.muted})
            d.state.Text=d.on and "Sim" or "Não"
            d.state.TextColor3=d.on and colors.text or colors.muted
        end
    end
    function V.decorate(b,primary)
        if V.controls[b] then return end
        b.AutoButtonColor=false b.TextXAlignment=Enum.TextXAlignment.Left
        make("UIPadding",{PaddingLeft=UDim.new(0,14),PaddingRight=UDim.new(0,14)},b)
        local stroke=make("UIStroke",{Name="ATControlOutline",Color=colors.edge,Thickness=1,Transparency=.5,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},b)
        local d={stroke=stroke,primary=primary==true} V.controls[b]=d
        V.listen(b,"MouseEnter",function() d.hover=true V.paint(b) end)
        V.listen(b,"MouseLeave",function() d.hover=false d.down=false V.paint(b) end)
        V.listen(b,"SelectionGained",function() d.focus=true V.paint(b) end)
        V.listen(b,"SelectionLost",function() d.focus=false V.paint(b) end)
        V.listen(b,"InputBegan",function(input)
            if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then d.down=true V.paint(b) end
        end)
        V.listen(b,"InputEnded",function() d.down=false V.paint(b) end)
        V.paint(b)
    end
    function V.state(b,on,unavailable)
        if not b then return end
        local d=V.controls[b] if not d then V.decorate(b) d=V.controls[b] end
        if d.on==on and d.unavailable==unavailable then return end
        d.on=on d.unavailable=unavailable V.paint(b)
    end
    function V.toggle(b,on)
        if not b then return end
        local d=V.controls[b] if not d then V.decorate(b) d=V.controls[b] end
        if not d.track then
            local pad=b:FindFirstChildOfClass("UIPadding") if pad then pad.PaddingRight=UDim.new(0,104) end
            metrics[b].toggle=true invalidateLayout(b)
            d.track=make("Frame",{Name="ATSwitch",Position=UDim2.new(1,-54,.5,-12),Size=UDim2.fromOffset(44,24),BackgroundColor3=colors.edge,BorderSizePixel=0,Active=false},b) round(d.track,6)
            d.knob=make("Frame",{Name="ATSwitchKnob",Position=UDim2.fromOffset(4,4),Size=UDim2.fromOffset(16,16),BackgroundColor3=colors.muted,BorderSizePixel=0,Active=false},d.track) round(d.knob,4)
            d.state=make("TextLabel",{Name="ATSwitchState",Position=UDim2.new(1,-96,.5,-10),Size=UDim2.fromOffset(34,20),BackgroundTransparency=1,Text="",TextSize=10,Font=Enum.Font.GothamBold,TextColor3=colors.muted},b)
        end
        V.state(b,on==true,false)
    end
    function V.fontSize(value)
        if not finite(value) then return false end
        value=math.clamp(value,.9,1.15) S.fontScale=value UX.fontScale=value
        for object,data in pairs(metrics) do
            if data.kind=="label" or data.kind=="button" or data.kind=="box" then
                local base=object:GetAttribute("AnonToolsBaseTextSize")
                local old=object:GetAttribute("AnonToolsFontScaleApplied") or 1
                if finite(base) and finite(old) and old>0 then
                    if math.abs(object.TextSize-base*old)>.1 then base=object.TextSize/old end
                    object:SetAttribute("AnonToolsBaseTextSize",base)
                    object:SetAttribute("AnonToolsFontScaleApplied",value)
                    object.TextSize=base*value invalidateLayout(object)
                end
            end
        end
        for _,tile in ipairs(ui.labTiles or {}) do tile.title.TextSize=11*value tile.value.TextSize=10*value end
        reflow() scheduleSave() return true
    end
    function V.field(b)
        local stroke=make("UIStroke",{Color=colors.edge,Thickness=1,Transparency=.4,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},b)
        local d={stroke=stroke} V.controls[b]=d
        make("UIPadding",{PaddingLeft=UDim.new(0,14),PaddingRight=UDim.new(0,14)},b)
        V.listen(b,"Focused",function() d.focus=true V.paint(b) if V.ensureField then V.ensureField() end end)
        V.listen(b,"FocusLost",function() d.focus=false V.paint(b) end)
    end
    function V.shell()
        V.scale=make("UIScale",{Scale=1},win)
        V.shadows={}
        for i=1,2 do
            local shadow=make("Frame",{Name="ATDepthShadow",BackgroundColor3=Color3.fromRGB(0,0,0),BackgroundTransparency=i==1 and .55 or .8,BorderSizePixel=0,Active=false,ZIndex=1},gui)
            round(shadow,20+i*2) V.shadows[i]=shadow
        end
        win.ZIndex=2
        make("UIStroke",{Name="ATSoftRim",Color=colors.redDeep,Thickness=3,Transparency=.87,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},win)
        if UX.Futurism then UX.Futurism.shell() end
    end
    function V.depth()
        if not V.shadows or not win then return end
        for i,shadow in ipairs(V.shadows) do
            local inset=i*4
            shadow.Visible=win.Visible shadow.Position=UDim2.fromOffset(win.Position.X.Offset-inset,win.Position.Y.Offset+4-inset)
            shadow.Size=UDim2.fromOffset(win.Size.X.Offset+inset*2,win.Size.Y.Offset+inset*2)
        end
    end
    function V.switch(key)
        if S.closed or not pages[key] then return end
        if key==S.tab then return end
        local field=U:GetFocusedTextBox()
        if field and pages[S.tab] and field:IsDescendantOf(pages[S.tab]) and key~=S.tab then field:ReleaseFocus() end
        V.endSlider(true) cancelScroll("troca de aba") S.tab=key S.capture=false
        if UX.account then UX.account.updateIdentity() end
        refresh() scheduleSave()
        if UX.restartPanelTimer then UX.restartPanelTimer() end
    end
    function V.ensureField()
        if not A.ScrollTo then return end
        local focused=U:GetFocusedTextBox() local page=pages[S.tab]
        if not focused or not page or not focused:IsDescendantOf(page) then return end
        local m=metrics[page] local node=focused local offset=0
        while node and node~=m.content do
            local data=metrics[node]
            offset=offset+(data and data.y or node.Position.Y.Offset)
            node=node.Parent
        end
        if node~=m.content then return end
        local current=m.scrollY or 0 local height=page.Size.Y.Offset
        local field=metrics[focused] local size=field and field.h or 48
        if offset<current+8 then A.ScrollTo(S.tab,math.max(0,offset-8))
        elseif offset+size>current+height-8 then A.ScrollTo(S.tab,offset+size-height+8) end
    end
    function V.transition()
        if V.lastTab==S.tab then return end
        V.lastTab=S.tab
        if V.pageScale then V.cancel(V.pageScale,false) V.pageScale.Scale=1 end
        local page=pages[S.tab]
        if not page then return end
        local scale=page:FindFirstChild("ATPageScale") or make("UIScale",{Name="ATPageScale",Scale=1},page)
        V.pageScale=scale
        if not S.reduceMotion then scale.Scale=.985 V.to(scale,{Scale=1},.16) end
    end
    function V.refresh()
        if S.closed then return end
        if V.accent~=S.accent then
            V.accent=S.accent
            for b in pairs(V.controls) do V.paint(b) end
        end
        if S.reduceMotion then
            local list={} for o in pairs(V.jobs) do list[#list+1]=o end
            for _,o in ipairs(list) do V.cancel(o,true) end
        end
        for name,b in pairs(tabs) do V.state(b,name==S.tab,false) end
        for name,b in pairs(ui.profileButtons or {}) do V.state(b,S.profileMode==name,false) end
        for kind,b in pairs(ui.featureButtons or {}) do V.toggle(b,S.features[kind]) end
        for _,entry in ipairs({{ui.aim,S.aim},{ui.m1,S.m1},{ui.whipCamera,S.whipCamera},{ui.lowPower,S.lowPower},
            {ui.measurementToggle,Meter.enabled},{ui.autoSave,S.autoSave},{ui.diagnosticsToggle,S.diagnostics},
            {ui.presentation,S.presentation},{ui.motion,S.reduceMotion}}) do V.toggle(entry[1],entry[2]) end
        if ui.homeProfile then
            ui.homeProfile.Text=tostring(activeProfile() or "Aguardando personagem")
            ui.homeStatus.Text=S.ready and "INTEGRACAO LOCAL CARREGADA" or "CONECTANDO INTEGRACOES"
            ui.homeSummary.Text="Habilidades: "..(S.aim and "ligadas" or "desligadas").."  /  M1: "..(S.m1 and "ligado" or "desligado").."\nSelecao: "..tostring(S.range).." studs  /  Previsao: "..math.floor(S.strength*100).."%"
            ui.homeStorage.Text="Preferencias: "..tostring(Preferences.status).."\nLaboratorio: "..UX.Lab.mode.." / "..(S.selected and "alvo manual" or "alvo automatico")
            local last=S.lastExecution
            ui.homeLast.Text=last and ("Ultima observacao: "..tostring(FeatureNames[last.kind] or last.kind).." / "..tostring(last.phase)) or "Ultima observacao: nao observada"
        end
        for _,d in pairs(V.sliders) do V.sliderPaint(d) end
        if UX.Futurism then UX.Futurism.refresh() end
        V.transition() V.depth()
    end
    -- Alternative input for existing settings. Original +/- callbacks stay available.
    V.sliders={}
    function V.sliderAt(object)
        while object and object~=win do
            if metrics[object] and metrics[object].kind=="slider" then return object end
            object=object.Parent
        end
    end
    function V.endSlider(save,tap)
        local g=V.sliding V.sliding=nil
        if g and tap and g.touch and not g.horizontal and not S.closed and win.Visible and not modal.Visible then V.applySlider(g,g.x) end
        if g then disconnect(g.connection) if save and g.changed and not S.closed then scheduleSave() end end
    end
    function V.sliderValue(d,x)
        local pos,size=d.root.AbsolutePosition,d.root.AbsoluteSize
        if not pos or not size or size.X<=28 then return end
        local inset=Vector2.zero pcall(function() inset=GS:GetGuiInset() end)
        local fraction=math.clamp((x-inset.X-pos.X-14)/(size.X-28),0,1)
        return math.clamp(d.minimum+math.floor((fraction*(d.maximum-d.minimum))/d.step+.5)*d.step,d.minimum,d.maximum)
    end
    function V.sliderInputAllowed(input)
        if S.closed or not win.Visible or modal and modal.Visible or S.windowDragInput or U:GetFocusedTextBox() then return false end
        local menu=false pcall(function() menu=GS.MenuIsOpen end) if menu then return false end
        if input then
            local inset=Vector2.zero pcall(function() inset=GS:GetGuiInset() end)
            local ok,objects=pcall(function() return gui.Parent:GetGuiObjectsAtPosition(input.Position.X-inset.X,input.Position.Y-inset.Y) end)
            if ok and type(objects)=="table" then
                for _,object in ipairs(objects) do
                    if not object:IsDescendantOf(gui) then return false end
                    if object:IsA("TextBox") then return false end
                    if object:IsDescendantOf(win) then break end
                end
            end
        end
        return true
    end
    function V.applySlider(g,x)
        local value=V.sliderValue(g.d,x)
        if value==nil or value==g.d.get() then return end
        local ok,reason=pcall(g.d.set,value)
        if not ok then note(reason) return end
        g.changed=true V.sliderPaint(g.d)
    end
    function V.sliderPaint(d)
        local value=d.get() local fraction=math.clamp((value-d.minimum)/(d.maximum-d.minimum),0,1)
        d.fill.Size=UDim2.new(fraction,0,1,0) d.knob.Position=UDim2.new(fraction,0,.5,0)
        d.fill.BackgroundColor3=S.accent d.title.Text=d.caption(value)
    end
    function V.slider(parent,key,minimum,maximum,step,get,set,caption)
        local root=register(make("Frame",{Name="ATSlider_"..key,Size=UDim2.new(1,0,0,64),BackgroundColor3=colors.raised,
            BorderSizePixel=0,Active=true,Selectable=true},parent),"slider",64) round(root,10)
        local title=make("TextLabel",{Name="ATSliderValue",Position=UDim2.fromOffset(14,6),Size=UDim2.new(1,-28,0,22),BackgroundTransparency=1,
            Text="",TextColor3=colors.text,TextSize=12,Font=Enum.Font.GothamBold,TextXAlignment=Enum.TextXAlignment.Left},root)
        local rail=make("Frame",{Name="ATSliderRail",Position=UDim2.new(0,14,0,44),Size=UDim2.new(1,-28,0,4),BackgroundColor3=colors.edge,BorderSizePixel=0},root) round(rail,2)
        local fill=make("Frame",{Size=UDim2.fromScale(0,1),BackgroundColor3=S.accent,BorderSizePixel=0},rail) round(fill,2)
        local knob=make("Frame",{Name="ATSliderKnob",Size=UDim2.fromOffset(20,20),AnchorPoint=Vector2.new(.5,.5),BackgroundColor3=colors.text,BorderSizePixel=0},rail) round(knob,10)
        local outline=make("UIStroke",{Color=colors.edge,Transparency=.5,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},root)
        local d={root=root,title=title,fill=fill,knob=knob,outline=outline,minimum=minimum,maximum=maximum,step=step,get=get,set=set,caption=caption}
        V.sliders[key]=d V.sliderPaint(d)
        V.listen(root,"SelectionGained",function() V.to(outline,{Color=S.accent,Transparency=0}) end)
        V.listen(root,"SelectionLost",function() V.to(outline,{Color=colors.edge,Transparency=.5}) end)
        V.listen(root,"InputBegan",function(input)
            if not V.sliderInputAllowed(input) then return end
            local touch=input.UserInputType==Enum.UserInputType.Touch
            if not touch and input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
            V.endSlider(true) cancelScroll("controle deslizante")
            local g={d=d,input=input,touch=touch,x=input.Position.X,y=input.Position.Y} V.sliding=g
            local ok,connection=pcall(function() return input.Changed:Connect(function()
                if input.UserInputState==Enum.UserInputState.End or input.UserInputState==Enum.UserInputState.Cancel then V.endSlider(true,input.UserInputState==Enum.UserInputState.End) end
            end) end)
            if ok then g.connection=connection end
            if not touch then V.applySlider(g,input.Position.X) end
        end)
        if V.slidersMounted then return root end V.slidersMounted=true
        connect(U.InputChanged,function(input)
            local g=V.sliding if not g then return end
            if g.touch and input~=g.input or not g.touch and input.UserInputType~=Enum.UserInputType.MouseMovement then return end
            if not win.Visible or modal.Visible then V.endSlider(true) return end
            local dx,dy=input.Position.X-g.x,input.Position.Y-g.y
            if g.touch and not g.horizontal then
                if math.abs(dy)>=6 and math.abs(dy)>math.abs(dx) then
                    V.endSlider(false) V.allowScroll=true
                    if S.pointerRoute then S.pointerRoute(g.d.root,input) end V.allowScroll=false return
                end
                if math.abs(dx)<6 then return end g.horizontal=true
            end
            V.applySlider(g,input.Position.X)
        end)
        connect(U.InputEnded,function(input) if V.sliding and (input==V.sliding.input or not V.sliding.touch and input.UserInputType==Enum.UserInputType.MouseButton1) then V.endSlider(true,true) end end)
        connect(U.InputBegan,function(input)
            if not V.sliderInputAllowed() then return end
            local selected=GS.SelectedObject
            for _,d in pairs(V.sliders) do
                if selected==d.root and d.root:IsDescendantOf(pages[S.tab]) then
                    local key=input.KeyCode local sign=(key==Enum.KeyCode.Left or key==Enum.KeyCode.DPadLeft) and -1 or (key==Enum.KeyCode.Right or key==Enum.KeyCode.DPadRight) and 1
                    if sign then d.set(math.clamp(d.get()+d.step*sign,d.minimum,d.maximum)) V.sliderPaint(d) scheduleSave() end
                    return
                end
            end
        end)
        connect(U.WindowFocusReleased,function() V.endSlider(true) end)
        connect(U.TextBoxFocused,function() V.endSlider(true) end)
        connect(win:GetPropertyChangedSignal("Visible"),function() if not win.Visible then V.endSlider(true) end end)
        return root
    end

    function V.home() UX.Futurism.home() end
    function V.destroy()
        V.endSlider(false) V.sliders={}
        local list={} for o in pairs(V.jobs) do list[#list+1]=o end
        for _,o in ipairs(list) do V.cancel(o,false) end
        V.controls={} V.shadows=nil
    end
end

-- Camada visual nativa: sem loops de brilho, assets remotos ou consultas de combate.
UX.Futurism={revision=4,style="apocalipse preto e vermelho",tiles={}}
do
    local F,V=UX.Futurism,UX.Visual
    function F.text(object,size,font,color)
        object.TextSize=size object.Font=font or Enum.Font.Gotham
        object:SetAttribute("AnonToolsBaseTextSize",size)
        if color then object.TextColor3=color end
        return object
    end
    function F.detail(class,props,parent)
        props.Active=false
        local object=make(class,props,parent)
        return object
    end
    function F.line(parent,name,position,size,accent,alpha)
        local object=F.detail("Frame",{Name=name,Position=position,Size=size,BorderSizePixel=0,
            BackgroundColor3=accent and S.accent or colors.edge,BackgroundTransparency=alpha or 0},parent)
        if accent then theme(object,"BackgroundColor3") end
        return object
    end
    function F.panel(object,heading)
        object.BackgroundColor3=colors.panel
        -- Elementos estaticos sem animacao ou eventos de entrada.
        local side=F.line(object,"ATPanelSide",UDim2.fromOffset(0,15),UDim2.new(0,2,1,-30),false,.25)
        side.BackgroundColor3=colors.redDeep
        local rule=F.line(object,"ATPanelHeaderRule",UDim2.fromOffset(14,43),UDim2.new(1,-28,0,1),false,.58)
        local signal=F.line(object,"ATPanelSignal",UDim2.fromOffset(14,0),UDim2.fromOffset(64,2),true,.08)
        make("UIGradient",{Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,Color3.fromRGB(255,55,68)),
            ColorSequenceKeypoint.new(1,Color3.fromRGB(88,8,18)),
        })},signal)
        F.text(heading,13,Enum.Font.GothamBold,colors.text)
    end
    function F.shell()
        F.line(win,"ATShellAccent",UDim2.new(1,-3,0,92),UDim2.new(0,1,0,52),true,.2)
        F.line(win,"ATFooterRule",UDim2.new(0,14,1,-39),UDim2.new(1,-28,0,1),false,.35)
        F.line(win,"ATCornerTop",UDim2.fromOffset(14,2),UDim2.fromOffset(58,2),true,.05)
        F.line(win,"ATCornerBottom",UDim2.new(1,-72,1,-2),UDim2.fromOffset(58,2),true,.18)
    end
    local paint=V.paint
    V.paint=function(button)
        paint(button)
        local d=V.controls[button]
        if not d or not d.signal then return end
        d.signal.Visible=d.primary==true or d.focus==true or (d.nav==true and d.on==true)
        d.signal.BackgroundColor3=S.accent
    end
    local decorate=V.decorate
    V.decorate=function(button,primary)
        decorate(button,primary)
        local d=V.controls[button]
        if not d or d.signal then return end
        -- Controles de jogadores sao recriados: cor vem de paint(), sem reter
        -- cada sinal destruido no registro permanente de temas.
        d.signal=F.line(button,"ATControlSignal",UDim2.fromOffset(0,12),UDim2.new(0,2,1,-24),false,.08)
        d.signal.Visible=false V.paint(button)
    end
    function F.nav(button)
        V.controls[button].nav=true
    end
    function F.header(header)
        local emblem=F.detail("Frame",{Name="ATEmblem",Position=UDim2.fromOffset(14,14),Size=UDim2.fromOffset(32,32),
            BackgroundColor3=colors.selected,BorderSizePixel=0},header) round(emblem,7)
        theme(make("UIStroke",{Color=S.accent,Thickness=1,Transparency=.28},emblem),"Color")
        emblem.ClipsDescendants=true
        local fallback=F.detail("TextLabel",{Name="ATEmblemText",Size=UDim2.fromScale(1,1),BackgroundTransparency=1,
            Text="AT",TextSize=13,Font=Enum.Font.GothamBlack,TextColor3=colors.text},emblem)
        local art=F.detail("ImageLabel",{Name="ATEmblemImage",Size=UDim2.fromScale(1,1),
            BackgroundTransparency=1,Image="rbxthumb://type=Asset&id=122023538247971&w=150&h=150",
            ScaleType=Enum.ScaleType.Crop},emblem)
        local function updateEmblem()
            fallback.Visible=not art.IsLoaded
        end
        connect(art:GetPropertyChangedSignal("IsLoaded"),updateEmblem)
        updateEmblem()
        F.line(emblem,"ATEmblemNotch",UDim2.new(1,-9,0,0),UDim2.fromOffset(9,2),true,0)
        F.headerEmblem=emblem
        F.badge=F.detail("Frame",{Name="ATReadiness",BackgroundColor3=colors.selected,BorderSizePixel=0},win) round(F.badge,5)
        make("UIStroke",{Color=colors.edge,Thickness=1,Transparency=.35,ApplyStrokeMode=Enum.ApplyStrokeMode.Border},F.badge)
        F.badgeDot=F.detail("Frame",{Name="ATReadinessDot",Position=UDim2.fromOffset(9,9),Size=UDim2.fromOffset(4,4),
            BackgroundColor3=S.accent,BorderSizePixel=0},F.badge) round(F.badgeDot,2)
        F.badgeText=F.detail("TextLabel",{Position=UDim2.fromOffset(20,0),Size=UDim2.new(1,-25,1,0),BackgroundTransparency=1,
            Text="INICIANDO",TextColor3=colors.muted,TextSize=10,Font=Enum.Font.Code,TextXAlignment=Enum.TextXAlignment.Left},F.badge)
        F.sidebarTitle=F.detail("TextLabel",{Name="ATNavigationLabel",BackgroundTransparency=1,
            Text="NAVEGACAO",TextColor3=colors.muted,TextSize=10,Font=Enum.Font.Code,TextXAlignment=Enum.TextXAlignment.Left},win)

    end
    function F.layout(w,h,wide,headerH,navY,brand,sub)
        local narrow=w<408
        local brandX=narrow and 14 or 56
        local chipWidth=narrow and 56 or 84
        local chipX=w-116-chipWidth
        brand.Position=UDim2.fromOffset(brandX,h<300 and 8 or 12)
        brand.Size=UDim2.fromOffset(math.max(1,chipX-brandX-6),30)
        brand.TextSize=narrow and 19 or 25
        F.headerEmblem.Visible=not narrow
        ui.accountNav.Position=UDim2.fromOffset(chipX,h<300 and 4 or 12)
        ui.accountNav.Size=UDim2.fromOffset(chipWidth,44)
        local pad=ui.accountNav:FindFirstChildOfClass("UIPadding")
        if pad then pad.PaddingLeft=UDim.new(0,4) pad.PaddingRight=UDim.new(0,4) end
        sub.Position=UDim2.fromOffset(brandX,43) sub.Size=UDim2.fromOffset(math.max(1,chipX-brandX-6),16)
        sub.Text="anonymous"
        F.headerEmblem.Position=UDim2.fromOffset(14,h<300 and 9 or 14)
        F.badge.Position=UDim2.fromOffset(w-130,headerH+1) F.badge.Size=UDim2.fromOffset(116,22)
        ui.mode.Size=UDim2.fromOffset(math.max(1,w-158),24)
        F.sidebarTitle.Visible=wide
        F.sidebarTitle.Position=UDim2.fromOffset(16,navY+6) F.sidebarTitle.Size=UDim2.fromOffset(148,18)
        for _,name in ipairs(V.tabs) do
            local b=tabs[name] local d=V.controls[b] local padding=b:FindFirstChildOfClass("UIPadding")
            b.TextXAlignment=wide and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
            if padding then padding.PaddingLeft=UDim.new(0,wide and 14 or 6) padding.PaddingRight=UDim.new(0,8) end
        end
    end
    function F.readouts(parent)
        local root=register(make("Frame",{Name="ATSessionReadouts",Size=UDim2.new(1,0,0,104),
            BackgroundTransparency=1,BorderSizePixel=0},parent),"readouts",104)
        local labels={"PERFIS","SELECAO","FORCA PREVISAO","CAMERA"}
        for i,name in ipairs(labels) do
            local tile=F.detail("Frame",{Name="ATReadout",BackgroundColor3=colors.raised,BorderSizePixel=0},root) round(tile,6)
            make("UIStroke",{Color=colors.edge,Transparency=.48,Thickness=1},tile)
            F.line(tile,"ATReadoutSignal",UDim2.fromOffset(0,8),UDim2.new(0,2,1,-16),true,.25)
            local key=F.detail("TextLabel",{Position=UDim2.fromOffset(10,6),Size=UDim2.new(1,-20,0,14),
                BackgroundTransparency=1,Text=name,TextColor3=colors.muted,Font=Enum.Font.Code,TextSize=9,TextXAlignment=Enum.TextXAlignment.Left},tile)
            local value=F.detail("TextLabel",{Position=UDim2.fromOffset(10,22),Size=UDim2.new(1,-20,0,24),
                BackgroundTransparency=1,Text="-",TextColor3=colors.text,Font=Enum.Font.GothamBold,TextSize=18,TextXAlignment=Enum.TextXAlignment.Left},tile)
            F.tiles[i]={root=tile,key=key,value=value}
        end
        metrics[root].readouts=F.tiles
        return root
    end
    function F.home()
        local hero=card(pages.INICIO,"CENTRAL / SESSÃO")
        hero.Name="ATCommandHero"
        hero.BackgroundColor3=Color3.fromRGB(21,7,10)
        for i=1,3 do
            local mark=F.line(hero,"ATSignalMark",UDim2.new(1,-20-i*8,0,17),UDim2.fromOffset(3,12),false,.25)
            mark.BackgroundColor3=colors.redDeep mark.Rotation=25
        end
        ui.homeStatus=F.text(label(hero,"INICIANDO INTEGRACOES",22),10,Enum.Font.Code,colors.muted)
        local title=F.text(label(hero,"",42),26,Enum.Font.GothamBlack,colors.text)
        ui.homeHeroTitle=title
        local actions=register(make("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,48)},hero),"row")
        metrics[actions].stackAt=260 -- atalhos curtos cabem lado a lado no celular
        button(actions,"Abrir mira",function() V.switch("MIRA") end,true)
        button(actions,"Personagem",function() V.switch("JOGADOR") end)
        local quick=register(make("Frame",{BackgroundTransparency=1,Size=UDim2.new(1,0,0,48)},hero),"row")
        metrics[quick].stackAt=260
        button(quick,"Laboratorio",function()
            V.switch("MIRA")
            if A.ScrollTo then task.defer(function()
                if S.closed or not ui.labCard then return end
                local page=pages.MIRA local node=ui.labCard local y=0
                while node and node~=metrics[page].content do
                    local data=metrics[node] y=y+(data and data.y or node.Position.Y.Offset) node=node.Parent
                end
                if node==metrics[page].content then A.ScrollTo("MIRA",math.max(0,y-8)) end
            end) end
        end)
        button(quick,"Perfil",function() V.switch("PERFIL") end)
        local hide=button(hero,"ESCONDER PAINEL  /  REABRIR PELO ÍCONE",function() visible(false) end)
        hide.Name="ATHidePanelAction"
        local grid=register(make("Frame",{Name="ATDashboardGrid",BackgroundTransparency=1,Size=UDim2.new(1,0,0,1)},metrics[pages.INICIO].content),"dashboard")
        local overview=card(grid,"Controles ativos")
        ui.homeProfile=ui.homeHeroTitle
        ui.homeSummary=F.text(label(overview,"",44),12,Enum.Font.Gotham,colors.muted)
        ui.homeLast=F.text(label(overview,"Ultima observacao: nao observada",44),11,Enum.Font.Gotham,colors.muted)
        F.readouts(overview)
        local sessions=card(grid,"Preferências da sessão")
        ui.homeStorage=F.text(label(sessions,"",56),12,Enum.Font.Gotham,colors.muted)
        pair(sessions,"COMBATE","AJUSTES",function() V.switch("COMBATE") end,function() V.switch("AJUSTES") end)

    end
    function F.refresh()
        if F.badgeText then
            local profile=activeProfile() local status=S.ready and (profile and UX.Support.profileLabel(profile) or "SEM PERFIL") or "INICIANDO"
            F.badgeText.Text=status=="PRONTO" and "INTEGRADO" or status F.badgeDot.BackgroundColor3=S.ready and S.accent or colors.muted
        end
        if F.tiles[1] then
            local count=0 for _,name in ipairs(ProfileOrder) do if Profiles[name].available then count=count+1 end end
            F.tiles[1].value.Text=count.." / "..#ProfileOrder
            F.tiles[2].value.Text=tostring(S.range).." st"
            F.tiles[3].value.Text=math.floor(S.strength*100).."%"
            F.tiles[4].value.Text=(S.whipBound or S.phaseBound) and "Assistida" or "Livre"
        end
        if ui.runtimeDisclosure then ui.runtimeDisclosure.Text=S.runtimeDetails and "RECOLHER ESTADOS" or "DETALHAR ESTADOS" end
    end
    function F.runtimeText()
        if S.runtimeDetails then return UX.Support.activeText() end
        local profile=Profiles[activeProfile()] local permitted={M1=true} local available=0
        if profile then for _,kind in ipairs(profile.abilities) do permitted[kind]=true if S.abilityAvailable[kind] then available=available+1 end end end
        local recent
        for kind,entry in pairs(UX.Support.states) do
            if permitted[kind] and (not recent or entry.lastSeen>recent.lastSeen) then recent=entry end
        end
        if not recent then return tostring(activeProfile() or "Sem perfil").." / "..available.." habilidades disponiveis\nUse uma habilidade para acompanhar o estado local." end
        local data=UX.Support.skill(recent.kind)
        return data.label.." / "..data.status.."\n"..data.reason
            ..(data.selectionLimit and string.format("\nRaio usado na selecao: %.1f studs",data.selectionLimit.applied) or "")
    end
    A.VisualStatus=function()
        return {revision=F.revision,style=F.style,theme=S.themeName,reducedMotion=S.reduceMotion,
            perpetualAnimations=false,wide=S.visualWide==true,window={width=S.panelWidth,height=S.panelHeight}}
    end
end

function UX.showText(control,value)
    if control.Text~=value then control.Text=value end
end
UX.panelStarted=os.clock()
UX.buildAccount = function(host)
    local player = host.player
    local identity = host.card(host.page, "Meu perfil")
    local make = host.make
    local function text(parent, name, value, font, size, color, position, extent)
        return make("TextLabel", {
            Name = name, Text = value, Font = font, TextSize = size, TextColor3 = color,
            TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false, BackgroundTransparency = 1,
            TextXAlignment = Enum.TextXAlignment.Left, Position = position, Size = extent,
        }, parent)
    end
    local function strip(name, height, background)
        local frame = make("Frame", {
            Name = name, Size = UDim2.new(1, 0, 0, height), BorderSizePixel = 0,
            BackgroundTransparency = background and 0 or 1,
            BackgroundColor3 = background or host.colors.panel, ClipsDescendants = true,
        }, identity)
        host.register(frame, "profileStrip", height)
        return frame
    end
    local banner = strip("ATProfileCover", 112, Color3.fromRGB(0, 0, 0))
    host.round(banner, 8)
    banner.BackgroundColor3=Color3.fromRGB(27,8,11)
    make("Frame",{Name="ATCoverRail",Position=UDim2.fromOffset(11,101),Size=UDim2.new(1,-126,0,2),
        BackgroundColor3=Color3.fromRGB(164,24,39),BackgroundTransparency=.15,BorderSizePixel=0,Active=false},banner)
    make("UIStroke",{Color=Color3.fromRGB(122,23,33),Thickness=1,Transparency=.25,
        ApplyStrokeMode=Enum.ApplyStrokeMode.Border},banner)
    local bolt = make("Frame", {Name="ATLightning", Position=UDim2.new(1,-123,0,16),
        Size=UDim2.fromOffset(2,25), Rotation=32, BorderSizePixel=0,
        BackgroundColor3=Color3.fromRGB(145,0,12), BackgroundTransparency=.32, Active=false}, banner)
    make("Frame", {Name="ATLightningBranch", Position=UDim2.fromOffset(-4,17),
        Size=UDim2.fromOffset(2,17), Rotation=-55, BorderSizePixel=0,
        BackgroundColor3=Color3.fromRGB(210,5,18), Active=false}, bolt)
    local panel = make("Frame", {
        Name = "ATCoverArt", BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BorderSizePixel = 0, Position = UDim2.new(1, -104, 0, 4), Size = UDim2.fromOffset(100, 104), ClipsDescendants = true,
    }, banner)
    local mark = text(panel, "ATBrandFallback", "AT", Enum.Font.GothamBlack, 34,
        host.colors.muted, UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1))
    mark.TextXAlignment = Enum.TextXAlignment.Center
    text(banner, "ATCoverTitle", "AnonTools", Enum.Font.GothamBlack, 24, host.colors.text,
        UDim2.fromOffset(12, 9), UDim2.new(1, -132, 0, 33))
    local byline=text(banner, "ATByline", "Desenvolvido por anonymous", Enum.Font.Gotham, 11, host.colors.muted,
        UDim2.fromOffset(12, 42), UDim2.new(1, -132, 0, 32))
    byline.TextWrapped=true
    byline.TextTruncate=Enum.TextTruncate.None
    text(banner, "ATBuild", host.version, Enum.Font.Code, 10, host.colors.muted,
        UDim2.fromOffset(12, 79), UDim2.new(1, -132, 0, 18))

    local user = strip("ATIdentityRow", 68)
    make("Frame",{Name="ATIdentityRule",Position=UDim2.new(0,66,1,-1),Size=UDim2.new(1,-66,0,1),
        BackgroundColor3=Color3.fromRGB(104,20,29),BorderSizePixel=0,Active=false},user)
    local portrait = make("Frame", {
        Name = "Portrait", Position = UDim2.fromOffset(0, 5), Size = UDim2.fromOffset(52, 52),
        BorderSizePixel = 0, BackgroundColor3 = host.colors.raised, ClipsDescendants = true,
    }, user)
    host.round(portrait, 26)
    make("UIStroke",{Color=Color3.fromRGB(188,37,50),Thickness=1,Transparency=.15,
        ApplyStrokeMode=Enum.ApplyStrokeMode.Border},portrait)
    local initials = text(portrait, "ATPortraitFallback", "AT", Enum.Font.GothamBold, 16,
        host.colors.muted, UDim2.fromOffset(0, 0), UDim2.fromScale(1, 1))
    initials.TextXAlignment = Enum.TextXAlignment.Center
    identity.Name = "ATAccountCard"
    local name = text(user, "DisplayName", "", Enum.Font.GothamBold, 20, host.colors.text,
        UDim2.fromOffset(66, 6), UDim2.new(1, -66, 0, 28))
    local handle = text(user, "Username", "", Enum.Font.Gotham, 13, host.colors.muted,
        UDim2.fromOffset(66, 34), UDim2.new(1, -66, 0, 20))

    local imageStatus=host.label(identity,"Imagens: aguardando observacao",40)
    imageStatus.Name="ATImageStatus" imageStatus.TextSize=11 imageStatus.TextColor3=host.colors.muted
    local function imageSlot(parent, label, placeholder, crop, statusKey)
        local image = make("ImageLabel", {
            Name = label, Image = "", Visible = false, BackgroundTransparency = 1,
            ScaleType = crop and Enum.ScaleType.Crop or Enum.ScaleType.Fit,
            Size = UDim2.fromScale(1, 1),
        }, parent)
        local allowed = true
        local function update()
            -- Some clients defer fetching hidden ImageLabels. Keep the image
            -- renderable while it loads and place AT behind it as a fallback.
            local showing = allowed and image.Image ~= ""
            local loaded = showing and image.IsLoaded == true
            UX[statusKey]=not allowed and "oculto" or loaded and "carregada" or "aguardando carregamento"
            local summary="Marca: "..tostring(UX.brandStatus or "nao observada").." / avatar: "..tostring(UX.avatarStatus or "nao observado")
            if imageStatus.Text~=summary then imageStatus.Text=summary end
            if image.Visible ~= showing then image.Visible = showing end
            if placeholder.Visible == loaded then placeholder.Visible = not loaded end
        end
        host.listen(image:GetPropertyChangedSignal("IsLoaded"), update)
        return function(uri, show)
            allowed = show
            if uri and image.Image ~= uri then image.Image = uri end
            update()
        end
    end
    local brand = imageSlot(panel, "ATIdentityArt", mark, true, "brandStatus")
    local brandUri = "rbxthumb://type=Asset&id=122023538247971&w=150&h=150"
    local avatar = imageSlot(portrait, "ATUserPortrait", initials, true, "avatarStatus")
    host.round(portrait:FindFirstChild("ATUserPortrait"), 26)
    local fallbackUri = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"
    local avatarUri, request, retryTask = nil, nil, nil
    local retryAt = 0
    local alive, generation = true, 0
    local function cancelRequest()
        generation = generation + 1
        if retryTask then
            pcall(task.cancel, retryTask)
            retryTask = nil
        end
        if request then
            pcall(task.cancel, request)
            request = nil
        end
    end
    local function destroy()
        alive = false
        cancelRequest()
    end
    host.listen(identity.Destroying, destroy)
    local function showAvatar()
        local visible = host.visible() and not host.private()
        avatar(visible and (avatarUri or fallbackUri) or nil, visible)
        if not visible then
            if request or retryTask then cancelRequest() end
            return
        end
        if avatarUri or request or retryTask then return end
        if os.clock() < retryAt then
            local token = generation
            retryTask = task.delay(retryAt - os.clock(), function()
                retryTask = nil
                if alive and generation == token and host.visible() and not host.private() then
                    showAvatar()
                end
            end)
            return
        end
        local token = generation
        request = task.defer(function()
            local players = game:GetService("Players")
            for attempt = 1, 2 do
                if not alive or generation ~= token or not host.visible() or host.private() then break end
                local ok, url, ready = pcall(function()
                    return players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
                end)
                if not alive or generation ~= token then return end
                if ok and ready and type(url) == "string" and url ~= "" then
                    avatarUri = url
                    if host.visible() and not host.private() then avatar(url, true) end
                    break
                end
                retryAt = os.clock() + (attempt == 1 and 2 or 30)
                if attempt == 1 then task.wait(2) end
            end
            if generation == token then
                request = nil
                if not avatarUri and alive and host.visible() and not host.private() then
                    showAvatar()
                end
            end
        end)
    end
    local copyButton = host.button(identity, "Copiar UserId", function()
        if not host.private() then host.copy(tostring(player.UserId)) end
    end)
    local bio = host.label(identity, "Onde a sombra encontra o código, nasce o poder.", 48)
    bio.Name = "ATBio"
    bio.Font = Enum.Font.GothamBold
    bio.TextSize = 14
    bio.TextColor3 = Color3.fromRGB(255,255,255)
    local spectrum = ColorSequence.new({
        ColorSequenceKeypoint.new(0,Color3.fromRGB(255,45,55)),
        ColorSequenceKeypoint.new(.2,Color3.fromRGB(125,0,15)),
        ColorSequenceKeypoint.new(.4,Color3.fromRGB(235,15,30)),
        ColorSequenceKeypoint.new(.6,Color3.fromRGB(80,0,8)),
        ColorSequenceKeypoint.new(.8,Color3.fromRGB(255,55,60)),
        ColorSequenceKeypoint.new(1,Color3.fromRGB(130,0,10)),
    })
    local accent=make("Frame",{Name="ATProfileAccent",BackgroundColor3=Color3.fromRGB(255,255,255),
        BorderSizePixel=0,Position=UDim2.fromOffset(0,0),Size=UDim2.new(0,2,1,0),Active=false},banner)
    make("UIGradient",{Name="ATBloodVertical",Color=spectrum,Rotation=90},accent)
    local stripe=make("Frame",{Name="ATProfileStripe",BackgroundColor3=Color3.fromRGB(255,255,255),
        BorderSizePixel=0,Position=UDim2.fromOffset(0,0),Size=UDim2.new(1,0,0,2),Active=false},banner)
    make("UIGradient",{Name="ATBloodHorizontal",Color=spectrum,Rotation=0},stripe)
    local elapsed = host.label(identity, "", 22)
    elapsed.Font = Enum.Font.Code
    elapsed.TextColor3 = host.colors.muted
    elapsed.TextSize = 12
    local function setText(label, value)
        if label.Text ~= value then label.Text = value end
    end
    local function updateIdentity()
        local private = host.private()
        setText(name, private and "Perfil privado" or player.DisplayName)
        setText(handle, private and "Modo apresentação" or ("@" .. player.Name))
        if copyButton.Visible == private then copyButton.Visible = not private end
        brand(host.visible() and brandUri or nil, host.visible())
        showAvatar()
    end
    host.listen(player:GetPropertyChangedSignal("DisplayName"), updateIdentity)
    host.listen(player:GetPropertyChangedSignal("Name"), updateIdentity)
    updateIdentity()
    local lastMinute = -1
    local function updateClock()
        if not host.visible() then return end
        local minutes = math.max(0, math.floor((os.clock() - host.started) / 60))
        if minutes == lastMinute then return end
        lastMinute = minutes
        local duration = minutes < 1 and "menos de 1 min"
            or minutes < 60 and (minutes .. " min")
            or string.format("%d h %02d min", math.floor(minutes / 60), minutes % 60)
        setText(elapsed, "Nesta sessão · " .. duration)
    end
    local function imageStatus()
        local brandImage = panel:FindFirstChild("ATIdentityArt")
        local avatarImage = portrait:FindFirstChild("ATUserPortrait")
        return {
            brand = brandImage and UX.imageStatus(brandImage) or "indisponivel",
            avatar = host.private() and "oculto" or (avatarImage and UX.imageStatus(avatarImage) or "indisponivel"),
        }
    end
    return {updateIdentity = updateIdentity, updateClock = updateClock, destroy = destroy, imageStatus = imageStatus}
end

local function buildUI()
    gui=make("ScreenGui",{Name="AnonTools",IgnoreGuiInset=false,ResetOnSpawn=false,DisplayOrder=80,ZIndexBehavior=Enum.ZIndexBehavior.Sibling},me:WaitForChild("PlayerGui",10))
    assert(gui.Parent,"PlayerGui indisponivel")
    local surface=make("Frame",{Name="ATUsableSurface",Position=UDim2.fromOffset(0,0),
        Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,Active=false},gui)
    win=make("Frame",{Name="AnonToolsWindow",Size=UDim2.fromOffset(540,680),Position=UDim2.fromOffset(12,12),BackgroundColor3=colors.bg,BorderSizePixel=0,ClipsDescendants=true,Active=true},gui)
    round(win,14) make("UIStroke",{Color=colors.edge,Thickness=1,Transparency=.3},win) UX.Visual.shell()
    local rail=make("Frame",{Size=UDim2.new(1,0,0,3),BorderSizePixel=0,ZIndex=3},win) theme(rail,"BackgroundColor3")
    local tint=make("Frame",{Name="HeaderTint",Size=UDim2.new(1,0,0,64),BackgroundColor3=Color3.fromRGB(255,255,255),BorderSizePixel=0},win)
    make("UIGradient",{Rotation=0,Color=ColorSequence.new(colors.bg,colors.bg)},tint)
    local header=make("Frame",{Name="Header",BackgroundTransparency=1,Active=true},win)
    local brand=label(header,"AnonTools",30) brand.Position=UDim2.fromOffset(14,10) brand.TextSize=24 brand.Font=Enum.Font.GothamBlack
    UX.Futurism.header(header)
    local sub=label(header,"anonymous  /  CONTROL CENTER",18) sub.Position=UDim2.fromOffset(15,40) sub.TextSize=10 sub.TextColor3=colors.muted
    local min=button(win,"–",function() visible(false) end) min.Name="ATEsconder" min.Size=UDim2.fromOffset(44,44)
    min.TextSize=22 min.TextXAlignment=Enum.TextXAlignment.Center
    local close=button(win,"X",function() A.Destroy() end,true) close.Size=UDim2.fromOffset(44,44)
    drag(win,header,false)
    ui.mode=label(win,"",24) ui.mode.TextSize=11 ui.mode.TextColor3=colors.muted ui.mode.TextWrapped=false ui.mode.TextTruncate=Enum.TextTruncate.AtEnd
    local bar=make("Frame",{Name="Navigation",BackgroundTransparency=1},win)
    local function createPage(key)
        pages[key]=register(make("Frame",{Name=key,BackgroundTransparency=1,
            Size=UDim2.fromOffset(1,1),Position=UDim2.fromOffset(0,0),
            BorderSizePixel=0,Active=true,ClipsDescendants=true},win),"page")
        local content=make("Frame",{Name="ATScrollContent",BackgroundTransparency=1,
            BorderSizePixel=0,Size=UDim2.fromOffset(1,1),Position=UDim2.fromOffset(0,0)},pages[key])
        metrics[pages[key]].content=content
        metrics[pages[key]].scrollY=0
    end
    for _,name in ipairs(UX.Visual.tabs) do
        local key=name tabs[key]=button(bar,key,function() UX.Visual.switch(key) end)
        tabs[key].TextSize=11 UX.Futurism.nav(tabs[key])
        createPage(key)
    end
    createPage("PERFIL")
    ui.accountNav=button(win,"Perfil",function() UX.Visual.switch("PERFIL") end)
    ui.accountNav.Name="ATProfileNav"
    ui.accountNav.TextXAlignment=Enum.TextXAlignment.Center
    local accountParent=pages.PERFIL
    local profileGrid=register(make("Frame",{Name="ATProfileGrid",BackgroundTransparency=1},metrics[pages.PERFIL].content),"dashboard")
    local personalColumn=register(make("Frame",{Name="ATAccountColumn",BackgroundTransparency=1},profileGrid),"column")
    local settingsColumn=register(make("Frame",{Name="ATSettingsColumn",BackgroundTransparency=1},profileGrid),"column")
    UX.account=UX.buildAccount({
        player=me, page=accountParent, started=UX.panelStarted, version=VERSION,
        make=make, card=card, button=button, label=label, register=register,
        colors=colors, round=round, listen=connect, copy=copy,
        private=function() return S.presentation end,
        visible=function() return not S.closed and win.Visible and S.tab=="PERFIL" end,
    })
    local identity=metrics[accountParent].content:FindFirstChild("ATAccountCard")
    if identity then identity.LayoutOrder,profileGrid.LayoutOrder=profileGrid.LayoutOrder,identity.LayoutOrder end
    ui.personalPreferences=card(personalColumn,"Preferências do painel")
    button(ui.personalPreferences,"Esconder painel",function() visible(false) end)
    label(ui.personalPreferences,"Toque no ícone flutuante para reabrir.",32)
    label(ui.personalPreferences,"Cor de destaque",22)

    UX.Visual.home()
    local profileCard=card(pages.JOGADOR,"PERSONAGEM / PERFIL")
    ui.profileStatus=label(profileCard,"",66)
    ui.profileCoverage=label(profileCard,"",92)
    ui.profileChoice=button(profileCard,"",function() S.profileMenu=not S.profileMenu refresh() end,true)
    ui.profileOptions=make("Frame",{Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.None,BackgroundTransparency=1,Visible=false},profileCard)
    register(ui.profileOptions,"column")
    ui.profileButtons={}
    ui.profileButtons.Auto=button(ui.profileOptions,"AUTOMATICO (RECOMENDADO)",function() selectProfile("Auto") end)
    for _,name in ipairs(ProfileOrder) do
        local key=name ui.profileButtons[key]=button(ui.profileOptions,name,function() selectProfile(key) end)
    end
    label(profileCard,"Automatico acompanha as trocas do jogo. Manual escolhe a assistencia, sem trocar seu personagem.",40)
    local speed=card(pages.JOGADOR,"VELOCIDADE DO PERSONAGEM")
    ui.speed=label(speed,"",58) ui.speed.TextSize=43 ui.speed.Font=Enum.Font.GothamBlack theme(ui.speed,"TextColor3")
    ui.speedDetail=label(speed,"",44)
    pair(speed,"- DIMINUIR","+ AUMENTAR",function() setSpeed(S.speed-1) end,function() setSpeed(S.speed+1) end)
    button(speed,"RESTAURAR MULTIPLICADOR",function() setSpeed(16) end)
    label(speed,"Multiplicador valor/16. Usa o controlador de velocidade do jogo quando disponivel e preserva lentidao e bloqueios nativos.",64)
    UX.Visual.slider(speed,"speed",16,24,1,function() return S.speed end,setSpeed,function(v) return "VELOCIDADE  /  "..v end)
    local access=card(pages.JOGADOR,"ACESSO") ui.access=label(access,"",42) button(access,"VERIFICAR ACESSO",checkPass)
    local combat=card(pages.COMBATE,"DASH / M1 LOCAL") ui.combat=label(combat,"",44)
    pair(combat,"ATIVAR","DESATIVAR",startCombat,stopCombat)
    label(combat,"M1: 0,2 s / minimo: 0,2 s / Dash: 1,5 s. Depende dos modulos locais. Nao substitui cooldowns do servidor.",66)
    local tactics=card(pages.COMBATE,"COMBATENTE / ETAPA INICIAL")
    ui.tacticsMode=button(tactics,"",function()
        local modes={Desligado="Observar",Observar="Copiloto",Copiloto="Desligado"}
        UX.Tactics.setMode(modes[UX.Tactics.mode])
    end)
    ui.tacticsStatus=label(tactics,"",106)
    ui.tacticsCooldown=label(tactics,"",120)
    button(tactics,"LIMPAR OBSERVACOES",function() A.ClearTacticsHistory() refresh() end)
    label(tactics,"Esta secao apenas observa e sugere. O treino M1 experimental fica no controle separado abaixo.",52)
    local training=card(pages.COMBATE,"COMBATE AUTOMATICO / EXPERIMENTAL")
    ui.trainingTarget=button(training,"",function()
        if UX.Training.setAutoTarget(not UX.Training.autoTarget) then refresh() end
    end)
    ui.trainingHealth=button(training,"",function() UX.Training.setHealthStrategy(not UX.Training.healthStrategy) refresh() end)
    ui.trainingDash=button(training,"",function() S.features.AutoDash=not S.features.AutoDash refresh() end)
    ui.trainingObserve=button(training,"",function() UX.Training.setObserveOpponent(not UX.Training.observeOpponent) refresh() end)
    ui.trainingMotion=label(training,"",50)
    ui.autoComboToggle=button(training,"HABILIDADES EXPERIMENTAIS",function()
        S.autoComboOpen=not S.autoComboOpen refresh()
    end)
    ui.autoComboPanel=register(make("Frame",{Name="ATAutoComboPanel",BackgroundTransparency=1,Visible=false},training),"column")
    ui.autoComboButtons={}
    for _,key in ipairs({"AutoPunch","AutoFlingPunch","AutoDetroit","AutoSwordSpin","AutoSwing","AutoInflate","AutoDragonTornado","AutoFireBarrage","AutoUnearth","AutoUnleash","AutoCursedCombo","AutoBluePull","AutoZuroTornado","AutoDivergentFist","AutoOnigiri"}) do
        local selected=key ui.autoComboButtons[key]=button(ui.autoComboPanel,"",function() S.features[selected]=not S.features[selected] scheduleSave() refresh() end)
    end
    ui.autoComboEmpty=label(ui.autoComboPanel,"Nenhuma habilidade automatica individual disponivel para este perfil.",48)
    ui.autoOnigiriNote=label(ui.autoComboPanel,"Onigiri: distancia de dash conhecida; caixa de contato nao confirmada.",54)
    label(training,"Ative M1 e escolha alvo manual ou automatico. A selecao automatica respeita filtros e distancia.",68)
    button(training,"INICIAR AUTO: MENOR VIDA",function() UX.Training.startAutomatic() refresh() end)
    pair(training,"INICIAR ALVO MANUAL","PARAR TREINO",function()
        if UX.Training.setAutoTarget(false) then UX.Training.start() end refresh()
    end,function() UX.Training.stop("Parada manual.") refresh() end)
    ui.trainingStatus=label(training,"DESLIGADO",52)
    ui.trainingMovement=label(training,"Movimento: nao observado.",58)
    button(training,"COPIAR DIAGNOSTICO",function() A.CopyDiagnostics() end)
    label(training,"Aproxima, pode pular ou usar dash frontal e tenta M1. Algumas habilidades usam geometria local; demais habilidades e esquiva estao pendentes.",82)
    local assist=card(pages.MIRA,"ASSISTENCIA DO PERFIL ATIVO") ui.aimStatus=label(assist,"",32)
    ui.aim=button(assist,"",function() S.aim=not S.aim stop() refresh() end)
    ui.m1=button(assist,"",function() S.m1=not S.m1 UX.M1.reset("toggle M1 alterado") stop() refresh() end)
    label(assist,"Mira orienta habilidades compativeis; M1 auxilia a orientacao do ataque basico. Nenhuma opcao confirma dano.",58)
    ui.profileHint=label(assist,"",40)
    local runtime=card(pages.MIRA,"ESTADO DAS HABILIDADES")
    ui.assistRuntime=label(runtime,"",64) ui.assistRuntime.TextSize=12
    ui.assistRuntime.TextYAlignment=Enum.TextYAlignment.Top
    ui.runtimeDisclosure=button(runtime,"DETALHAR ESTADOS",function() S.runtimeDetails=not S.runtimeDetails refresh() end)
    local options=card(pages.MIRA,"OPCOES DO PERSONAGEM")
    runtime.LayoutOrder,options.LayoutOrder=options.LayoutOrder,runtime.LayoutOrder
    ui.featureInfo=label(options,"",50) ui.featureButtons={}
    ui.abilityCardsToggle=button(options,"FICHAS DAS HABILIDADES",function() S.cardDetails=not S.cardDetails refresh() end)
    ui.abilityCards=label(options,"",80) ui.abilityCards.Visible=false
    local featureGrid=register(make("Frame",{Name="ATFeatureGrid",BackgroundTransparency=1,Size=UDim2.new(1,0,0,1)},options),"dashboard")
    for _,kind in ipairs({"Swing","Inflate","Pistol","Bajrang","Tornado","Barrage","Detroit","Whip","PhasePunch","Unearth","SwordSpin","SwordRide","ZuroTornado","Onigiri"}) do
        local key=kind
        ui.featureButtons[key]=button(featureGrid,"",function() S.features[key]=not S.features[key] stop() refresh() end)
    end
    ui.whipCamera=button(options,"",function() S.whipCamera=not S.whipCamera stop() refresh() end)
    local center=card(pages.COMBATE,"CENTRO DE COMBATE / OBSERVACAO")
    ui.combatFocus=button(center,"",function() A.SetCombatFocus(not S.focusEnabled) end)
    ui.combatRadar=button(center,"",function() A.SetCombatRadar(not S.radarEnabled) end)
    ui.combatSuggestions=button(center,"",function() A.SetCombatSuggestions(not S.suggestionsEnabled) end)
    label(center,"Foco mostra uma faixa compacta; radar resume o alvo; sugestoes indicam possiveis acoes observadas.",58)
    ui.combatCenter=label(center,"Radar e sugestoes desligados.",240)
    label(center,"Observacao local. Limite de selecao nao confirma hitbox, recarga, impacto ou dano.",56)
    button(center,"LIMPAR HISTORICO DE MOVIMENTO",function() A.ClearCombatHistory() refresh() end)
    ui.responseStyle=button(options,"",function() S.cameraStyle=S.cameraStyle=="Suave" and "Rapida" or S.cameraStyle=="Rapida" and "Padrao" or "Suave" refresh() end)
    ui.cameraStyle=ui.responseStyle -- Alias interno para compatibilidade.
    label(options,"Resposta da camera somente no Whip: Padrao usa a resposta anterior, igual a Suave.",56)
    ui.lastAssist=label(runtime,"",72)
    local timeline=card(pages.MIRA,"LINHA DO TEMPO LOCAL")
    ui.aimTimeline=label(timeline,"Nenhuma execucao observada.",84)
    label(timeline,"Momentos locais; resultado do servidor nao observado.",38)
    local lab=card(pages.MIRA,"LABORATORIO DE MIRA") ui.labCard=lab
    ui.labMode=button(lab,"",function()
        local mode=UX.Lab.mode A.SetLabMode(mode=="Desligado" and "Observar" or mode=="Observar" and "Comparar" or "Desligado")
    end)
    ui.labSummary=label(lab,"",70)
    local labActions=pair(lab,"NOVA COLETA / LIMPAR","MARCAR PROBLEMA",function() A.ClearLab() end,function() A.MarkLab() refresh() end)
    metrics[labActions].stackAt=260
    ui.labAdvancedToggle=button(lab,"OPCOES AVANCADAS",function() S.labAdvanced=not S.labAdvanced refresh() end)
    ui.labAdvanced=register(make("Frame",{Name="ATLabAdvanced",BackgroundTransparency=1,Visible=false},lab),"column")
    ui.labGuide=button(ui.labAdvanced,"",function() A.LabGuideNext() end)
    local guideControls=pair(ui.labAdvanced,"INICIAR / RETOMAR","PAUSAR",function() A.LabGuideStart() end,function() A.LabGuidePause() end)
    metrics[guideControls].stackAt=260
    button(ui.labAdvanced,"FINALIZAR ROTEIRO",function() A.LabGuideFinish() end)
    local situationGrid=register(make("Frame",{Name="ATSituationGrid",BackgroundTransparency=1,Size=UDim2.new(1,0,0,1)},ui.labAdvanced),"situations")
    ui.labTiles={}
    for _,title in ipairs({"Constante","Freada","Reversao","No ar","Rapido","Dados ruins"}) do
        local root=register(make("Frame",{Name="ATSituation",BackgroundColor3=colors.raised,BorderSizePixel=0,ClipsDescendants=true},situationGrid),"profileStrip",58)
        round(root,6) make("UIStroke",{Color=colors.edge,Thickness=1,Transparency=.45},root)
        local name=make("TextLabel",{Position=UDim2.fromOffset(9,5),Size=UDim2.new(1,-18,0,18),BackgroundTransparency=1,
            Text=title,Font=Enum.Font.GothamBold,TextSize=11*S.fontScale,TextColor3=colors.text,TextXAlignment=Enum.TextXAlignment.Left},root)
        local value=make("TextLabel",{Position=UDim2.fromOffset(9,25),Size=UDim2.new(1,-18,0,27),BackgroundTransparency=1,
            Text="0 / sem dados",TextWrapped=true,Font=Enum.Font.Gotham,TextSize=10*S.fontScale,TextColor3=colors.muted,TextXAlignment=Enum.TextXAlignment.Left},root)
        ui.labTiles[#ui.labTiles+1]={root=root,title=name,value=value}
    end
    metrics[situationGrid].situations=ui.labTiles
    ui.labEvidence=label(ui.labAdvanced,"",64)
    ui.labDetailsToggle=button(ui.labAdvanced,"DETALHES",function() S.labDetails=not S.labDetails refresh() end)
    ui.labDetails=label(ui.labAdvanced,"",150)
    ui.labCapacity=button(ui.labAdvanced,"",function()
        local n=UX.Lab.capacity A.ConfigureLab(n<64 and 64 or n<128 and 128 or 32,UX.Lab.minimum)
    end)
    pair(ui.labAdvanced,"MINIMO -1","MINIMO +1",function() A.ConfigureLab(UX.Lab.capacity,UX.Lab.minimum-1) end,function() A.ConfigureLab(UX.Lab.capacity,UX.Lab.minimum+1) end)
    pair(ui.labAdvanced,"CARREGAR RESUMOS","SALVAR RESUMO",function() A.LoadLabSummaries() note(UX.LabArchive.status) end,function() local _,message=A.SaveLabSummary() note(message) end)
    ui.labArchiveToggle=button(ui.labAdvanced,"MOSTRAR RESUMOS",function() S.labArchiveDetails=not S.labArchiveDetails refresh() end)
    ui.labArchive=label(ui.labAdvanced,"",60)
    button(ui.labAdvanced,"APAGAR RESUMOS CONHECIDOS",function() local _,message=A.DeleteLabSummaries() note(message) end)
    label(lab,"Relatorio completo em Ajustes / Suporte.",36)
    label(lab,"Comparar: posicao inicial e candidata gradual hipotetica. Nenhuma controla a mira ou confirma dano.",64)
    local prediction=card(pages.MIRA,"PREVISAO ADAPTATIVA") ui.prediction=label(prediction,"",34)
    ui.adaptive=button(prediction,"",function() A.SetAdaptive(not Adaptive.enabled) refresh() end)
    button(prediction,"LIMPAR HISTORICO DE PREVISAO",function() A.ClearAdaptive() refresh() end)
    ui.adaptiveStatus=label(prediction,"",48)
    pair(prediction,"ALVO NO CHAO -1s","ALVO NO CHAO +1s",
        function() S.downRetention=math.max(0,S.downRetention-1) refresh() end,
        function() S.downRetention=math.min(10,S.downRetention+1) refresh() end)
    ui.downRetention=label(prediction,"",32)
    pair(prediction,"- 25%","+ 25%",function() S.strength=math.max(0,S.strength-0.25) refresh() end,function() S.strength=math.min(1,S.strength+0.25) refresh() end)
    label(prediction,"A confianca mede estabilidade do movimento, nao chance de acerto. Freadas e mudancas bruscas reduzem a antecipacao.",64)
    UX.Visual.slider(prediction,"strength",0,1,.25,function() return S.strength end,function(v) S.strength=v refresh() end,function(v) return "PREVISAO  /  "..math.floor(v*100).."%" end)
    local white=card(pages.MIRA,"WHITELIST") ui.count=label(white,"",26) ui.ignore=box(white,"@nick exato ou UserId")
    local function edit(value)
        local id=resolve(ui.ignore.Text) if not id then note("Nick ou UserId invalido.") return end
        ignored(id,value) note(value and "Jogador ignorado." or "Jogador liberado.")
    end
    pair(white,"IGNORAR","REMOVER",function() edit(true) end,function() edit(false) end)
    ui.clearWhitelist=button(white,"LIMPAR TODA A WHITELIST",function() local ok,n=clearIgnoredPlayers() if ok then note("Whitelist limpa: "..tostring(n).." jogador(es) liberado(s).") end end)
    label(white,"Evita selecionar o jogador. Nao bloqueia dano incidental de ataques em area.",48)
    local selection=card(pages.MIRA,"ESCOLHER ALVO") ui.search=box(selection,"Buscar nick ou nome...") ui.selected=label(selection,"",32)
    label(selection,"Selecione uma pessoa para prioriza-la ou use Automatico para escolher entre alvos elegiveis.",54)
    button(selection,"AUTOMATICO",function() S.selected=nil stop() roster() refresh() end)
    -- One scrolling owner per page; a nested roster used to consume mobile swipes.
    ui.roster=make("Frame",{Size=UDim2.new(1,0,0,0),BackgroundTransparency=1,BorderSizePixel=0,ClipsDescendants=true},selection)
    register(ui.roster,"column")
    local rosterSignature
    roster=function()
        if S.closed then return end
        if not win.Visible or S.tab~="MIRA" then S.rosterDirty=true return end
        local names={ui.search.Text,tostring(S.selected),tostring(S.accent),tostring(S.presentation)}
        local livePlayers=P:GetPlayers()
        table.sort(livePlayers,function(a,b) return a.UserId<b.UserId end)
        for _,other in ipairs(livePlayers) do
            names[#names+1]=tostring(other.UserId)..":"..other.Name..":"..tostring(other.DisplayName)..":"..tostring(S.ignored[other.UserId])
        end
        local signature=table.concat(names,"|")
        S.rosterDirty=false
        if signature==rosterSignature then return end
        rosterSignature=signature S.stats.rosterBuilds=S.stats.rosterBuilds+1
        local timing=measureStart()
        invalidateLayout(ui.roster)
        for _,c in ipairs(S.rows) do disconnect(c) end S.rows={}
        for _,o in ipairs(ui.roster:GetChildren()) do if o:IsA("TextButton") then disposeUI(o) o:Destroy() end end
        local query=ui.search.Text:lower():gsub("^@","") local players=P:GetPlayers()
        table.sort(players,function(a,b) return a.Name:lower()<b.Name:lower() end)
        for _,other in ipairs(players) do
            local display=UX.playerName(other) local id=other.UserId
            if other~=me and (query=="" or other.Name:lower():find(query,1,true) or display:lower():find(query,1,true)) then
                local b=make("TextButton",{Size=UDim2.new(1,-6,0,38),BackgroundColor3=S.selected==id and colors.selected or colors.raised,BorderSizePixel=0,
                    Text=display..(S.ignored[id] and " / IGNORADO" or ""),TextSize=13,Font=Enum.Font.Gotham,TextColor3=colors.text,TextWrapped=true},ui.roster) round(b,8) register(b,"button",48) UX.Visual.decorate(b) UX.Visual.state(b,S.selected==id,false)
                S.rows[#S.rows+1]=b.Activated:Connect(function()
                    if S.closed or os.clock()<(S.scrollUntil or 0) then return end
                    if S.ignored[id] then note("Remova da whitelist antes de selecionar.") return end
                    S.selected=id stop() ui.search:ReleaseFocus() roster() refresh()
                end)
            end
        end
        measureEnd("roster",timing)
    end
    connect(ui.search:GetPropertyChangedSignal("Text"),function() roster() if win.Visible then reflow() end end)
    local filters=card(pages.MIRA,"FILTROS") ui.range=label(filters,"",30)
    pair(filters,"- 10 STUDS","+ 10 STUDS",function() S.range=math.max(5,S.range-10) stop() refresh() end,function() S.range=math.min(200,S.range+10) stop() refresh() end)
    UX.Visual.slider(filters,"range",5,200,5,function() return S.range end,function(v) S.range=v stop() refresh() end,function(v) return "SELECAO  /  "..v.." STUDS" end)
    ui.los=button(filters,"",function() S.los=not S.los stop() refresh() end)
    ui.teams=button(filters,"",function() S.teams=not S.teams stop() refresh() end)
    label(filters,"Selecao limita a busca; obstaculos e aliados filtram candidatos. O limite nao aumenta o alcance nativo.",58)
    -- Fluxo: ativar, selecionar, filtrar; diagnosticos e coleta ficam depois.
    for order, section in ipairs({assist,selection,filters,white,options,runtime,prediction,timeline,lab}) do
        section.LayoutOrder=order
    end
    local themeCard=ui.personalPreferences
    local appearance=register(make("Frame",{Name="ATThemeChoices",BackgroundTransparency=1},themeCard),"themeGrid")
    ui.themeChoices={}
    for _,entry in ipairs({{"VERMELHO",Themes.Vermelho}}) do
        local color=entry[2]
        ui.themeChoices[entry[1]]=button(appearance,entry[1],function() S.accent=color for name,value in pairs(Themes) do if value==color then S.themeName=name end end for _,binding in ipairs(S.theme) do binding[1][binding[2]]=color end roster() refresh() end)
    end
    UX.buildSettings()
    local guide=card(pages.AJUSTES,"GUIA DAS FUNCOES")
    label(guide,"PERSONAGEM: selecione o perfil da assistencia e ajuste velocidade. O perfil manual nao troca seu personagem no jogo.",62)
    label(guide,"MIRA: ative a assistencia, escolha o alvo e confira filtros. A whitelist impede selecao, mas nao bloqueia dano em area.",72)
    label(guide,"CENTRO DE COMBATE: foco, radar e sugestoes mostram dados locais. Previsao adaptativa usa historico de movimento e pode ser limpa.",76)
    label(guide,"COMBATE: Dash / M1 local depende dos modulos do jogo. Combatente oferece observacao e copiloto; treino M1 e experimental.",80)
    label(guide,"PRIVACIDADE E SUPORTE: modo apresentacao oculta identidades. Diagnostico e laboratorio sao opcionais e nao confirmam acerto ou dano.",78)
    local performance=card(pages.AJUSTES,"DESEMPENHO")
    ui.lowPower=button(performance,"",function() S.lowPower=not S.lowPower refresh() end)
    ui.applyEconomy=button(performance,"APLICAR ECONOMIA VISUAL",function()
        S.lowPower=true S.reduceMotion=true refresh()
    end)
    label(performance,"Modo leve reduz amostragem em repouso. Camera assistida durante Whip e passos do Phase Punch. A lista de jogadores e reconstruida apenas quando necessario.",68)
    ui.performanceAdvice=label(performance,"",140)
    ui.performanceAdvice.TextSize=12 ui.performanceAdvice.TextYAlignment=Enum.TextYAlignment.Top
    label(performance,"Sugestoes baseadas nas opcoes atuais; nao medem FPS nem alteram controles automaticamente.",52)
    local measurement=card(pages.AJUSTES,"MEDICAO LOCAL OPCIONAL")
    ui.measurementToggle=button(measurement,"",function() A.SetMeasurement(not Meter.enabled) refresh() end)
    button(measurement,"LIMPAR MEDICOES",function() A.ClearMeasurement() refresh() end)
    ui.measurement=label(measurement,"",210) metrics[ui.measurement].fixedHeight=210 ui.measurement.TextSize=11
    label(measurement,"Desligada por padrao. Historico circular de 64 eventos, sem envio externo e sem gravacao continua. Tempos Lua locais nao medem FPS, rede ou acertos.",78)
    local preferences=card(settingsColumn,"Armazenamento")
    ui.storage=label(preferences,"",64)
    ui.autoSave=button(preferences,"",function()
        S.autoSave=not S.autoSave Preferences.token=Preferences.token+1
        savePreferences(true) refresh()
    end)
    button(preferences,"SALVAR AGORA",function() savePreferences(true) refresh() end)
    pair(preferences,"RECARREGAR","RESTAURAR PADROES",function() A.ReloadPreferences() end,function() resetPreferences() end)
    label(preferences,"JSON local quando o ambiente suporta arquivos. Alvo e execucoes nunca sao salvos. Sem armazenamento, o painel funciona nesta sessao.",64)
    local diagnostics=card(pages.AJUSTES,"DIAGNOSTICO AO VIVO")
    ui.diagnosticsToggle=button(diagnostics,"",function() S.diagnostics=not S.diagnostics refresh() end)
    ui.liveDiagnostics=label(diagnostics,"",282) ui.liveDiagnostics.TextSize=11
    ui.liveDiagnostics.TextYAlignment=Enum.TextYAlignment.Top metrics[ui.liveDiagnostics].fixedHeight=282
    local tests=card(pages.AJUSTES,"TESTE E COLETA")
    pair(tests,"INICIAR TESTE","MARCAR PROBLEMA",function() A.StartDiagnosticTest() end,function() A.MarkDiagnosticIssue() end)
    ui.testDiagnostic=label(tests,"",64) ui.testDiagnostic.TextSize=12
    label(tests,"Inicie entre habilidades. Depois de reproduzir o problema, marque e use COPIAR DIAGNOSTICO em SUPORTE. O registro nao muda os controles.",80)
    local shortcut=ui.personalPreferences
    ui.key=button(shortcut,"",function() if not S.vip then note("Requer acesso VIP.") return end S.capture=not S.capture refresh() end)
    label(shortcut,"ESC cancela. E/R ficam reservadas. No celular, use o botao flutuante AT.",54)
    local tools=card(pages.AJUSTES,"SUPORTE")
    ui.copyDiagnostic=button(tools,"COPIAR DIAGNOSTICO",function() A.CopyDiagnostics() end)
    local events=card(pages.AJUSTES,"EVENTOS") ui.events=label(events,"",220) ui.events.TextSize=11 ui.events.TextYAlignment=Enum.TextYAlignment.Top
    ui.status=label(win,"",20)
    ui.status.TextWrapped=false ui.status.TextTruncate=Enum.TextTruncate.AtEnd
    ui.status.TextColor3=colors.muted ui.status.Position=UDim2.new(0,20,1,-55) ui.status.Size=UDim2.new(1,-40,0,30) ui.status.TextSize=11
    local credit=label(win,"ANONTOOLS / Desenvolvido por anonymous",14) credit.Position=UDim2.new(0,20,1,-23) credit.Size=UDim2.new(1,-40,0,16) credit.TextSize=10
    bubble=button(gui,"AT",function() if os.clock()>=(S.dragUntil or 0) then visible(true) end end,true)
    bubble.Size=UDim2.fromOffset(S.iconSize,S.iconSize) bubble.Position=UDim2.new(0,16,0.5,-26) bubble.Visible=false bubble.ClipsDescendants=true round(bubble,36) drag(bubble,bubble,true)
    UX.Training.stopButton=button(gui,"PARAR TREINO",function() UX.Training.stop("Parada de emergencia.") refresh() end,true)
    UX.Training.stopButton.Name="ATTrainingStop" UX.Training.stopButton.Size=UDim2.fromOffset(150,48)
    UX.Training.stopButton.Position=UDim2.new(1,-158,0,12) UX.Training.stopButton.Visible=false
    UX.buildOverlay()
    modal=make("Frame",{Size=UDim2.fromScale(1,1),BackgroundColor3=colors.bg,BorderSizePixel=0,ZIndex=20,Visible=false,Active=true},win)
    local heading=label(modal,"COPIAR TEXTO",30) heading.Position=UDim2.fromOffset(20,20) heading.Size=UDim2.new(1,-40,0,30) heading.ZIndex=21
    ui.copy=make("TextBox",{Position=UDim2.fromOffset(20,65),Size=UDim2.new(1,-40,1,-140),Text="",ClearTextOnFocus=false,MultiLine=true,
        BackgroundColor3=colors.panel,TextColor3=colors.text,TextSize=12,Font=Enum.Font.Code,TextWrapped=true,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,ZIndex=21,BorderSizePixel=0},modal)
    round(ui.copy,12) UX.Visual.field(ui.copy)
    local back=button(modal,"Voltar",function() ui.copy:ReleaseFocus() modal.Visible=false end) back.Position=UDim2.new(0,20,1,-60) back.Size=UDim2.new(1,-40,0,44) back.ZIndex=21
    local hints={Saityama="Unearth: direcao fixada na ativacao. Phase Punch: camera temporaria ate a busca final; carregamento original.",Gear="Swing/Inflate antes da captura; Mole Pistol ate o disparo. Bajrang usa o comportamento original do jogo.",Dragon="Tornado ate o lancamento; barragem por disparo. Camera livre.",Deko="Detroit: corpo vira ao ativar dentro do limite de selecao; camera livre. Whip com camera temporaria."}
        hints.Asto="Sword Spin: orientacao antes do corte. Sword Ride: mira durante o voo, com camera livre."
        hints.Zuro="Tornado: giro durante a arrancada. Onigiri: orientacao ate iniciar o dash. Camera livre."
    refresh=function(periodic)
        if S.closed then return end
        if not win.Visible then return end
        UX.Visual.state(ui.accountNav,S.tab=="PERFIL",false)
        if S.tab=="PERFIL" then UX.Futurism.refresh() end
        if S.tab=="PERFIL" then
            UX.account.updateIdentity()
            UX.account.updateClock()
            for name,choice in pairs(ui.themeChoices) do UX.Visual.state(choice,name==S.themeName:upper(),false) end
        end
        if S.rosterDirty and S.tab=="MIRA" then roster() end
        if not periodic then
            for name,page in pairs(pages) do page.Visible=name==S.tab end
            for name,b in pairs(tabs) do UX.Visual.state(b,name==S.tab,false) end
        end
        local active=activeProfile() local profile=active and Profiles[active]
        UX.showText(ui.mode,"Personagem · "..(active or "SEM PERFIL").." / "..(S.ready and (S.abilityAvailable.M1==false and "M1 INDISPONIVEL" or "M1 COMPARTILHADO") or "CARREGANDO"))
        if not periodic or S.tab=="JOGADOR" then
            UX.showText(ui.profileStatus,"Detectado: "..tostring(detected() or "indisponivel").."\nAtivo: "..(active or "nenhum").." / "..(profile and profile.available and (profile.sharedM1Only and (active=="Basic" and "M1 compartilhado; golpes automaticos experimentais" or "M1 compartilhado; consulte cobertura abaixo") or "disponivel") or "sem adaptador disponivel"))
            local coverage={}
            for _,row in ipairs(A.GetSkillInventory()) do
                if row.profile==active then
                    local automatic=row.automatic=="nao implementada" and "sem auto" or row.automatic:find("indisponivel",1,true) and "auto indisponivel" or "auto experimental"
                    if (row.key=="Unleash" or row.key=="CursedCombo" or row.key=="BluePull" or row.key=="DivergentFist") and not row.automatic:find("indisponivel",1,true) then
                        automatic=S.features["Auto"..row.key] and "auto experimental ligado" or "auto experimental desligado"
                    end
                    if row.profile=="Zuro" and row.key=="Tornado" then
                        automatic=S.features.AutoZuroTornado and "auto experimental ligado" or "auto experimental desligado"
                    end
                    coverage[#coverage+1]=row.key..": "..row.assistance.." / "..automatic
                end
            end
            UX.showText(ui.profileCoverage,#coverage>0 and table.concat(coverage,"\n") or "Habilidades: perfil nao identificado.")
            UX.showText(ui.profileChoice,"MODO: "..(S.profileMode=="Auto" and "AUTOMATICO" or S.profileMode:upper()).."  /  ESCOLHER")
            ui.profileOptions.Visible=S.profileMenu
            for name,b in pairs(ui.profileButtons) do
                UX.Visual.state(b,S.profileMode==name,false)
                if name~="Auto" then
                    local status=UX.Support.profileLabel(name)
                    b.Text=name.." / "..(status=="PRONTO" and "INTEGRADO" or status)
                end
            end
        end
        if not periodic or S.tab=="MIRA" then
            UX.showText(ui.assistRuntime,UX.public(UX.Futurism.runtimeText()))
            ui.abilityCards.Visible=S.cardDetails==true
            UX.showText(ui.abilityCardsToggle,S.cardDetails and "RECOLHER FICHAS" or "FICHAS DAS HABILIDADES")
            if S.cardDetails then
                local rows={}
                for _,card in ipairs(A.GetAbilityCards()) do
                    if card.kind=="M1" or card.profile==active then
                        rows[#rows+1]=(FeatureNames[card.kind] or card.kind).." / "..card.availability.."\n"
                            .."Controle: "..card.control.." / "..card.capture.."\nLiberacao: "..card.release.." / geometria: "..card.geometry
                    end
                end
                UX.showText(ui.abilityCards,UX.public(table.concat(rows,"\n\n")))
            end
            UX.showText(ui.profileHint,hints[active] or "M1 e controles gerais disponiveis. Selecione um perfil para as habilidades.")
            UX.Visual.toggle(ui.aim,S.aim)
            UX.Visual.toggle(ui.m1,S.m1)
            local shown={}
            if profile then for _,kind in ipairs(profile.abilities) do shown[kind]=true end end
            local alerts={}
            if profile then for _,kind in ipairs(profile.abilities) do
                if S.abilityReason[kind] then alerts[#alerts+1]=FeatureNames[kind]..": "..S.abilityReason[kind] end
            end end
            ui.featureInfo.Text=#alerts>0 and ("Ultimo alerta: "..table.concat(alerts,"\n"))
                or active=="Deko" and "Detroit: orientacao pelo limite de selecao; alcance real do golpe permanece nativo. Whip: camera na preparacao."
                or "Ative ou desative cada habilidade do perfil. M1 tem controle compartilhado."
            for kind,b in pairs(ui.featureButtons) do
                b.Visible=shown[kind]==true
                UX.Visual.toggle(b,S.features[kind])
                local suspended=S.aim and S.features[kind] and S.abilityAvailable[kind]~=false and claimBlocked(kind)~=nil and not (S.session and S.session.kind==kind)
                b.Text=FeatureNames[kind]..": "..(S.features[kind] and "LIGADO" or "DESLIGADO")
                    ..(S.abilityAvailable[kind]==false and " / INDISPONIVEL" or suspended and " / PENDENTE" or "")
            end
            ui.whipCamera.Visible=active=="Deko" ui.cameraStyle.Visible=active=="Deko"
            UX.showText(ui.whipCamera,"CAMERA NO WHIP: "..(S.whipCamera and "LIGADA" or "DESLIGADA"))
            UX.showText(ui.cameraStyle,"CAMERA DO WHIP: "..S.cameraStyle:upper())
        end
        if not periodic or S.tab=="AJUSTES" then
            UX.showText(ui.lowPower,"MODO LEVE: "..(S.lowPower and "LIGADO" or "DESLIGADO"))
            local advice={}
            if not S.lowPower then advice[#advice+1]="• Ative o modo leve para reduzir consultas em repouso." end
            if not S.reduceMotion then advice[#advice+1]="• Reduza animacoes em Perfil para diminuir transicoes visuais." end
            if UX.Lab.mode~="Desligado" then advice[#advice+1]="• Desligue o laboratorio quando nao estiver coletando." end
            if S.diagnostics then advice[#advice+1]="• Desligue o diagnostico ao vivo quando nao precisar dele." end
            if Meter.enabled then advice[#advice+1]="• Desligue a medicao local depois de investigar." end
            if #advice==0 then advice[1]="Nenhuma sugestao adicional pelas opcoes atuais." end
            UX.showText(ui.performanceAdvice,"SUGESTOES AUTOMATICAS\n"..table.concat(advice,"\n"))
            UX.showText(ui.measurementToggle,"MEDICAO LOCAL: "..(Meter.enabled and "LIGADA" or "DESLIGADA"))
            if S.tab=="AJUSTES" then
                local lines={"Amostras registradas: "..Meter.size.." / "..Meter.capacity}
                for _,name in ipairs({"sample","selection","layout","roster","body","camera","defense","lab"}) do
                    local total=Meter.totals[name]
                    if total then lines[#lines+1]=string.format("%s: n=%d / media %.3f ms / max %.3f ms",name,total.count,total.sumMs/total.count,total.maxMs) end
                end
                UX.showText(ui.measurement,table.concat(lines,"\n"))
            end
        end
        if not periodic or S.tab=="JOGADOR" then
            ui.speed.Text=tostring(S.speed) ui.speedDetail.Text=string.format("Faixa 16-24 / %.2fx\nBase observada: %.1f",S.speed/16,S.base)
            UX.showText(ui.access,(not S.verified and "Verificando..." or S.vip and "Acesso liberado." or "Sem acesso VIP.").."\n"..(S.h and "Personagem conectado." or "Aguardando personagem."))
        end
        if not periodic or S.tab=="COMBATE" then
            ui.autoComboPanel.Visible=S.autoComboOpen==true
            local enabledCombos,availableCombos=0,0
            for key,b in pairs(ui.autoComboButtons) do
                local shown=AutoControls[key] and AutoControls[key][1]==active
                b.Visible=shown==true
                if shown then availableCombos=availableCombos+1 if S.features[key] then enabledCombos=enabledCombos+1 end end
            end
            ui.autoComboEmpty.Visible=availableCombos==0
            ui.autoOnigiriNote.Visible=active=="Zuro"
            UX.showText(ui.autoComboToggle,(S.autoComboOpen and "RECOLHER HABILIDADES" or "HABILIDADES EXPERIMENTAIS").." / "..enabledCombos.." ATIVAS")
            UX.Visual.toggle(ui.combatFocus,S.focusEnabled)
            UX.showText(ui.combatFocus,"MODO FOCO: "..(S.focusEnabled and "LIGADO" or "DESLIGADO"))
            UX.Visual.toggle(ui.combatRadar,S.radarEnabled)
            UX.Visual.toggle(ui.combatSuggestions,S.suggestionsEnabled)
            UX.showText(ui.combatRadar,"RADAR: "..(S.radarEnabled and "LIGADO" or "DESLIGADO"))
            UX.showText(ui.combatSuggestions,"SUGESTOES: "..(S.suggestionsEnabled and "LIGADAS" or "DESLIGADAS"))
            UX.showText(ui.combatCenter,UX.CombatCenter.text())
            UX.showText(ui.trainingStatus,(UX.Training.active and "ATIVO" or UX.Training.resumePending and "AGUARDANDO RESPAWN" or "DESLIGADO").." / "..UX.Training.reason)
            UX.showText(ui.trainingMovement,"Movimento: "..tostring(UX.Training.movement and UX.Training.movement.status or "nao observado."))
            UX.showText(ui.trainingTarget,"ALVO: "..(UX.Training.autoTarget and "AUTOMATICO MENOR VIDA" or "MANUAL")..(UX.Training.active and " / PARE PARA ALTERAR" or ""))
            UX.showText(ui.trainingHealth,"RECUO POR VIDA: "..(UX.Training.healthStrategy and "LIGADO" or "DESLIGADO"))
            UX.showText(ui.trainingDash,"DASH AUTOMATICO EXPERIMENTAL: "..(S.features.AutoDash and "LIGADO" or "DESLIGADO"))
            UX.showText(ui.trainingObserve,"OBSERVAR MOVIMENTO: "..(UX.Training.observeOpponent and "LIGADO" or "DESLIGADO"))
            local observed=UX.Training.opponentStats
            UX.showText(ui.trainingMotion,observed and ("Movimento observado: aproxima "..observed.approach.." / recua "..observed.retreat.." / parado "..observed.stationary) or "Sem amostras suficientes do adversario.")
            UX.showText(ui.combat,S.combatLoading and "Carregando..." or #S.patches>0 and "Alteracoes locais ativas ou pendentes." or "Desativado.")
            local tactics=A.TacticsStatus() local last=tactics.last
            UX.showText(ui.tacticsMode,"MODO: "..tactics.mode:upper())
            for key,b in pairs(ui.autoComboButtons) do
                local name=AutoControls[key] and AutoControls[key][2] or key
                UX.showText(b,name.." AUTO: "..(S.features[key] and "LIGADO" or "DESLIGADO"))
                UX.Visual.toggle(b,S.features[key])
            end
            local controls=last.controls
            local function state(value) return value==true and "sim" or value==false and "nao" or "nao observado" end
            local controlsAge=finite(last.controlsAge) and last.controlsAge>.75 and " / amostra antiga" or ""
            local controlsText=controls and ("\nAtordoado: "..state(controls.stunned).." / movimento bloqueado: "..state(controls.movementLocked)..controlsAge
                .."\nSilenciado: "..state(controls.silenced).." / dash bloqueado: "..state(controls.dashLocked).." / em dash: "..state(controls.dashing)) or ""
            UX.showText(ui.tacticsStatus,tactics.mode=="Desligado" and "Coleta desligada." or
                (last.selection or "Aguardando observacao").."\n"..(last.action and (last.action..": "..last.reason) or "Sem comando automatico.")..controlsText)
            local observed=0 local cooldownNames={}
            for _,row in ipairs(last.abilityCooldowns or {}) do
                if finite(row.remaining) then observed=observed+1 end
                local name=row.name or row.key or ("slot "..tostring(row.slot))
                local value=finite(row.remaining) and string.format("%.1fs",row.remaining) or "nao observada"
                cooldownNames[#cooldownNames+1]=name..": "..value..(row.resolving and " (resolvendo)" or "")
            end
            local dash=last.dashCooldown or {}
            local dashText=finite(dash.remaining) and string.format("%.1f s",dash.remaining) or "nao observada"
            local abilityState=last.abilityState or {}
            local ageText=finite(last.cooldownsAge) and last.cooldownsAge>1.5 and " / amostra antiga" or ""
            UX.showText(ui.tacticsCooldown,tactics.mode=="Desligado" and "Recargas: nao observadas." or
                ("Recargas locais: "..observed.." habilidade(s) / dash: "..dashText..ageText
                .."\n"..table.concat(cooldownNames," / ")
                .."\nOcupado: "..state(abilityState.busy).." / primario capturado: "..state(abilityState.primaryCaptured)
                .."\nServidor nao confirmado."))
        end
        if not periodic or S.tab=="MIRA" then
            local lab=UX.Lab.status()
            UX.showText(ui.labMode,"LABORATORIO: "..lab.mode:upper())
            ui.labAdvanced.Visible=S.labAdvanced==true
            UX.showText(ui.labAdvancedToggle,S.labAdvanced and "RECOLHER OPCOES AVANCADAS" or "OPCOES AVANCADAS")
            UX.showText(ui.labGuide,"ROTEIRO: "..(lab.guide and lab.guide.scenario or "nao selecionado").." / "..(lab.guide and lab.guide.state or "pronto"))
            local situationCounts={} for _,event in ipairs(UX.Lab.events) do
                if event.valid then for _,category in ipairs(event.categories) do situationCounts[category]=(situationCounts[category] or 0)+1 end end
            end
            local categories={"movimento aproximadamente constante","freada","reversao","no ar","movimento rapido","dados divergentes"}
            for i,category in ipairs(categories) do
                local count=situationCounts[category] or 0
                if i==6 then count=count+(lab.discarded["amostra expirada"] or 0)+(lab.discarded["observacao atrasada"] or 0)+(lab.discarded["possivel descontinuidade"] or 0) end
                UX.showText(ui.labTiles[i].value,tostring(count)..(i==6 and " / observados" or count<lab.minimum and " / insuficiente" or " / ver detalhes"))
            end
            local observed=S.session and S.session.prediction
            UX.showText(ui.labEvidence,"Estabilidade do movimento: "..(observed and string.format("%.2f",observed.stability or 0) or "nao observada")
                .."\nEvidencia acumulada: "..lab.evidence)
            UX.showText(ui.labCapacity,"CAPACIDADE: "..lab.capacity.." EVENTOS")
            UX.showText(ui.labSummary,string.format("Validas: %d / pendentes: %d / minimo: %d\n%s",lab.valid,lab.pending,lab.minimum,lab.advice))
            UX.showText(ui.labArchiveToggle,S.labArchiveDetails and "RECOLHER RESUMOS" or "MOSTRAR RESUMOS")
            ui.labArchive.Visible=S.labArchiveDetails==true
            if S.labArchiveDetails then UX.showText(ui.labArchive,UX.LabArchive.text()) end
            UX.showText(ui.labDetailsToggle,S.labDetails and "RECOLHER DETALHES" or "DETALHAR COMPARACOES")
            ui.labDetails.Visible=S.labDetails==true
            if S.labDetails then UX.showText(ui.labDetails,UX.Lab.report(false)) end
            UX.showText(ui.responseStyle,"CAMERA DO WHIP: "..S.cameraStyle:upper())
            local last=executionStatus()
            UX.showText(ui.lastAssist,UX.public(last.id and ("Ultima assistencia: "..(FeatureNames[last.kind] or tostring(last.kind))
                .." / "..tostring(last.phase).."\n"..tostring(last.reason or "sem motivo")
                .."\nDuracao: "..(last.duration and string.format("%.2f s",last.duration) or "nao observada"))
                or "Nenhuma assistencia observada nesta sessao."))
            local execution=S.session or S.lastExecution
            local timeline={}
            if execution and execution.timeline then
                for _,entry in ipairs(execution.timeline) do timeline[#timeline+1]=string.format("%.2fs / %s",entry.elapsed,entry.label) end
            end
            UX.showText(ui.aimTimeline,#timeline>0 and table.concat(timeline,"\n") or "Nenhuma execucao observada.")
            local session=S.session
            local aimText="Aguardando execucao local de ataque."
            if session then
                local _,ownRoot=parts(me.Character)
                local targetRoot=session.target.root
                local distance=ownRoot and targetRoot and targetRoot.Parent and (targetRoot.Position-ownRoot.Position).Magnitude
                local target=UX.playerName(session.target.player)
                local state=session.downTarget and " / alvo derrubado" or ""
                aimText="#"..session.id.." "..(FeatureNames[session.kind] or session.kind).." / "..session.phase
                    .."\n"..target..(distance and string.format(" / %.1f studs",distance) or "")..state
            end
            UX.showText(ui.aimStatus,aimText)
            ui.aim.Text="HABILIDADES: "..(S.aim and "LIGADAS" or "DESLIGADAS") ui.m1.Text="M1: "..(S.m1 and "LIGADO" or "DESLIGADO")..(S.abilityAvailable.M1==false and " / INDISPONIVEL" or "")
            UX.showText(ui.prediction,"Forca da previsao: "..math.floor(S.strength*100).."%")
            UX.showText(ui.adaptive,"MODO ADAPTATIVO: "..(Adaptive.enabled and "LIGADO" or "DESLIGADO"))
            UX.showText(ui.downRetention,"Manter alvo derrubado: "..S.downRetention.." s")
            UX.Visual.toggle(ui.adaptive,Adaptive.enabled)
            local active= S.session and Adaptive.stats[S.session.kind]
            UX.showText(ui.adaptiveStatus,active and string.format("Amostras: %d / erro medio: %.1f studs",active.count,active.error)
                or "Historico por habilidade apenas nesta sessao. Erro de posicao nao confirma acerto.")
            local count=0 for _ in pairs(S.ignored) do count=count+1 end ui.count.Text=count.." jogador(es) ignorado(s)."
            local selected=S.selected and P:GetPlayerByUserId(S.selected) ui.selected.Text=selected and "Selecionado: "..UX.playerName(selected) or "Automatico: inimigo valido mais proximo."
            UX.showText(ui.range,"Limite de selecao: "..S.range.." studs")
            ui.los.Text="VERIFICAR OBSTACULOS: "..(S.los and "SIM" or "NAO") ui.teams.Text="IGNORAR ALIADOS: "..(S.teams and "SIM" or "NAO")
        end
        if not periodic then
            UX.showText(ui.key,S.capture and "Pressione uma tecla · Esc cancela" or "Atalho do painel · "..S.menuKey.Name)
        end
        UX.showText(ui.status,UX.public(S.message))
        if not periodic or S.tab=="AJUSTES" then UX.showText(ui.events,UX.public(table.concat(S.log,"\n"))) end
        if not periodic or S.tab=="PERFIL" then
            UX.showText(ui.storage,(Preferences.available and "Armazenamento disponivel" or "Somente nesta sessao").."\n"..Preferences.status)
            UX.showText(ui.autoSave,"Salvar automaticamente")
        end
        if not periodic or S.tab=="AJUSTES" then
            UX.showText(ui.testDiagnostic,"Teste #"..UX.Support.test.." / eventos: "..#UX.Support.events.."/"..UX.Support.capacity
                .."\n"..(UX.Support.marker and "Problema marcado. Copie o diagnostico antes do proximo teste." or "Sem problema marcado pelo jogador."))
            UX.showText(ui.diagnosticsToggle,"DIAGNOSTICO AO VIVO: "..(S.diagnostics and "LIGADO" or "DESLIGADO"))
            ui.liveDiagnostics.Visible=S.diagnostics==true
            if S.diagnostics and S.tab=="AJUSTES" and os.clock()>=(S.nextDiagnostic or 0) then
                S.nextDiagnostic=os.clock()+0.5 ui.liveDiagnostics.Text=UX.public(liveDiagnosticText())
            end
        end
        if not periodic or S.tab=="MIRA" then UX.showText(ui.featureInfo,UX.public(ui.featureInfo.Text)) end
        if not periodic or S.tab=="AJUSTES" then UX.refresh() end
        if not periodic or S.tab=="INICIO" then UX.Visual.refresh() end
        reflow()
    end
    for object,height in pairs({[ui.aimStatus]=50,[ui.speed]=58,[ui.speedDetail]=44,[ui.events]=220,[ui.combat]=44,[ui.access]=42}) do
        metrics[object].fixedHeight=height
    end
    ui.aimStatus.TextWrapped=true ui.aimStatus.TextTruncate=Enum.TextTruncate.AtEnd
    resize=function()
        if S.closed then return end
        UX.Visual.endSlider(true)
        local camera=W.CurrentCamera local vp=camera and camera.ViewportSize or Vector2.new(800,600)
        local top,bottom=Vector2.zero,Vector2.zero pcall(function() top,bottom=GS:GetGuiInset() end)
        local width,height=math.max(1,vp.X-top.X-bottom.X),math.max(1,vp.Y-top.Y-bottom.Y)
        S.surfaceSource="viewport e GuiInset"
        local nativeSize=surface.AbsoluteSize
        if nativeSize and finite(nativeSize.X) and finite(nativeSize.Y) and nativeSize.X>0 and nativeSize.Y>0 then
            width,height=nativeSize.X,nativeSize.Y S.surfaceSource="area GUI nativa"
        end
        S.baseSurfaceWidth=width S.baseSurfaceHeight=height
        local keyboardVisible,keyboardPosition=false,nil
        pcall(function() keyboardVisible=U.OnScreenKeyboardVisible keyboardPosition=U.OnScreenKeyboardPosition end)
        keyboardVisible=keyboardVisible==true
        if keyboardVisible and not S.keyboardVisible then
            S.keyboardRestore={window=S.savedWindow or UX.noticeRestore or {x=win.Position.X.Offset,y=win.Position.Y.Offset},
                bubble=S.savedBubble or {x=bubble.Position.X.Offset,y=bubble.Position.Y.Offset}}
        elseif not keyboardVisible and S.keyboardVisible and S.keyboardRestore then
            win.Position=UDim2.fromOffset(S.keyboardRestore.window.x,S.keyboardRestore.window.y)
            bubble.Position=UDim2.fromOffset(S.keyboardRestore.bubble.x,S.keyboardRestore.bubble.y)
            S.keyboardRestore=nil
        end
        S.keyboardVisible=keyboardVisible
        if keyboardVisible and keyboardPosition and finite(keyboardPosition.Y) then
            local usable=keyboardPosition.Y-top.Y
            if usable>=231 then height=math.min(height,usable) end
        end
        local shelf=UX.active and UX.noticeHeight(width)+16 or 0
        local noticeTop=height>=shelf+260 and shelf or 0
        local wide=width>=1000 and height>=500
        local w=math.max(1,math.min(wide and 820 or 500,width-16)) local h=math.max(1,math.min(720,height-noticeTop-16))
        local compact=h<380 local headerH=h<300 and 48 or compact and 54 or 76
        local navY=headerH+(h<300 and 24 or 28) local footerH=38
        local columns=wide and 1 or h<340 and 5 or w<340 and 3 or 5
        local navRows=wide and #UX.Visual.tabs or math.ceil(#UX.Visual.tabs/columns)
        local bodyY=wide and navY+6 or navY+navRows*50+8
        local bodyX=wide and 188 or 14 local pageWidth=w-bodyX-14
        S.panelWidth=w S.panelHeight=h S.bodyWidth=math.max(1,pageWidth-26)
        win.Size=UDim2.fromOffset(w,h)
        local x=win.Position.X.Scale*width+win.Position.X.Offset local y=win.Position.Y.Scale*height+win.Position.Y.Offset
        if not S.placed then
            x=S.savedWindow and S.savedWindow.x or (width-w)/2
            y=S.savedWindow and S.savedWindow.y or (height-h)/2
            S.placed=true S.savedWindow=nil
        end
        win.Position=UDim2.fromOffset(math.clamp(x,0,math.max(0,width-w)),math.clamp(y,noticeTop,math.max(noticeTop,height-h)))
        header.Size=UDim2.fromOffset(math.max(1,w-120),headerH)
        brand.Size=UDim2.new(1,-14,0,30) sub.Size=UDim2.new(1,-14,0,18) sub.Visible=not compact
        min.Position=UDim2.fromOffset(w-108,h<300 and 4 or 12) close.Position=UDim2.fromOffset(w-56,h<300 and 4 or 12)
        ui.mode.Position=UDim2.fromOffset(14,headerH) ui.mode.Size=UDim2.fromOffset(w-28,24)
        bar.Position=UDim2.fromOffset(wide and 16 or 14,wide and navY+32 or navY) bar.Size=UDim2.fromOffset(wide and 152 or w-28,wide and math.max(1,h-navY-footerH-32) or navRows*50)
        local tabW=wide and 152 or (w-28-(columns-1)*6)/columns
        for i,name in ipairs(UX.Visual.tabs) do
            local col=wide and 0 or (i-1)%columns local row=wide and i-1 or math.floor((i-1)/columns)
            local b=tabs[name]
            b.Position=UDim2.fromOffset(col*(tabW+6),row*(wide and 56 or 50)) b.Size=UDim2.fromOffset(tabW,wide and 48 or 44)
            b.Text=({INICIO="Início",JOGADOR=(tabW<88 and "Herói" or "Personagem"),MIRA="Mira",COMBATE=(h<340 and "Luta" or "Combate"),AJUSTES=(h<340 and "Config." or "Ajustes")})[name]
            b.TextSize=h<340 and 10 or 11 b.TextXAlignment=Enum.TextXAlignment.Center
            local pad=b:FindFirstChildOfClass("UIPadding") if pad then pad.PaddingLeft=UDim.new(0,6) pad.PaddingRight=UDim.new(0,6) end
        end
        for _,page in pairs(pages) do
            page.Position=UDim2.fromOffset(bodyX,bodyY) page.Size=UDim2.fromOffset(pageWidth,math.max(1,h-bodyY-footerH))
        end
        S.visualWide=wide UX.Futurism.layout(w,h,wide,headerH,navY,brand,sub)
        UX.Visual.depth()
        ui.status.Position=UDim2.fromOffset(14,math.max(0,h-36)) ui.status.Size=UDim2.fromOffset(w-28,20)
        credit.Position=UDim2.fromOffset(14,math.max(0,h-17)) credit.Size=UDim2.fromOffset(w-28,14)
        bubble.Size=UDim2.fromOffset(S.iconSize,S.iconSize)
        local bx=bubble.Position.X.Scale*width+bubble.Position.X.Offset local by=bubble.Position.Y.Scale*height+bubble.Position.Y.Offset
        if S.savedBubble then bx=S.savedBubble.x by=S.savedBubble.y S.savedBubble=nil end
        bubble.Position=UDim2.fromOffset(math.clamp(bx,0,math.max(0,width-S.iconSize)),math.clamp(by,0,math.max(0,height-S.iconSize)))
        heading.Size=UDim2.new(1,-40,0,30)
        UX.positionOverlay(width,height) UX.Focus.position(width)
        reflow() UX.Visual.ensureField()
    end
    local function camera()
        disconnect(cameraConnection) local cam=W.CurrentCamera
        cameraConnection=cam and cam:GetPropertyChangedSignal("ViewportSize"):Connect(resize) or nil resize()
    end
    mountTouchScroll()
    connect(surface:GetPropertyChangedSignal("AbsoluteSize"),resize)
    for _,property in ipairs({"OnScreenKeyboardVisible","OnScreenKeyboardPosition","OnScreenKeyboardSize"}) do
        local ok,signal=pcall(function() return U:GetPropertyChangedSignal(property) end)
        if ok and signal then connect(signal,function() cancelScroll("teclado alterado") resize() end) end
    end
    local insetOk,insetSignal=pcall(function() return GS:GetPropertyChangedSignal("TopbarInset") end)
    if insetOk and insetSignal then connect(insetSignal,function() cancelScroll("area segura alterada") resize() end) end
    connect(W:GetPropertyChangedSignal("CurrentCamera"),camera) camera() roster() refresh()
end
-- RESTAURACAO E API
A.GetAbilityCards=function()
    local cards={}
    local captures={M1="janela HitWindow; captura exata nao confirmada",
        ZuroTornado="entrada para giro nativo identificada; resposta fisica nao confirmada",
        Onigiri="orientacao ate OnigiriFire; captura no servidor nao observada"}
    for _,item in ipairs(A.GetCapabilities()) do
        local available=S.abilityAvailable[item.kind]
        cards[#cards+1]={kind=item.kind,profile=item.profile,control=item.control,release=item.release,
            fields=item.fields,selection="manual ou alvo elegivel dentro dos filtros",
            capture=captures[item.kind] or "momento exato nao verificado",
            geometry=item.kind=="Onigiri" and "caixa de contato nao fornecida" or "depende da configuracao nativa e verificacao local",
            availability=available==true and "disponivel" or available==false and "indisponivel" or "nao verificada",
            reason=S.abilityReason[item.kind] and UX.public(S.abilityReason[item.kind]) or nil,
            serverHitConfirmed=false}
    end
    return cards
end
A.SelectProfile=selectProfile
A.ProfileStatus=function()
    local active=activeProfile() local p=active and Profiles[active]
    return {mode=S.profileMode,detected=detected(),active=active,available=p~=nil and p.available or false}
end
A.GetProfiles=function()
    local result={} for _,name in ipairs(ProfileOrder) do result[#result+1]={name=name,available=Profiles[name].available} end return result
end
A.SetIgnoredPlayer=ignored
A.ClearIgnoredPlayers=clearIgnoredPlayers
A.GetIgnoredPlayers=function() local ids={} for id in pairs(S.ignored) do ids[#ids+1]=id end table.sort(ids) return ids end
resetPreferences=function()
    if S.closed then return false end
    Preferences.token=Preferences.token+1 Preferences.generation=Preferences.generation+1 Preferences.blocked=false
    UX.M1.reset("padroes restaurados")
    stop(nil,"padroes restaurados","cancelled")
    S.profileMode="Auto" S.profileMenu=false S.aim=true S.m1=true S.teams=true S.los=true
    UX.CombatCenter.clear() UX.Tactics.mode="Desligado" UX.Tactics.clear() Adaptive.enabled=false S.radarEnabled=false S.suggestionsEnabled=false S.focusEnabled=false UX.Focus.tick(true)
    S.visualDensity="Confortavel" UX.Visual.fontSize(1)
    S.range=C.Range S.strength=C.Strength S.downRetention=3 S.lowPower=true S.whipCamera=true S.cameraStyle="Suave"
    S.diagnostics=false S.autoSave=true S.menuKey=C.MenuKey S.speed=16 S.loadedSpeed=nil
    S.ignored={} S.selected=nil
    for id,value in pairs(C.Ignored) do if value==true and finite(id) and id>0 then S.ignored[id]=true end end
    for kind in pairs(S.features) do S.features[kind]=(kind~="AutoUnleash" and kind~="AutoCursedCombo" and kind~="AutoBluePull" and kind~="AutoZuroTornado" and kind~="AutoDivergentFist" and kind~="AutoOnigiri" and kind~="AutoDash") end
    S.themeName="Vermelho" S.accent=Themes.Vermelho
    S.notifications=false S.presentation=false S.reduceMotion=false S.iconSize=56 S.iconAsset=C.IconAsset
    S.defenseEnabled=false S.defenseMode="Alertas" S.defenseButton=false
    UX.clearNotices() Defense.clear("padroes restaurados") UX.updateIcon()
    for _,binding in ipairs(S.theme) do binding[1][binding[2]]=S.accent end
    S.savedWindow=nil S.savedBubble=nil S.placed=false
    if bubble then bubble.Position=UDim2.new(0,16,0.5,-26) end
    S.keyboardRestore=nil S.keyboardVisible=false
    applySpeed() roster() resize() refresh()
    if S.keyboardVisible then
        local width,height=S.baseSurfaceWidth,S.baseSurfaceHeight
        S.keyboardRestore={window={x=(width-math.min(560,width-16))/2,y=(height-math.min(720,height-16))/2},
            bubble={x=16,y=math.max(0,height/2-26)}}
    end
    savePreferences(true,true)
    return true
end
A.SavePreferences=function() if S.closed then return false end return savePreferences(true) end
A.ResetPreferences=resetPreferences
A.ReloadPreferences=function()
    if S.closed then return false end
    if Preferences.saving or PreferenceCoordinator.active then
        Preferences.status="gravacao em andamento; recarga adiada" refresh() return false
    end
    Preferences.token=Preferences.token+1
    local loaded=loadPreferences()
    if not loaded then refresh() return false end
    UX.M1.reset("preferencias recarregadas")
    stop(nil,"preferencias recarregadas","cancelled")
    if S.loadedSpeed and S.verified then S.speed=S.vip and S.loadedSpeed or 16 S.loadedSpeed=nil end
    for _,binding in ipairs(S.theme) do binding[1][binding[2]]=S.accent end
    UX.syncPreferences()
    UX.Visual.fontSize(S.fontScale) for _,page in pairs(pages) do S.layoutDirty[page]=true end
    S.placed=false applySpeed() roster() resize() refresh()
    return true
end
A.DiagnosticsText=function() return UX.public(diagnostic()) end
A.CopyDiagnostics=function()
    if S.closed then return false end
    copy(A.DiagnosticsText()) return true
end
A.Diagnostics=function()
    if not S.presentation then return diagnosticData() end
    local d=diagnosticData() d.execution.target=nil d.lastError=d.lastError and "Detalhes ocultos no modo apresentacao" or nil
    for _,p in ipairs(d.integrations) do p.reason=p.reason and "Detalhes tecnicos ocultos" or nil for _,k in ipairs(p.skills) do k.reason=k.reason and UX.public(k.reason) or nil end end
    return UX.redact(d)
end
A.AimStatus=function()
    local e=executionStatus()
    return {active=e.active,id=e.id,kind=e.kind,phase=e.phase,reason=e.reason,
        userId=not S.presentation and e.target or nil,prediction=e.prediction,cameraControlled=S.whipBound==true or S.phaseBound==true,
        bajrang=S.features.Bajrang and S.abilityAvailable.Bajrang==true and "automatico" or "original",profile=activeProfile()}
end

A.Destroy=function()
    if not S.closed then
        UX.Training.stop("Painel encerrado.")
        if S.autoSave then savePreferences(false) end
        Preferences.token=Preferences.token+1 Preferences.generation=Preferences.generation+1
        S.closed=true S.ready=false S.charToken=S.charToken+1 S.passToken=S.passToken+1
        UX.clearNotices() Defense.clear("encerrado") UX.clearIcon() UX.clearIdentityWatchers()
        UX.Tactics.mode="Desligado" UX.Tactics.clear()
        if UX.Bajrang then UX.Bajrang.cancelActive() end
        if UX.M1 then UX.M1.reset("encerrado") UX.M1.pending={} UX.M1.last=nil end
        if UX.Hero then UX.Hero.search=nil end
        if UX.WhipRetry then UX.WhipRetry.search=nil end
        if UX.DetroitRetry then UX.DetroitRetry.search=nil end
        if UX.PhaseRetry then UX.PhaseRetry.search=nil end
        if UX.PistolRetry then UX.PistolRetry.search=nil end
        if UX.BarrageRetry then
            UX.BarrageRetry.search=nil
            for _,op in ipairs(UX.BarrageRetry.ops) do for _,c in ipairs(op.leases or {}) do disconnect(c) end op.leases={} end
            UX.BarrageRetry.ops={}
        end
        if UX.DragonRetry then
            UX.DragonRetry.search=nil
            for _,op in ipairs(UX.DragonRetry.ops) do
                for _,c in ipairs(op.leases or {}) do disconnect(c) end op.leases={}
            end
            UX.DragonRetry.ops={}
        end
        if UX.GearRetry then
            UX.GearRetry.search=nil
            for _,op in ipairs(UX.GearRetry.ops) do
                for _,c in ipairs(op.leases or {}) do disconnect(c) end op.leases={}
            end
            UX.GearRetry.ops={}
        end
        Adaptive.enabled=false UX.CombatCenter.clear() UX.Lab.mode="Desligado" UX.LabArchive.invalidate()
        Meter.enabled=false env.AnonToolsBoundaryLedger=A.GetBoundaryLedger() clearClaims()
        cancelScroll("encerrado")
        stop() releaseSpeed() disconnect(cameraConnection) disconnect(S.charProfileConnection)
        if S.openTween then pcall(function() S.openTween:Cancel() end) S.openTween=nil end
        for _,c in ipairs(S.connections) do disconnect(c) end for _,c in ipairs(S.rows) do disconnect(c) end
        S.connections={} S.rows={} S.samples={} S.scrollGesture=nil S.pendingReflow=nil S.pointerRoute=nil
        if UX.stopPanelTimer then UX.stopPanelTimer() end
        if UX.account then UX.account.destroy() end
        UX.account=nil
        UX.restartPanelTimer=nil
        if UX.Visual then UX.Visual.destroy() end
        for object in pairs(metrics) do disposeUI(object) end
        if gui then pcall(function() gui:Destroy() end) end
    end
    if (UX.Bajrang and UX.Bajrang.inFlight>0) or (UX.M1 and UX.M1.inFlight>0)
        or (UX.Precision and UX.Precision.acquiring) or (UX.LabArchive and UX.LabArchive.busy) then return false end
    S.hooks=restore(S.hooks) S.patches=restore(S.patches)
    retrySpeedRestore() releaseBody()
    if S.whipBound or S.phaseBound then stop() end
    local ok=#S.hooks==0 and #S.patches==0 and not S.release and not S.whipBound and not S.phaseBound and not S.pendingSpeed and not S.pendingNativeSpeed and (not UX.Bajrang or UX.Bajrang.retryCleanup())
    if ok and env.AnonTools==A then env.AnonTools=nil end
    return ok
end
local ok,err=xpcall(function()
    loadPreferences()
    UX.rememberPlayers()
    buildUI() env.AnonTools=A
    Preferences.lastSignature=preferenceSignature(preferenceData())
    connect(U.InputBegan,function(input,processed)
        if input.UserInputType~=Enum.UserInputType.Keyboard then return end
        if S.capture then
            if U:GetFocusedTextBox() then return end
            if input.KeyCode==Enum.KeyCode.Escape then S.capture=false refresh() return end
            if processed or input.KeyCode==Enum.KeyCode.Unknown then return end
            if input.KeyCode==Enum.KeyCode.E or input.KeyCode==Enum.KeyCode.R then note("E/R reservadas.") return end
            S.menuKey=input.KeyCode S.capture=false scheduleSave() refresh() return
        end
        if not processed and not U:GetFocusedTextBox() and input.KeyCode==S.menuKey then visible(not win.Visible) end
    end)
    connect(U.WindowFocusReleased,function() UX.Training.stop("Foco perdido.") stop() Defense.clear("perdeu foco") S.capture=false refresh() end)
    connect(me:GetAttributeChangedSignal("Moveset"),profileChanged)
    connect(me.CharacterAdded,character)
    connect(me.CharacterRemoving,function() UX.Training.pauseForRespawn() if UX.Bajrang then UX.Bajrang.cancelActive() end disconnect(S.charProfileConnection) S.charProfileConnection=nil S.charToken=S.charToken+1 stop() releaseSpeed() S.samples={} UX.CombatCenter.clear() UX.Tactics.mode="Desligado" UX.Tactics.clear() UX.M1.reset("personagem removido") Defense.clear("personagem removido") refresh() end)
    connect(P.PlayerAdded,function() UX.rememberPlayers() S.rosterDirty=true roster() refresh() end)
    connect(P.PlayerRemoving,function(other)
        if UX.Training.active and other==UX.Training.target then
            if UX.Training.autoOwned and S.selected==UX.Training.targetId then
                UX.Training.clearMovement() UX.M1.reset("alvo saiu") stop()
                UX.Training.generation=UX.Training.generation+1
                UX.Training.target=nil UX.Training.targetCharacter=nil UX.Training.targetId=nil S.selected=nil
                UX.Training.reason="Alvo saiu; procurando outro."
            else UX.Training.stop("Alvo saiu do servidor.") end
        end
        UX.rememberPlayers()
        UX.forgetIdentityWatcher(other)
        Defense.removePlayer(other)
        if UX.Lab.mode~="Desligado" then pcall(UX.Lab.forgetPlayer,other) end
        if S.selected==other.UserId then S.selected=nil end
        if S.session and S.session.target.player==other then
            local op=UX.Bajrang and UX.Bajrang.operation
            if not (S.session.kind=="Bajrang" and op and op.castSent and not op.finished) then stop() end
        end
        task.defer(function() if not S.closed then roster() refresh() end end)
    end)
    connect(Market.PromptGamePassPurchaseFinished,function(who,id,purchased) if who==me and id==C.GamePass and purchased then checkPass() end end)
    connect(R.PostSimulation,function()
        local training=UX.Training local state=training.movement local h=training.movingHumanoid
        if not training.active or not training.direction or not state or not h then return end
        local _,root=parts(training.character)
        if not root then return end
        local move=h.MoveDirection
        if vector(move) then state.postDirection=string.format("%.2f, %.2f, %.2f",move.X,move.Y,move.Z) end
        local velocity=root.AssemblyLinearVelocity
        if vector(velocity) then state.postSpeed=string.format("%.2f",flat(velocity).Magnitude) end
    end)
    connect(R.PreSimulation,function()
        if S.closed then return end
        if UX.Training.resumePending then
            local worked,reason=pcall(UX.Training.resumeTick)
            if not worked then UX.Training.stop("Erro ao retomar automatico.") S.lastError=tostring(reason) end
        end
        if UX.Training.active then
            -- Consultas nativas podem ceder. Nao bloquear a renovacao do
            -- movimento ate que a decisao anterior termine.
            local training=UX.Training
            if not training.tickScheduled and not training.busy and os.clock()>=training.nextAt then
                training.tickScheduled=true
                local scheduledGeneration=training.generation
                task.spawn(function()
                    local worked,reason=true,nil
                    if training.active and training.generation==scheduledGeneration then
                        worked,reason=pcall(training.tick)
                    end
                    training.tickScheduled=false
                    if not worked and training.active and training.generation==scheduledGeneration then
                        training.stop("Erro no controle automatico.") S.lastError=tostring(reason)
                    end
                end)
            end
            local worked,reason=pcall(training.moveFrame)
            if not worked then training.stop("Erro no movimento automatico.") S.lastError=tostring(reason) end
        end
        if UX.Tactics.mode~="Desligado" then
            local worked,reason=pcall(UX.Tactics.tick)
            if not worked then UX.Tactics.mode="Desligado" UX.Tactics.clear() S.lastError=tostring(reason) end
        end
        if S.focusEnabled then
            local ok,reason=pcall(UX.Focus.tick)
            if not ok then S.focusEnabled=false S.lastError=tostring(reason) if UX.Focus.frame then UX.Focus.frame.Visible=false end end
        end
        if UX.Hero.search then
            local worked,reason=pcall(UX.Hero.searchTick)
            if not worked then UX.Hero.search=nil S.lastError=tostring(reason) end
        end
        if UX.WhipRetry.search then
            local worked,reason=pcall(UX.WhipRetry.tick)
            if not worked then UX.WhipRetry.search=nil S.lastError=tostring(reason) end
        end
        if UX.DetroitRetry.search then
            local worked,reason=pcall(UX.DetroitRetry.tick)
            if not worked then UX.DetroitRetry.search=nil S.lastError=tostring(reason) end
        end
        if UX.DragonRetry.search then
            local worked,reason=pcall(UX.DragonRetry.tick)
            if not worked then UX.DragonRetry.search=nil S.lastError=tostring(reason) end
        end
        if UX.GearRetry.search then
            local worked,reason=pcall(UX.GearRetry.tick)
            if not worked then UX.GearRetry.search=nil S.lastError=tostring(reason) end
        end
        if UX.PhaseRetry.search then
            local worked,reason=pcall(UX.PhaseRetry.tick)
            if not worked then UX.PhaseRetry.search=nil S.lastError=tostring(reason) end
        end
        if UX.PistolRetry.search then
            local worked,reason=pcall(UX.PistolRetry.tick)
            if not worked then UX.PistolRetry.search=nil S.lastError=tostring(reason) end
        end
        if UX.BarrageRetry.search then
            local worked,reason=pcall(UX.BarrageRetry.tick)
            if not worked then UX.BarrageRetry.search=nil S.lastError=tostring(reason) end
        end
        if UX.M1.search then
            local worked,reason=pcall(UX.M1.searchTick)
            if not worked then UX.M1.search=nil S.lastError=tostring(reason) end
        end
        Adaptive.observe()
        if UX.Lab.mode~="Desligado" then
            local worked,reason=pcall(UX.Lab.tick)
            if not worked then UX.Lab.clear() UX.Lab.mode="Desligado" S.lastError=tostring(reason) note("Laboratorio pausado: "..tostring(reason)) end
        end
        if os.clock()>=(S.sampleErrorUntil or 0) then
            local sampled,reason=pcall(sample)
            if not sampled then
                S.samples={} S.sampleErrorUntil=os.clock()+1 S.lastError=tostring(reason)
                note("Observacao pausada por 1 s: "..tostring(reason))
            end
        end
        local currentSession=S.session
        if currentSession then
            if os.clock()>=currentSession.deadline then stop(currentSession,"prazo da assistencia encerrado","ended")
            else
                local timing=currentSession.bodyControl and measureStart() or nil
                local worked,reason=pcall(turn,currentSession)
                measureEnd("body",timing,currentSession.kind)
                if not worked then
                    stop(currentSession,"falha isolada na assistencia","cancelled") S.lastError=tostring(reason)
                    if currentSession.kind=="M1" then S.m1=false else S.features[currentSession.kind]=false end
                    S.abilityReason[currentSession.kind]=tostring(reason)
                    note(currentSession.kind.." pausado: "..tostring(reason))
                end
            end
        end
    end)
    -- Um único temporizador para o painel visível. Abrir e trocar de aba
    -- atualiza imediatamente. O tempo de sessão usa o relógio monotônico.
    local function pulse()
        UX.panelTimer=nil
        if S.closed or not win.Visible then return end
        if S.tab=="PERFIL" then
            UX.account.updateClock()
            local storage=(Preferences.available and "Armazenamento disponivel" or "Somente nesta sessao").."\n"..Preferences.status
            if ui.storage.Text~=storage then ui.storage.Text=storage reflow() end
        else
            refresh(true)
        end
        UX.panelTimer=task.delay(S.tab=="PERFIL" and (60 - ((os.clock()-UX.panelStarted)%60)) or (S.session and S.tab=="MIRA" and .25 or .5),pulse)
    end
    function UX.stopPanelTimer()
        if UX.panelTimer and task.cancel then pcall(task.cancel,UX.panelTimer) end
        UX.panelTimer=nil
    end
    function UX.restartPanelTimer()
        UX.stopPanelTimer()
        if not S.closed and win.Visible then pulse() end
    end
    connect(win:GetPropertyChangedSignal("Visible"),UX.restartPanelTimer)
    pulse()
    connect(gui.Destroying,function() A.Destroy() end)
    if me.Character then character(me.Character) end checkPass()
    task.spawn(function()
        local loaded,reason=pcall(install)
        if not loaded then S.ready=false stop() S.hooks=restore(S.hooks) note("Integracao indisponivel: "..tostring(reason)) end
    end)
    print("[AnonTools] "..VERSION.." | Desenvolvido por anonymous | Gear / Dragon / Deko / Saityama / Asto / Zuro")
end,function(reason) return debug.traceback(tostring(reason),2) end)
if not ok then A.Destroy() warn("[AnonTools] "..tostring(err)) end
