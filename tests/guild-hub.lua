local checks=0;local function check(v,m)assert(v,m);checks=checks+1 end
local clock,current,realm=1000000,'Officer-Realm','Realm';local clients={}
local members={['officer-realm']={name='Officer-Realm',index=1,guid='g1'},['member-realm']={name='Member-Realm',index=4,guid='g2'},['third-realm']={name='Third-Realm',index=4,guid='g3'}}
GetServerTime=function()return clock end;GetTime=GetServerTime
GetGuildInfo=function()return 'Tranquîlity'end;GetNormalizedRealmName=function()return realm end;GetRealmName=GetNormalizedRealmName
UnitFactionGroup=function()return 'Alliance'end;GetUnitName=function(unit)return unit=='player'and current or unit=='party1'and 'Member-Realm'or nil end
UnitGUID=function(unit)return unit=='player'and members[current:lower()].guid or unit=='party1'and 'g2'or nil end
UnitGroupRolesAssigned=function(unit)return unit=='party1'and 'TANK'or 'NONE'end
local W={};setmetatable(W,{__index=function()return function()end end})
function W:SetScript(k,v)self.scripts[k]=v end;function W:GetScript(k)return self.scripts[k]end
function W:SetSize(w,h)self.w=w;self.h=h end;function W:SetHeight(h)self.h=h end
function W:GetHeight()return rawget(self,'h')or 100 end;function W:GetWidth()return rawget(self,'w')or 100 end
function W:SetPoint(...)self.point={...}end;function W:SetText(s)self.text=s end;function W:GetText()return rawget(self,'text')or ''end
function W:SetChecked(v)self.checked=v end;function W:GetChecked()return rawget(self,'checked')==true end
function W:Show()self.shown=true;if self.scripts.OnShow then self.scripts.OnShow(self)end end
function W:Hide()self.shown=false;if self.scripts.OnHide then self.scripts.OnHide(self)end end
function W:SetShown(v)self.shown=v end;function W:IsShown()return rawget(self,'shown')==true end
function W:CreateTexture()return CreateFrame()end;function W:CreateFontString()return CreateFrame()end
function W:GetStringHeight()return math.max(24,math.ceil(#self:GetText()/65)*14)end
function W:GetNormalTexture()return CreateFrame()end;W.GetPushedTexture=W.GetNormalTexture
CreateFrame=function()return setmetatable({scripts={}},{__index=W})end
UIParent=CreateFrame();UISpecialFrames={};unpack=unpack or table.unpack
local function make(name)
 current=name;Tranquility={};TranquilityDB={};TranquilityAccess={}
 local A=TranquilityAccess
 function A:Public(v)return v end;function A:Key(v)return (v or ''):lower()end
 function A:Read(fn,...)if type(fn)=='function'then local ok,v=pcall(fn,...);if ok then return self:Public(v)end end end
 function A:Allowed()return true end;function A:Member(who)return members[self:Key(who)]end
 function A:Admin(who)return who and self:Key(who)=='officer-realm'end
 for _,file in ipairs({'UI','GuildOverview','GuildHub','GuildHubUI'})do assert(loadfile('guild/Tranquility/'..file..'.lua'))()end
 local c={T=Tranquility,A=A,db=TranquilityDB,H=Tranquility.guildHub};clients[name]=c;return c
end
local officer=make('Officer-Realm');local member=make('Member-Realm');local third=make('Third-Realm')
local function active(name)current=name;local c=clients[name];Tranquility=c.T;TranquilityAccess=c.A;TranquilityDB=c.db;return c.H end
local function deliver(from,to)
 local source=clients[from].H;local packets=source.queue;source.queue={};active(to)
 for _,p in ipairs(packets)do check(#p.text<=240,'native packet byte limit');clients[to].H:Receive(p.text,from,'GUILD')end
end
local h=active('Officer-Realm')
check(h:Publish('E','Raid night','Bring reagents\nMeet at the entrance.',clock+3600),'configured guild admin can publish event')
local event=h:List('E')[1];local original=h:Packet('E',event)
check(event.author=='Officer-Realm'and event.starts==clock+3600,'event retains native author and timestamp')
deliver('Officer-Realm','Member-Realm');h=member.H
check(#h:List('E')==1,'fragmented event synchronizes to another client')
local remote=h:List('E')[1]
check(not h:Publish('P','Forged','No permission',0),'member cannot publish officer announcement')
check(h:RSVP(remote,'Y','H'),'member can RSVP as self')
deliver('Member-Realm','Third-Realm')
check(next(third.H.pending)~=nil,'out-of-order response waits for event definition')
active('Officer-Realm');officer.H:Send(original);deliver('Officer-Realm','Third-Realm')
local r=third.H:Responses(third.H:List('E')[1]);check(r.Y==1 and r.members[1].name=='Member-Realm','buffered response attaches only authenticated sender')
active('Member-Realm');h=member.H;h:Send(table.concat({'S',h.Hex('Officer-Realm'),remote.id,'M','D',clock+1},'|'));deliver('Member-Realm','Officer-Realm')
active('Officer-Realm');h=officer.H;event=h:List('E')[1];check(h:Responses(event).M==1,'response updates replace previous state instead of duplicating')
check(not h:Apply('S|'..h.Hex('Officer-Realm')..'|'..event.id..'|Y|H|'..clock..'|Officer-Realm','Member-Realm'),'response cannot name a different player')
check(not h:Apply(original,'Member-Realm'),'forged officer event rejected even with copied body')
check(not h:Receive('F|1-1|1|1|R|H|'..clock,'Outsider-Realm','GUILD'),'nonmember rejected before assembly')
check(not h:Receive('F|1-1|1|1|R|H|'..clock,'Member-Realm','WHISPER'),'wrong channel rejected')
check(not h:Receive('F|1-1|1|11|hello','Member-Realm','GUILD'),'oversized assembly rejected')
check(h:Publish('P','Welcome','New guild information.',0),'admin can publish pinned announcement')
check(h:List('P')[1].author=='Officer-Realm','pinned news includes author')
clock=clock+2;check(h:Publish('E',event.title,event.body,event.starts,event.id,true),'event author can cancel event')
check(#h:List('E')==0 and not h:Apply(original,'Officer-Realm'),'tombstone blocks stale event resurrection')
check(h:SetRole('H'),'explicit member role saved')
local model={classes={{members={{name='Officer-Realm',online=true,class='Warrior',race='Human',zone='Wetlands',level=60},{name='Member-Realm',online=true,class='Priest',race='Human',zone='Wetlands',level=60},{name='Third-Realm',online=true,class='Paladin',race='Human',zone='Wetlands',level=60}}}}}
local roles=h:RoleSummary(model);check(roles.T==1 and roles.H==1 and roles.U==1 and roles.native==1 and roles.declared==1,'native and declared roles counted without class inference')
check(roles.rows.T[1].name=='Member-Realm','role list filters retain actual members')
local oldScope=h:Scope();realm='OtherRealm';local db=h:DB();check(next(db.events)==nil and #h.queue==0,'realm/guild scope change clears transient queue and isolates saved board')
realm='Realm';h:DB();check(h:Scope()==oldScope and #h:List('P')==1,'original guild board preserved after scope switch')
-- Exercise actual overview extension and assert card geometry, not source strings.
GetNumGuildMembers=function()return 3 end
local roster={'Officer-Realm','Member-Realm','Third-Realm'}
GetGuildRosterInfo=function(i)return roster[i],'Member',1,60,'Mage','Wetlands','','',true,0,'MAGE',0,0,false,false,0,'g'..i end
GetGuildRosterMOTD=function()return 'Guild night tonight'end;GetGuildInfoText=function()return 'Detailed guild information.'end
local O=officer.T.guildOverview;local f=O:Create();f:Show()
check(h.eventCard and h.pinnedCard and h.roleCard and h.freshness,'all requested overview sections are created')
local cards={h.eventCard,h.pinnedCard,O.motd,O.description,O.news}
for i=2,#cards do check(cards[i-1].point[3]-cards[i-1]:GetHeight()>cards[i].point[3],'left card flow has positive separation')end
check(h.roleCard.point[3]-h.roleCard:GetHeight()>O.dynamics.point[3]and O.dynamics.point[3]-O.dynamics:GetHeight()>O.zones.point[3],'role/chart/zone column does not overlap')
check(f:GetHeight()>=1260 and h.freshness:GetText():find('Roster read',1,true),'page expands and displays freshness')
h:ShowMembers('class',O.model.classes[1]);check(#h:FilteredMembers()==3,'clickable chart opens full member filter')
h.filterSearch:SetText('Third');h:RefreshMembers();check(#h:FilteredMembers()==1,'member search filters by displayed identity')
h:ShowEvents();check(h.eventsFrame:IsShown()and #h.eventRows==5 and #h.signupRows==8,'events and responses use bounded independent window rows')
h:ShowEditor('P');check(h.editor:IsShown()and not h.editorTime:IsShown(),'announcement editor uses dedicated window without event-time controls')
h:ShowPins();check(h.pinsFrame:IsShown(),'pinned announcements open in their own window')
check(h.roleChoice:GetText():find('Healer',1,true),'role picker restores saved member declaration')
check(h:ParseTime('not a date')==nil and h:ParseTime(nil)==nil,'invalid event dates fail without UI errors')
local serial=h:DB().serial;clock=clock+1;check(h:Publish('E','Second event','Notes',clock+7200),'another event can be created')
check(h:DB().serial==serial+1,'post identity uses a persistent per-guild counter')
local modelBefore=O.model;local titleBefore=h.selectedEvent and h.selectedEvent.title
local scope=h:Scope();h:DB().roles.bad={author='Wrong',role='FAKE',rev=clock};h.database=nil;h:DB();check(h:DB().roles.bad==nil,'malformed saved role records are repaired')
h.queue={};h.syncRecords={};h.replied=nil
check(h:Apply('Q|'..clock,'Member-Realm')and #h.syncRecords>0,'sync responses are deferred so all retained records can be sent')
local sent=0;C_ChatInfo={SendAddonMessage=function()sent=sent+1;return 0 end}
for i=1,200 do if #h.queue==0 and #h.syncRecords==0 then break end;h:Pump()end
check(sent>0 and #h.queue==0 and #h.syncRecords==0,'bounded sync drains all records without queue starvation')
h:Send('R|H|'..clock);C_ChatInfo.SendAddonMessage=function()error('native send failure')end
for i=1,3 do h:Pump()end
check(#h.queue==0 and h.delivery=='Guild sync delayed.','failed native send is bounded and does not freeze UI')
local oldDate,oldTime=date,time
date=function()return '2033-05-18 03:33'end;time=function()return 2000000000 end
check(h:ParseTime('2033-05-18 03:33')==2000000000,'valid local event time converts to epoch')
check(h:ParseTime('2033-02-30 03:33')==nil,'normalized invalid calendar date fails round trip')
date,time=oldDate,oldTime
check(not h:Publish('E','Past','Notes',clock-1)and not h:Publish('E','Too far','Notes',clock+31622401),'event start bounds enforced')
local beforeEvents=#h:List('E');for i=1,160 do h.queue[i]={}end
check(not h:Publish('E','Busy','Notes',clock+3600)and #h:List('E')==beforeEvents,'full queue does not create a falsely saved event')
h.queue={};clock=clock+604801
check(h:RoleSummary(model).declared==0,'stale declared roles expire rather than remaining confirmed')
print('PASS: '..checks..' guild events, RSVP authority, board sync, roles, filters and nonoverlapping layout checks')
