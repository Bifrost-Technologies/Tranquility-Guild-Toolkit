-- Read-only guild launcher overview. No WHO queries, chat or stored movement history.
local T,A=Tranquility,TranquilityAccess
local O={dirty=true,raceCache={},zoneOffset=0};T.guildOverview=O
local function public(v)return A:Public(v)end
local function read(fn,...)return A:Read(fn,...)end
local function number(v,lo,hi)v=public(v);return type(v)=='number'and v==v and v>=lo and v<=hi end
local function text(v,max)v=public(v);if type(v)=='string'and v~=''then return v:sub(1,max or 200)end end
local function safe(v)return (v or ''):gsub('|','||')end
local function now()return GetTime()end
local CLASS={WARRIOR={.78,.61,.43},MAGE={.25,.78,.92},ROGUE={1,.96,.41},DRUID={1,.49,.04},HUNTER={.67,.83,.45},SHAMAN={0,.44,.87},PRIEST={1,1,1},WARLOCK={.53,.53,.93},PALADIN={.96,.55,.73},DEATHKNIGHT={.77,.12,.23},MONK={0,1,.6},DEMONHUNTER={.64,.19,.79},EVOKER={.2,.58,.5}}
local RACE={Human={.35,.65,1},Dwarf={.9,.55,.22},NightElf={.65,.45,.95},Gnome={1,.55,.8},Draenei={.3,.9,.95},Orc={.85,.3,.22},Scourge={.65,.75,.35},Tauren={.65,.45,.3},Troll={.2,.75,.6},BloodElf={1,.75,.2},Goblin={.4,.85,.25},Worgen={.5,.6,.75},Pandaren={.75,.85,.8}}
local PALETTE={{.4,.8,.95},{.95,.55,.4},{.65,.5,.95},{.4,.85,.55},{.95,.75,.35},{.95,.5,.8},{.5,.65,.85},{.65,.85,.4}}
function O:Color(kind,key)
 if key=='Unknown'then return {.38,.43,.49}end
 if kind=='class'then local c=RAID_CLASS_COLORS and RAID_CLASS_COLORS[key];if c then return {c.r,c.g,c.b}end;return CLASS[key]or {.6,.68,.75}end
 if RACE[key]then return RACE[key]end
 local h=0;for i=1,#key do h=(h*31+key:byte(i))%65521 end;return PALETTE[h%#PALETTE+1]
end
function O:Race(guid,live)
 if not guid then return 'Unknown','Unknown'end
 local cached=self.raceCache[guid]
 local r=live and live[guid]
 if not r and cached and now()-cached.at<60 then return cached.name,cached.key end
 if not r and type(GetPlayerInfoByGUID)=='function'then local values={pcall(GetPlayerInfoByGUID,guid)};if values[1]then r={name=text(values[4]),key=text(values[5])}end end
 r=r or {};r={name=r.name or 'Unknown',key=r.key or r.name or 'Unknown',at=now()};self.raceCache[guid]=r
 return r.name,r.key
end
local function sortedGroups(map)
 local list={};for _,g in pairs(map)do table.sort(g.members,function(a,b)return a.name<b.name end);list[#list+1]=g end
 table.sort(list,function(a,b)return a.count==b.count and a.name<b.name or a.count>b.count end);return list
end
function O:ReadNews()
 local api=C_GuildInfo or {};local get=api.GetGuildNewsInfo or GetGuildNewsInfo
 if type(get)~='function'then return 'Guild news is not exposed by this client. Check the MOTD and guild description for announcements.'end
 local n=read(GetNumGuildNews);n=number(n,0,10000)and math.min(n,30)or 30
 local lines={}
 for i=1,n do
  local r={pcall(get,i)};if not r[1]or public(r[2])==nil then break end
  local who,what,header
  if type(public(r[2]))=='table'then local v=r[2];who,what,header=text(v.whoText,200),text(v.whatText,1500),public(v.isHeader)
  else who,what=text(r[3],200),text(r[4],1500)end
  if not header and(who or what)then lines[#lines+1]=(who and who..' — 'or '')..(what or 'Guild activity; further detail is unavailable.')end
 end
 return #lines>0 and table.concat(lines,'\n\n')or 'No readable guild news is currently available.'
end
function O:Snapshot()
 local model={total=0,online=0,knownRaces=0,classes={},races={},zones={},reported=0};local seen,guids,live={},{},{}
 local units={'player'};for i=1,4 do units[#units+1]='party'..i end
 for i=1,40 do units[#units+1]='raid'..i end
 for _,unit in ipairs(units)do
  local guid=text(read(UnitGUID,unit));if guid and type(UnitRace)=='function'then local r={pcall(UnitRace,unit)};if r[1]and text(r[2])then live[guid]={name=text(r[2]),key=text(r[3])}end end
 end
 local count=read(GetNumGuildMembers);count=number(count,0,2000)and math.floor(count)or 0;model.reported=count
 local function add(map,key,label,row,allZones)
  local g=map[key]
  if not g and not allZones then local count=0;for _ in pairs(map)do count=count+1 end;if count>=63 then key,label='Other','Other';g=map[key]end end
  if not g then g={key=key,name=label,count=0,online=0,members={}};map[key]=g end
  g.count=g.count+1;g.online=g.online+(row.online and 1 or 0);g.members[#g.members+1]=row
 end
 for i=1,count do
  if type(GetGuildRosterInfo)=='function'then
   local r={pcall(GetGuildRosterInfo,i)};local name=r[1]and text(r[2]);local key=name and A:Key(name)
   if name and not seen[key]then
    seen[key]=true;local guid=text(r[18]);if guid then guids[guid]=true end
    local race,raceKey=self:Race(guid,live)
    local class,classKey=text(r[6])or 'Unknown',text(r[12])
    if not classKey then
     for token,label in pairs(LOCALIZED_CLASS_NAMES_MALE or {})do if label==class then classKey=token;break end end
     local english=class:gsub('%s',''):upper();if not classKey and CLASS[english]then classKey=english end
    end
    classKey=classKey or 'Unknown'
    local row={name=name,level=number(r[5],1,255)and r[5]or nil,class=class,classKey=classKey,race=race,raceKey=raceKey,zone=text(r[7])or 'Location unavailable',online=public(r[10])==true}
    model.total=model.total+1;model.online=model.online+(row.online and 1 or 0);model.knownRaces=model.knownRaces+(raceKey~='Unknown'and 1 or 0)
    add(model.classes,classKey,class,row);add(model.races,raceKey,race,row)
    if row.online then add(model.zones,row.zone,row.zone,row,true)end
   end
  end
 end
 for guid in pairs(self.raceCache)do if not guids[guid]then self.raceCache[guid]=nil end end
 model.classes=sortedGroups(model.classes);model.races=sortedGroups(model.races);model.zones=sortedGroups(model.zones)
 model.guild=text(read(GetGuildInfo,'player'))or 'Guild overview'
 local api=C_GuildInfo or {}
 model.motd=text(read(api.GetMOTD or GetGuildRosterMOTD),16000)or 'No readable message of the day is available.'
 model.description=text(read(api.GetInfoText or GetGuildInfoText),16000)or 'No readable guild description is available.'
 model.news=self:ReadNews();model.at=now();self.model=model;self.dirty=false;return model
end
-- Whole wedges guarantee even small categories have a visible, hoverable segment.
function O:Allocate(groups,total)
 local sum=0
 for _,g in ipairs(groups)do local exact=total>0 and g.count/total*120 or 0;g.units=math.max(1,math.floor(exact));g.remainder=exact-math.floor(exact);sum=sum+g.units end
 while sum>120 do local best;for _,g in ipairs(groups)do if g.units>1 and(not best or g.units>best.units)then best=g end end;if not best then break end;best.units=best.units-1;sum=sum-1 end
 while sum<120 and #groups>0 do local best;for _,g in ipairs(groups)do if not best or g.remainder>best.remainder then best=g end end;best.units=best.units+1;best.remainder=best.remainder-1;sum=sum+1 end
 local start=0;for _,g in ipairs(groups)do g.start=start;start=start+g.units;g.finish=start end
 return groups
end
function O:Hit(x,y)
 local radius=math.sqrt(x*x+y*y);if radius>140 or radius>=68 and radius<=74 or not self.model then return end
 local kind=radius<68 and 'race'or 'class';local groups=kind=='class'and self.model.classes or self.model.races
 local angle=math.atan2 and math.atan2(x,y)or(x==0 and(y>=0 and 0 or math.pi)or math.atan(x/y)+(y<0 and math.pi or 0))
 local unit=(angle%(2*math.pi))/(2*math.pi)*120
 for _,g in ipairs(groups)do if unit>=g.start and unit<g.finish then return kind,g end end
end
function O:Details(kind,g)
 if g.details then return g.details end
 local lines={'Online: '..g.online..'   Offline: '..(g.count-g.online)}
 if kind=='race'and g.key=='Unknown'then lines[#lines+1]='Race is unavailable from this client\'s native character cache.'end
 if kind~='zone'then
  local split={};for _,m in ipairs(g.members)do local label=kind=='class'and m.race or m.class;split[label]=(split[label]or 0)+1 end
  local keys={};for label in pairs(split)do keys[#keys+1]=label end;table.sort(keys)
  lines[#lines+1]=kind=='class'and 'Race breakdown' or 'Class breakdown'
  for _,label in ipairs(keys)do lines[#lines+1]=safe(label)..' — '..split[label]end
 end
 lines[#lines+1]='Members (scroll for more)'
 for _,m in ipairs(g.members)do
  lines[#lines+1]=safe(m.name)..' · '..(m.level or '?')..' '..safe(m.class)..' · '..(m.online and 'Online'or 'Offline')
  lines[#lines+1]='   '..safe(m.race)..' · '..(m.online and safe(m.zone)or 'Location not counted while offline')
 end
 g.details=lines;return lines
end
function O:Tooltip(kind,g,owner)
 if not g then self:HideTooltip();return end
 self.hovered=owner
 if not self.tip then
  local tip=CreateFrame('Frame',nil,UIParent,'BackdropTemplate');self.tip=tip;tip:SetFrameStrata('TOOLTIP');tip:SetClampedToScreen(true);tip:EnableMouse(true);tip:EnableMouseWheel(true)
  tip:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=12});tip:SetBackdropColor(.015,.035,.055,.99)
  tip.title=T.featureUI.Label(tip,'',14,-14,570,24);tip.stats=T.featureUI.Label(tip,'',14,-42,570,24);tip.rows={}
  for i=1,14 do tip.rows[i]=T.featureUI.Label(tip,'',14,-72-(i-1)*21,570,21)end
  tip.footer=T.featureUI.Label(tip,'',14,-372,570,20)
  tip:SetScript('OnEnter',function()tip.inside=true end);tip:SetScript('OnLeave',function()tip.inside=false;self.leaveAt=now()end)
  tip:SetScript('OnMouseWheel',function(_,delta)self:ScrollTooltip(delta)end)
  tip:SetScript('OnUpdate',function()
   if not self.frame:IsShown()or not A:Allowed()then self:HideTooltip();return end
   if not tip.inside and not self.hovered and now()-(self.leaveAt or now())>.25 then self:HideTooltip()end
  end)
 end
 local tip=self.tip
 if tip.group~=g or tip.kind~=kind then tip.group=g;tip.kind=kind;tip.offset=0 end
 local denominator=kind=='zone'and self.model.online or self.model.total
 tip.title:SetText((kind=='class'and 'Class: 'or kind=='race'and 'Race: 'or 'Zone: ')..safe(g.name))
 tip.stats:SetText(('%d members · %.1f%% of %s'):format(g.count,denominator>0 and g.count/denominator*100 or 0,kind=='zone'and 'online roster'or 'available roster'))
 tip.lines=self:Details(kind,g);tip:ClearAllPoints();tip:SetPoint('TOPRIGHT',owner,'TOPLEFT',-8,0);self:ScrollTooltip(0);tip:Show()
end
function O:ScrollTooltip(delta)
 local tip=self.tip;if not tip or not tip.lines then return end
 tip.offset=math.max(0,math.min(math.max(0,#tip.lines-14),(tip.offset or 0)-delta))
 local n=math.min(14,#tip.lines)
 for i,row in ipairs(tip.rows)do if i<=n then row:SetText(tip.lines[tip.offset+i]);row:Show()else row:Hide()end end
 tip:SetSize(610,106+n*21);tip.footer:ClearAllPoints();tip.footer:SetPoint('TOPLEFT',14,-80-n*21)
 tip.footer:SetText(#tip.lines>14 and(('%d–%d of %d · Mouse wheel to scroll'):format(tip.offset+1,tip.offset+n,#tip.lines))or '')
end
function O:HideTooltip()if self.tip then self.tip:Hide();self.tip.group=nil;self.tip.inside=false end;if self.chart then self.chart.key=nil end;self.hovered=nil end
function O:Leave()self.hovered=nil;self.leaveAt=now()end
local function card(parent,title,x,y,w)
 local f=CreateFrame('Frame',nil,parent,'BackdropTemplate');f:SetPoint('TOPLEFT',x,y);f:SetSize(w,100)
 f:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=10});f:SetBackdropColor(.025,.065,.09,.95);f:SetBackdropBorderColor(.1,.3,.4,1)
 f.heading=T.featureUI.Label(f,title,16,-14,w-32,24);f.heading:SetTextColor(.25,.85,1)
 f.content=T.featureUI.Label(f,'',16,-46,w-32,60);return f
end
function O:DrawPie()
 local model=self.model;self:Allocate(model.classes,model.total);self:Allocate(model.races,model.total)
 self.chartEmpty:SetShown(model.total==0)
 for ring,groups in ipairs({model.classes,model.races})do
  local index=1
  for _,g in ipairs(groups)do local c=self:Color(ring==1 and 'class'or 'race',g.key)
   for unit=g.start,g.finish-1 do local tex=self.slices[ring][index];tex:SetVertexColor(c[1],c[2],c[3],1);tex:SetRotation(-math.rad(unit*3+1.5));tex:Show();index=index+1 end
  end
  for i=index,120 do self.slices[ring][i]:Hide()end
 end
 local legend={};for _,g in ipairs(model.classes)do local c=self:Color('class',g.key);legend[#legend+1]=('|cff%02x%02x%02x%s|r %d'):format(math.floor(c[1]*255),math.floor(c[2]*255),math.floor(c[3]*255),safe(g.name),g.count)end
 self.legend:SetText(table.concat(legend,'  ·  '));self.coverage:SetText(('Outer: classes · Inner: races\nRace data: %d/%d known; uncached identities remain Unknown. Hover a segment for details.'):format(model.knownRaces,model.total))
end
function O:DrawZones()
 local zones=self.model.zones;self.zoneOffset=math.max(0,math.min(math.max(0,#zones-10),self.zoneOffset))
 for i,row in ipairs(self.zoneRows)do local g=zones[self.zoneOffset+i];row.group=g
  if g then row.text:SetText(('%d. %s'):format(self.zoneOffset+i,safe(g.name)));row.count:SetText(tostring(g.count));row:Show()else row:Hide()end
 end
 self.zoneFooter:SetText(#zones==0 and 'No online locations available.'or(('%d online · %d zones%s'):format(self.model.online,#zones,#zones>10 and ' · Scroll list' or '')))
end
function O:Render()
 local m=self.model;self.heading:SetText(safe(m.guild));self.stats:SetText(('%d online  /  %d available roster members  ·  %d reported by client'):format(m.online,m.total,m.reported))
 local y=-90
 for _,item in ipairs({{self.motd,m.motd},{self.description,m.description},{self.news,m.news}})do
  local f,value=item[1],item[2];f:ClearAllPoints();f:SetPoint('TOPLEFT',24,y);f.content:SetText(value);f.content:SetHeight(20)
  local height=f.content:GetStringHeight();height=number(height,0,20000)and height or 60
  f.content:SetHeight(math.max(36,height+4));f:SetHeight(62+math.max(36,height+4));y=y-f:GetHeight()-16
 end
 self:DrawPie();self:DrawZones();self.frame:SetHeight(math.max(940,-y+16))
 if T.dashboard and T.dashboard.current==self.frame then T.dashboard.body:SetHeight(self.frame:GetHeight()+8)end
 self:HideTooltip()
end
function O:Refresh(force)
 if not self.frame or not self.frame:IsShown()or not A:Allowed()then return end
 if not force and self.lastRead and now()-self.lastRead<5 then return end
 self.lastRead=now();self:Snapshot();self:Render()
end
function O:RequestRefresh()
 if not A:Allowed()or self.requested and now()-self.requested<30 then return end
 self.requested=now();local api=C_GuildInfo or {};read(api.GuildRoster or GuildRoster);read(api.QueryGuildNews or QueryGuildNews);self:Refresh(true)
end
function O:Create()
 if self.frame then return self.frame end
 local f=CreateFrame('Frame',nil,UIParent);self.frame=f;f:SetSize(900,940)
 self.heading=T.featureUI.Label(f,'Guild overview',24,-12,650,32);self.heading:SetTextColor(.25,.85,1)
 self.stats=T.featureUI.Label(f,'',24,-52,850,26)
 T.featureUI.Button(f,'Refresh guild data',700,-12,176,function()self:RequestRefresh()end)
 self.motd=card(f,'MESSAGE OF THE DAY',24,-90,524);self.description=card(f,'ABOUT THE GUILD',24,-220,524);self.news=card(f,'GUILD NEWS',24,-440,524)
 self.dynamics=card(f,'GUILD DYNAMICS',572,-90,304);self.dynamics:SetHeight(500);self.dynamics.content:Hide()
 local chart=CreateFrame('Frame',nil,f);self.chart=chart;chart:SetPoint('TOPLEFT',584,-142);chart:SetSize(280,280);chart:EnableMouse(true);chart:EnableMouseWheel(true)
 self.slices={{},{}}
 for ring=1,2 do for i=1,120 do local tex=chart:CreateTexture(nil,'ARTWORK',nil,ring==1 and 0 or 2);tex:SetPoint('CENTER');tex:SetSize(ring==1 and 280 or 136,ring==1 and 280 or 136);tex:SetTexture('Interface\\AddOns\\Tranquility\\OverviewSlice');self.slices[ring][i]=tex end end
 local separator=chart:CreateTexture(nil,'ARTWORK',nil,1);separator:SetPoint('CENTER');separator:SetSize(148,148);separator:SetTexture('Interface\\AddOns\\Tranquility\\OverviewDisc');separator:SetVertexColor(.025,.065,.09,1)
 self.chartEmpty=T.featureUI.Label(chart,'Waiting for roster',65,-120,150,40)
 self.legend=T.featureUI.Label(f,'',590,-438,268,90);self.coverage=T.featureUI.Label(f,'',590,-536,268,50)
 chart:SetScript('OnEnter',function()chart.inside=true end);chart:SetScript('OnLeave',function()chart.inside=false;chart.key=nil;self:Leave()end)
 chart:SetScript('OnMouseWheel',function(_,delta)self:ScrollTooltip(delta)end)
 chart:SetScript('OnUpdate',function(_,elapsed)
  if not chart.inside then return end;chart.elapsed=(chart.elapsed or 0)+elapsed;if chart.elapsed<.05 then return end;chart.elapsed=0
  local x,y
  if type(GetCursorPosition)~='function'then return end
  local ok,a,b=pcall(GetCursorPosition);x,y=ok and public(a),ok and public(b)
  local cx,cy=chart:GetCenter();local scale=chart:GetEffectiveScale()
  if not number(x,0,100000)or not number(y,0,100000)or not number(cx,-100000,100000)or not number(cy,-100000,100000)or not number(scale,.01,100)then return end
  local kind,g=self:Hit(x/scale-cx,y/scale-cy);local key=g and kind..':'..g.key
  if key~=chart.key then chart.key=key;self:Tooltip(kind,g,chart)end
 end)
 self.zones=card(f,'ONLINE LOCATIONS · MOST FIRST',572,-608,304);self.zones:SetHeight(300);self.zones.content:Hide();self.zones:EnableMouseWheel(true)
 self.zoneRows={}
 for i=1,10 do local row=CreateFrame('Button',nil,self.zones);row:SetPoint('TOPLEFT',14,-46-(i-1)*21);row:SetSize(276,21)
  row.text=T.featureUI.Label(row,'',0,0,232,21);row.count=T.featureUI.Label(row,'',238,0,36,21)
  row:SetScript('OnEnter',function()if row.group then self:Tooltip('zone',row.group,row)end end);row:SetScript('OnLeave',function()self:Leave()end)
  row:EnableMouseWheel(true);row:SetScript('OnMouseWheel',function(_,delta)self.zoneOffset=self.zoneOffset-delta;self:DrawZones();self:HideTooltip()end);self.zoneRows[i]=row
 end
 self.zones:SetScript('OnMouseWheel',function(_,delta)self.zoneOffset=self.zoneOffset-delta;self:DrawZones();self:HideTooltip()end)
 self.zoneFooter=T.featureUI.Label(self.zones,'',14,-270,276,22)
 f:SetScript('OnShow',function()self:Refresh(true)end);f:SetScript('OnHide',function()chart.inside=false;self:HideTooltip()end)
 f:SetScript('OnUpdate',function(_,elapsed)
  if not A:Allowed()then self:HideTooltip();f:Hide();return end
  self.elapsed=(self.elapsed or 0)+elapsed;if self.elapsed<1 then return end;self.elapsed=0
  if self.dirty or not self.lastRead or now()-self.lastRead>=60 then self:Refresh(false)end
 end)
 f:Hide();return f
end
local events=CreateFrame('Frame')
for _,event in ipairs({'GUILD_ROSTER_UPDATE','GUILD_MOTD','GUILD_NEWS_UPDATE','PLAYER_GUILD_UPDATE'})do pcall(events.RegisterEvent,events,event)end
events:SetScript('OnEvent',function()O.dirty=true end)
