local checks=0;local function check(v,m)assert(v,m);checks=checks+1 end
local clock=100;GetTime=function()return clock end
local allowed=true;local secret={};issecretvalue=function(v)return v==secret end
local rows={
 {'A-Realm','MAGE','Mage','Wetlands',true,'g1'},
 {'B-Realm','WARRIOR','Warrior','Wetlands',true,'g2'},
 {'C-Realm','MAGE','Mage','Redridge Mountains',true,'g3'},
 {'D-Realm','ROGUE','Rogue','Stormwind City',false,'g4'},
 {'E-Realm','MAGE','Mage','Stormwind City',true,'g5'},
 {'A-Realm','MAGE','Mage','Wetlands',true,'g1'},
}
local reads,queries,raceReads=0,0,0
GetGuildInfo=function()return 'Tranquîlity'end
GetNumGuildMembers=function()return #rows end
GetGuildRosterInfo=function(i)reads=reads+1;local r=rows[i];if r.broken then error('bad row')end;return r[1],'Member',1,60,r[3],r[4],'','',r[5],0,r[2],0,0,false,false,0,r[6]end
GetPlayerInfoByGUID=function(guid)raceReads=raceReads+1;if guid=='g1'or guid=='g3'then return 'Mage','MAGE','Human','Human'elseif guid=='g2'then return 'Warrior','WARRIOR','Dwarf','Dwarf'elseif guid=='g4'then error('uncached')end end
UnitGUID=function(unit)return unit=='player'and 'g5'or nil end
UnitRace=function(unit)if unit=='player'then return 'Gnome','Gnome'end end
local news={{whoText='A-Realm',whatText='Completed a guild achievement',isHeader=false}}
C_GuildInfo={GetMOTD=function()return 'Raid tonight at 8'end,GetInfoText=function()return 'A friendly guild.\nDetailed description here.'end,GetGuildNewsInfo=function(i)return news[i]end,GuildRoster=function()queries=queries+1 end}
GetNumGuildNews=function()return #news end
local W={};setmetatable(W,{__index=function()return function()end end})
function W:SetSize(w,h)self.w=w;self.h=h end;function W:SetHeight(h)self.h=h end
function W:GetHeight()return rawget(self,'h')or 100 end
function W:SetPoint(...)self.point={...}end;function W:SetText(v)self.text=v end
function W:SetScript(k,v)self.scripts[k]=v end
function W:Show()self.shown=true;if self.scripts.OnShow then self.scripts.OnShow(self)end end
function W:Hide()self.shown=false;if self.scripts.OnHide then self.scripts.OnHide(self)end end
function W:IsShown()return rawget(self,'shown')==true end
function W:SetShown(v)self.shown=v end
function W:GetStringHeight()return 60 end
function W:CreateTexture()return CreateFrame()end
CreateFrame=function()return setmetatable({scripts={}},{__index=W})end
UIParent=CreateFrame()
Tranquility={featureUI={Label=function(_,value)local f=CreateFrame();f.text=value;return f end,Button=function()return CreateFrame()end}}
TranquilityAccess={Public=function(_,v)if v~=secret then return v end end,Key=function(_,v)return v:lower()end,Allowed=function()return allowed end}
function TranquilityAccess:Read(fn,...)if type(fn)=='function'then local ok,v=pcall(fn,...);if ok then return self:Public(v)end end end
assert(loadfile('guild/Tranquility/GuildOverview.lua'))()
local O=Tranquility.guildOverview
local m=O:Snapshot()
check(m.total==5 and m.online==4 and m.reported==6,'deduplicated roster counts all available members and only online locations')
check(m.motd=='Raid tonight at 8'and m.description:find('Detailed',1,true),'MOTD and full guild description from native APIs')
check(m.news:find('achievement',1,true),'native guild news is displayed')
check(m.zones[1].name=='Wetlands'and m.zones[1].count==2,'highest online zone comes first')
check(m.zones[2].name=='Redridge Mountains'and m.zones[3].name=='Stormwind City','zone ties alphabetic; offline member excluded')
check(m.classes[1].name=='Mage'and m.classes[1].count==3,'class composition includes offline roster')
check(m.knownRaces==4,'race coverage includes readable native GUID and own unit identity')
local unknown;for _,g in ipairs(m.races)do if g.key=='Unknown'then unknown=g end end
check(unknown and unknown.count==1,'uncached race remains Unknown instead of inferred')
local initialRaceReads=raceReads;O:Snapshot();check(raceReads==initialRaceReads,'native race cache avoids repeated lookups')
local tiny={{key='a',count=1999},{key='b',count=1}}
O:Allocate(tiny,2000);check(tiny[1].units+tiny[2].units==120 and tiny[2].units>=1,'tiny category retains visible hoverable wedge')
O:Allocate(m.classes,m.total);O:Allocate(m.races,m.total)
O.model=m;local kind,g=O:Hit(0,100);check(kind=='class'and g==m.classes[1],'outer annulus hits rendered class segment')
kind,g=O:Hit(0,30);check(kind=='race'and g==m.races[1],'inner disc hits rendered race segment')
check(O:Hit(0,72)==nil and O:Hit(141,0)==nil,'separator and outside circle do not select misleading rectangular hits')
local detail=table.concat(O:Details('class',m.classes[1]),'\n')
check(detail:find('Race breakdown',1,true)and detail:find('A-Realm',1,true)and detail:find('Wetlands',1,true),'tooltip includes cross-breakdown and complete member details')
local f=O:Create();f:Show()
check(#O.slices[1]==120 and #O.slices[2]==120,'bounded pooled chart wedges for both rings')
check(f.h>=940 and O.motd.content.text=='Raid tonight at 8','overview renders information cards')
check(O.zoneRows[1].count.text=='2','compact zone count row renders')
O:Tooltip('class',O.model.classes[1],O.chart)
check(O.tip:IsShown()and O.tip.stats.text:find('60.0%',1,true),'hover percentage uses exact roster count')
local long={key='many',name='Many',count=20,online=20,members={}}
for i=1,20 do long.members[i]={name='Member'..i,level=60,class='Mage',race='Human',zone='Wetlands',online=true}end
O:Tooltip('class',long,O.chart);O:ScrollTooltip(-1000)
check(O.tip.offset==#O.tip.lines-14 and O.tip.rows[14].text:find('Wetlands',1,true),'tooltip scroll reaches every member detail without widget growth')
O.tip.inside=true;O:Leave();clock=clock+1;O.tip.scripts.OnUpdate()
check(O.tip:IsShown(),'tooltip remains usable after cursor enters it')
O.tip.inside=false;O.tip.scripts.OnUpdate();check(not O.tip:IsShown(),'tooltip closes after leaving owner and tooltip')
O:RequestRefresh();O:RequestRefresh();check(queries==1,'explicit roster query is paced')
local before=reads;O.chart.inside=true;f:Hide();O:Refresh(true);check(reads==before and not O.chart.inside,'hidden page stops roster work and clears chart hover')
f:Show();allowed=false;f.scripts.OnUpdate(f,1);check(not f:IsShown()and not O.tip:IsShown(),'access loss closes overview and tooltip')
allowed=true;rows[2].broken=true;m=O:Snapshot();check(m.total==4,'one malformed roster row does not stop other members')
C_GuildInfo.GetGuildNewsInfo=nil;GetNumGuildNews=nil
check(O:ReadNews():find('not exposed',1,true),'unsupported news gets honest empty state')
C_GuildInfo.GetMOTD=function()return secret end;m=O:Snapshot();check(m.motd:find('No readable',1,true),'restricted MOTD is never inspected or displayed')
rows={};for i=1,14 do rows[i]={('Member%02d-Realm'):format(i),'MAGE','Mage',('Zone%02d'):format(i),true,'zoneguid'..i}end
f:Show();O.zones.scripts.OnMouseWheel(nil,-1000)
check(#O.zoneRows==10 and O.zoneRows[10].group.name=='Zone14','compact zone list scrolls to every zone with ten pooled rows')
check(O.zoneFooter.text:find('Scroll list',1,true),'zone list explains scrolling when more than ten zones')
print('PASS: '..checks..' guild information, nested chart, tooltip, zone ranking and hidden-work checks')
