local addonName = ...
local T = { version = "1.0.17", modules = {}, db = {}, errors = {}, farmItems = {}, farmByID = {} }
_G.Tranquility = T
local catalog = {
    {"Recruitment", "Recruitment", "Guildless WHO results, manual greetings and invite commands."},
    {"Auctions", "Auction opportunities", "Record asking prices and compare daily lows; sources and ignore list."},
    {"Loot", "Loot journal", "Remember dungeon, open-world and roll observations."},
    {"Dungeon", "Dungeon pressure", "Local tank / healer statistics; party report on click."},
    {"Summons", "Summons", "Zone-aware party list; one physical click per ritual."},
    {"Regions", "Region samples", "Keep manually collected WHO population samples."},
    {"Gear", "Gear snapshots", "Nearby party ilvl after three matching scans; manual target snapshots."},
    {"Phases", "Phase hints", "Compare regional channel labels with a guildmate."},
    {"DB", "Reference database", "Optional Classic gathering routes and item sources."},
    {"Info", "Help and settings", "Getting started, privacy, module controls and diagnostics."},
}
T.catalog = catalog
function T.Public(value)
    if issecretvalue and issecretvalue(value) then return nil end
    return value
end
function T.Text(value)
    value = T.Public(value)
    return type(value) == "string" and value or nil
end
function T:Notify(message)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff60d6c8Tranquility:|r " .. tostring(message)) end
end
function T:Fault(module, message)
    table.insert(self.errors, 1, module .. ": " .. tostring(message))
    while #self.errors > 20 do table.remove(self.errors) end
end
function T:RegisterObservedEvent(frame, event, owner)
    -- Only public, passive events. Never subscribe to restricted combat-log events.
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then return false end
    if owner~="Core"and not frame.tranquilityGuarded then
        frame.tranquilityGuarded=true;local native=frame.SetScript
        frame.SetScript=function(f,kind,handler)
            if (kind=="OnEvent"or kind=="OnUpdate")and handler then
                native(f,kind,function(...)if TranquilityAccess and TranquilityAccess:Allowed()then return handler(...)end end)
            else native(f,kind,handler)end
        end
    end
    local ok, err = pcall(frame.RegisterEvent, frame, event)
    if not ok then self:Fault(owner, "Unavailable event " .. event .. ": " .. tostring(err)) end
    return ok
end
function T:Register(id, module, savedKey, init)
    self.modules[id] = { object = module, savedKey = savedKey, init = init, ready = false }
end
function T:Initialize(id)
    if not TranquilityAccess or not TranquilityAccess:Allowed()then return end
    local record = self.modules[id]
    if not record or record.ready then return end
    if record.savedKey then
        local variable = "Tranquility" .. id .. "DB"
        if type(_G[variable]) ~= "table" then _G[variable] = {} end
        self.db[record.savedKey] = _G[variable]
    end
    local ok, err = pcall(function() if record.init then record.init(record.object) end end)
    record.ready = ok
    if not ok then self:Fault(id, err) end
end
function T:OpenModule(id)
    if not TranquilityAccess or not TranquilityAccess:Require()then return end
    if id=="Summons" and InCombatLockdown and InCombatLockdown() then self:Notify("Summon controls can be opened after combat. The dashboard can still be closed or switched."); return end
    local record = self.modules[id]
    if not record or not record.ready then self:Notify("Enable Tranquility " .. id .. " in the character-selection AddOns menu, then reload."); return end
    local object = record.object
    local ok, err = pcall(function()
        if object.Show then object:Show()
        else
            if not object.frame then object:CreateUI() end
            object.frame:Show()
            if object.Refresh then object:Refresh() end
        end
    end)
    if not ok then self:Fault(id, err); self:Notify("Could not open " .. id .. ". See Help and settings for diagnostics.") end
end
function T:FarmSource(id)
    if self.loot and self.loot.db and self.loot.db.items[id] then return self.loot:SourceSummary(id) end
    return "Source unknown. Enable Tranquility DB for reference routes or Loot to record observations."
end
function T:Prepare(box, command)
    box:SetText(command); box:SetFocus(); box:HighlightText(0, -1)
end
function T:Show()
    if not TranquilityAccess or not TranquilityAccess:Require()then return end
    local UI = self.featureUI
    if not self.frame then
        local f = UI.Panel("TranquilityHome", "TRANQUILITY / GUILD TOOLKIT", 1180, 715)
        self.frame = f
        UI.Label(f, "Open a tool below. Automatic feature switches are on the right.\nYour data stays local; recruitment and messaging always require your own actions.", 22, -55, 730, 40)
        self.moduleLabels = {}
        for i, item in ipairs(catalog) do
            local y = -108 - (i-1)*46
            UI.Button(f, item[2], 22, y, 200, function() self:OpenModule(item[1]) end)
            self.moduleLabels[item[1]] = UI.Label(f, "", 238, y-3, 515, 40)
        end
        UI.Button(f,"PvP command center",22,-646,355,function()if self.defense then self.defense:Show()else self:Notify("Enable Tranquility: PvP in the AddOns menu.")end end)
        UI.Button(f,"Flight Path Finder",396,-646,360,function()if _G.FlightPathFinder then FlightPathFinder:Show()else self:Notify("Enable Flight Path Finder in AddOns, then /fpf.")end end)
        UI.Button(f,"Profession finder",778,-646,370,function()self:OpenModule("LFP")end)
        self.footer = UI.Label(f, "", 22, -585, 730, 55)
        UI.Button(f,"Uber summons requests",22,-558,200,function()
            if _G.Uber then _G.Uber:Show()else self:Notify("Enable the standalone Uber addon, then /uber.")end
        end)
        UI.Button(f,"Tranquility guild LFG",238,-558,250,function()
            if _G.TranquilityLFG then _G.TranquilityLFG:Show()else self:Notify("Enable TranquilityLFG, then /tqlfg.")end
        end)
        UI.Button(f,"Tradesman & guild jobs",506,-558,250,function()if self.work then self.work:Show()end end)
    end
    for _, item in ipairs(catalog) do
        local module = self.modules[item[1]]
        self.moduleLabels[item[1]]:SetText((module and module.ready and "|cff72d9acLoaded|r — " or "|cffaaaaaaDisabled|r — ") .. item[3])
    end
    self.footer:SetText("/tranq or /tq opens this menu. Version " .. self.version ..
        "\nUse Help and settings for instructions and local data controls.")
    if self.BuildQuickControls and self.quickPanel then self:BuildQuickControls();self:RefreshQuickControls()end
    self.frame:Show()
end
local function launcherNumber(n)
    return not(issecretvalue and issecretvalue(n))and type(n)=='number'and n==n and n~=math.huge and n~=-math.huge
end
-- Keep the entire launcher outside the map, including on enlarged minimaps.
local function minimapRimOffset(angle)
 local function number(v)return not(issecretvalue and issecretvalue(v))and type(v)=='number'and v==v and v~=math.huge and v~=-math.huge end
 local function size(method)
  if type(method)=='function'then local ok,value=pcall(method,Minimap);if ok and number(value)and value>0 and value<=10000 then return value end end
  return 140
 end
 if not number(angle)then angle=0 end
 local radians=math.rad(angle%360);local x,y=math.cos(radians),math.sin(radians)
 -- 28px includes half the largest launcher diagonal plus clear space.
 local rx,ry=size(Minimap.GetWidth)/2+28,size(Minimap.GetHeight)/2+28
 if type(GetMinimapShape)=='function'then
  local ok,shape=pcall(GetMinimapShape)
  if ok and not(issecretvalue and issecretvalue(shape))and shape=='SQUARE'then local factor=1/math.max(math.abs(x),math.abs(y));x,y=x*factor,y*factor end
 end
 return x*rx,y*ry
end

function T:PositionLauncher()
    if not self.launcher or not Minimap then return end
    local angle=TranquilityDB and TranquilityDB.launcherAngle
    if not launcherNumber(angle)then angle=145 end
    local x,y=minimapRimOffset(angle);self.launcher:ClearAllPoints();self.launcher:SetPoint('CENTER',Minimap,'CENTER',x,y)
end
function T:RefreshLauncherEmblem()
    local b=self.launcher;if not b then return end
    local stamp=GetServerTime()
    if b.emblemAt and stamp-b.emblemAt<30 then return end;b.emblemAt=stamp
    local info
    if C_GuildInfo and type(C_GuildInfo.GetGuildTabardInfo)=='function'then
        local ok,value=pcall(C_GuildInfo.GetGuildTabardInfo,'player')
        if ok and not(issecretvalue and issecretvalue(value))and type(value)=='table'then info=value end
    end
    local drawn=info and type(SetLargeGuildTabardTextures)=='function'and pcall(SetLargeGuildTabardTextures,'player',b.emblem,b.badge,b.border,info)
    if not drawn then
        b.emblem:SetTexture('Interface\\GuildFrame\\GuildLogo-NoLogo');b.emblem:SetTexCoord(0,1,0,1);b.emblem:SetVertexColor(1,1,1)
        b.badge:SetVertexColor(.16,.19,.23);b.border:SetVertexColor(.7,.75,.8)
    end
end
function T:EnsureLauncher()
    if self.launcher then
        if TranquilityAccess and TranquilityAccess:Allowed()and not(TranquilityDB and TranquilityDB.hideLauncher)then self.launcher:Show();self:RefreshLauncherEmblem()else self.launcher:Hide()end
        return
    end
    if not TranquilityAccess or not TranquilityAccess:Allowed()or not TranquilityDB or TranquilityDB.hideLauncher or not Minimap then return end
    local b=CreateFrame('Button','TranquilityLauncher',Minimap);self.launcher=b
    b:SetSize(32,32);b:SetFrameStrata('MEDIUM');b:RegisterForClicks('LeftButtonUp');b:RegisterForDrag('LeftButton');b:EnableMouse(true)
    b.badge=b:CreateTexture(nil,'BACKGROUND');b.border=b:CreateTexture(nil,'ARTWORK');b.emblem=b:CreateTexture(nil,'OVERLAY')
    for _,texture in ipairs({b.badge,b.border})do texture:SetPoint('TOP',b,'TOP',0,0);texture:SetSize(32,32);texture:SetTexture('Interface\\GuildFrame\\GuildFrame')end
    b.badge:SetTexCoord(.63183594,.69238281,.61914063,.74023438);b.border:SetTexCoord(.63183594,.69238281,.74414063,.86523438)
    b.emblem:SetPoint('TOP',b,'TOP',0,-2);b.emblem:SetSize(26,30)
    b:SetScript('OnClick',function()if b.dragged then b.dragged=false;return end;T:Show()end)
    b:SetScript('OnDragStart',function()
        b.dragged=true
        b:SetScript('OnUpdate',function()
            if not GetCursorPosition or not Minimap.GetCenter or not Minimap.GetEffectiveScale then return end
            local x,y=GetCursorPosition();local cx,cy=Minimap:GetCenter();local scale=Minimap:GetEffectiveScale()
            if not launcherNumber(x)or not launcherNumber(y)or not launcherNumber(cx)or not launcherNumber(cy)or not launcherNumber(scale)or scale<=0 then return end
            local dx,dy=x/scale-cx,y/scale-cy;if dx==0 and dy==0 then return end
            local angle=math.atan2 and math.atan2(dy,dx)or(dx==0 and(dy>0 and math.pi/2 or -math.pi/2)or math.atan(dy/dx)+(dx<0 and math.pi or 0))
            TranquilityDB.launcherAngle=math.deg(angle);T:PositionLauncher()
        end)
    end)
    local function stop()b:SetScript('OnUpdate',nil)end
    b:SetScript('OnDragStop',stop);b:SetScript('OnHide',stop)
    b:SetScript('OnEnter',function()
        T:RefreshLauncherEmblem()
        if GameTooltip then GameTooltip:SetOwner(b,'ANCHOR_LEFT');GameTooltip:SetText('Tranquility');GameTooltip:AddLine('Click: open guild toolkit\nDrag: move around minimap',.4,.85,1,true);GameTooltip:Show()end
    end)
    b:SetScript('OnLeave',function()if GameTooltip then GameTooltip:Hide()end end)
    self:PositionLauncher();self:RefreshLauncherEmblem()
    if Minimap.HookScript then Minimap:HookScript('OnSizeChanged',function()T:PositionLauncher()end)end
end

local events = CreateFrame("Frame")
for _, event in ipairs({"ADDON_LOADED", "PLAYER_LOGIN", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN"}) do T:RegisterObservedEvent(events, event, "Core") end
events:SetScript("OnEvent", function(_, event, name, action)
    if event == "ADDON_LOADED" then
        if name == addonName then
            TranquilityDB = type(TranquilityDB) == "table" and TranquilityDB or {}
            TranquilityDB.schema = 1
        else
            local id = type(name) == "string" and name:match("^Tranquility_(.+)$")
            if id then T:Initialize(id) end
        end
    elseif event == "PLAYER_LOGIN" then
        if not TranquilityAccess then return end
        if not TranquilityAccess:Allowed()then if not(TranquilityDB and TranquilityDB.security and TranquilityDB.security.accessClosed)then TranquilityAccess:Require()end;return end
        T:EnsureLauncher()
    elseif type(name) == "string" and name:match("^Tranquility") then
        T:Fault(name, event .. " " .. tostring(action))
        if T.layers and T.layers.readInProgress then T.layers:Settings().blockedAPI = tostring(action) end
        -- Do not retry, bypass or suppress Blizzard's warning.
    end
end)
SLASH_TRANQUILITY1 = "/tranq"
SLASH_TRANQUILITY2 = "/tq"
SlashCmdList.TRANQUILITY = function(text)
    local code=(text or ""):match("^%s*verify%s+(%x+)%s*$");if code and T.work then T.work:SubmitVerification(code);TranquilityAccess:Require();return end
    if not TranquilityAccess or not TranquilityAccess:Require()then return end
    local key = (text or ""):lower():match("^%s*(%S+)")
    if key=="jobs"or key=="work"then if T.work then T.work:Show()end
    elseif key=="flights"or key=="flightpaths"then if _G.FlightPathFinder then FlightPathFinder:Show()else T:Notify("Enable Flight Path Finder in AddOns.")end
    elseif key=="defense"or key=="pvp"then if T.defense then T.defense:Show()else T:Notify("Enable Tranquility: PvP in the AddOns menu.")end
    elseif key == "lfp" then T:OpenModule("LFP")
    elseif key == "radar" then if T.defense and T.defense.ShowRadar then T.defense:ShowRadar()else T:Notify("Enable Tranquility: PvP in AddOns.")end
    elseif key == "map" then self.guildMap:Show()
    elseif key == "settings" then T:ShowRecruitSettings()
    elseif key == "help" then T:OpenModule("Info")
    elseif key then
        for _, item in ipairs(catalog) do if item[1]:lower() == key then T:OpenModule(item[1]); return end end
        T:Show()
    else T:Show() end
end
