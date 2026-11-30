local T,A=Tranquility,TranquilityAccess
local H,O,UI=T.guildHub,T.guildOverview,T.featureUI
local ROLE={T='Tank',H='Healer',D='Damage',U='Unknown'};local STATUS={Y='Going',M='Maybe',N='Declined'}
local function now()return GetServerTime()end
local function me()return A:Read(GetUnitName,'player',true)end
local function safe(s)return tostring(s or ''):gsub('|','||')end
local function stamp(epoch)local f=date or os and os.date;return f and f('%Y-%m-%d %H:%M',epoch)or tostring(epoch)end
local function panel(name,title,w,h)
 local f=UI.Panel(name,title,w,h);f:SetFrameStrata('FULLSCREEN_DIALOG');if f.SetToplevel then f:SetToplevel(true)end
 f:SetScript('OnShow',function()if GetScreenWidth and GetScreenHeight then f:SetScale(math.min(1,(GetScreenWidth()-32)/w,(GetScreenHeight()-48)/h))end;if f.Raise then f:Raise()end end)
 local elapsed=0;f:SetScript('OnUpdate',function(_,dt)elapsed=elapsed+dt;if elapsed<.5 then return end;elapsed=0;if not A:Allowed()then f:Hide()end end);return f
end
local function show(f)f:Show();if f.Raise then f:Raise()end end
function H:Notice(message)self.notice=message or '';if self.eventsFrame then self.eventsStatus:SetText(self.notice)end;if self.editor then self.editorStatus:SetText(self.notice)end end
function H:ParseTime(value)
 if type(A:Public(value))~='string'then return end
 local y,m,d,h,min=value:match('^(%d%d%d%d)%-(%d%d)%-(%d%d) (%d%d):(%d%d)$')
 y,m,d,h,min=tonumber(y),tonumber(m),tonumber(d),tonumber(h),tonumber(min)
 if not y or m<1 or m>12 or d<1 or d>31 or h>23 or min>59 then return end
 local make=time or os and os.time;if not make then return end
 local ok,epoch=pcall(make,{year=y,month=m,day=d,hour=h,min=min,sec=0})
 if ok and stamp(epoch)==value then return epoch end
end
function H:ShowEditor(kind)
 if not self:IsAdmin(me())then self:Notice('The guild master or configured guild admins can publish.');return end
 if not self.editor then
  local f=panel('TranquilityGuildPostEditor','PUBLISH GUILD UPDATE',760,530);self.editor=f
  self.editorHelp=UI.Label(f,'',24,-62,712,30)
  UI.Label(f,'Title',24,-100,712,22);self.editorTitle=UI.Edit(f,'',24,-126,712);self.editorTitle:SetMaxLetters(80);if self.editorTitle.SetMaxBytes then self.editorTitle:SetMaxBytes(80)end
  self.timeLabel=UI.Label(f,'Event start · your local time · YYYY-MM-DD HH:MM',24,-168,712,22)
  self.editorTime=UI.Edit(f,'',24,-194,340)
  UI.Label(f,'Details',24,-238,712,22)
  local scroll=CreateFrame('ScrollFrame',nil,f,'UIPanelScrollFrameTemplate');scroll:SetPoint('TOPLEFT',24,-264);scroll:SetSize(686,140)
  self.editorBody=CreateFrame('EditBox',nil,scroll);self.editorBody:SetSize(674,140);self.editorBody:SetMultiLine(true);self.editorBody:SetAutoFocus(false);self.editorBody:SetFontObject('ChatFontNormal');self.editorBody:SetMaxLetters(480);scroll:SetScrollChild(self.editorBody)
  self.editorBody:SetScript('OnEscapePressed',function(box)box:ClearFocus()end)
  self.editorBody:SetScript('OnTextChanged',function(box)
   local lines=0;for line in(box:GetText()..'\n'):gmatch('(.-)\n')do lines=lines+math.max(1,math.ceil(#line/50))end
   box:SetHeight(math.max(140,lines*16+20))
  end)
  if self.editorBody.SetMaxBytes then self.editorBody:SetMaxBytes(480)end
  UI.Button(f,'Publish to guild',24,-430,210,function()
   local starts=self.editorKind=='E'and self:ParseTime(self.editorTime:GetText())or 0
   if self.editorKind=='E'and not starts then self:Notice('Use a valid local date and time: YYYY-MM-DD HH:MM.');return end
   local ok,message,record=self:Publish(self.editorKind,self.editorTitle:GetText(),self.editorBody:GetText(),starts)
   self:Notice(message);if ok then f:Hide();if self.editorKind=='E'then self.selectedEvent=record;self:ShowEvents()else self.pinPage=1;self:ShowPins()end end
  end)
  UI.Button(f,'Cancel',254,-430,140,function()f:Hide()end);self.editorStatus=UI.Label(f,'',24,-474,712,40)
 end
 self.editorKind=kind;self.editorHelp:SetText(kind=='E'and 'Create a raid, dungeon run or guild meeting. Members RSVP as themselves.'or 'Pin an announcement with your author name and date.');self.editorTitle:SetText('');self.editorBody:SetText('');self.editorTime:SetText(stamp(now()+86400))
 self.timeLabel:SetShown(kind=='E');self.editorTime:SetShown(kind=='E');self:Notice('');show(self.editor)
end
function H:ShowEvents()
 if not A:Allowed()then return end
 if not self.eventsFrame then
  local f=panel('TranquilityGuildEvents','GUILD EVENTS & SIGNUPS',960,690);self.eventsFrame=f;self.eventPage=1;self.signupPage=1
  UI.Label(f,'Times are shown in your local time. Posts and replies sync through updated guild addons.',24,-56,908,30)
  self.eventRows={}
  for i=1,5 do local row=CreateFrame('Button',nil,f);row:SetPoint('TOPLEFT',24,-100-(i-1)*78);row:SetSize(318,70)
   row.title=UI.Label(row,'',0,0,310,28);row.meta=UI.Label(row,'',0,-32,310,34)
   if row.title.SetMaxLines then row.title:SetMaxLines(2);row.meta:SetMaxLines(2)end
   row:SetScript('OnClick',function()self.selectedEvent=row.event;self.signupPage=1;self:RefreshWindows()end);self.eventRows[i]=row
  end
  UI.Button(f,'Previous',24,-505,150,function()self.eventPage=math.max(1,self.eventPage-1);self:RefreshWindows()end)
  UI.Button(f,'Next',190,-505,150,function()self.eventPage=self.eventPage+1;self:RefreshWindows()end)
  self.roleChoice=UI.Button(f,'',24,-550,212,function()local order={U='T',T='H',H='D',D='U'};self.choiceRole=order[self.choiceRole or 'U'];self:RefreshWindows()end)
  UI.Button(f,'Save role',246,-550,94,function()self:Notice(self:SetRole(self.choiceRole or 'U')and 'Your declared role is saved and queued for guild sync.'or 'Role could not be saved.');self:RefreshWindows()end)
  self.newEventButton=UI.Button(f,'New event',24,-598,150,function()self:ShowEditor('E')end)
  self.cancelEventButton=UI.Button(f,'Cancel event',190,-598,150,function()local e=self.selectedEvent;if e and A:Key(e.author)==A:Key(me())then local ok,message=self:Publish('E',e.title,e.body,e.starts,e.id,true);self:Notice(message);if ok then self.selectedEvent=nil end;self:RefreshWindows()end end)
  self.eventTitle=UI.Label(f,'Select an event',370,-100,562,45);self.eventMeta=UI.Label(f,'',370,-152,562,38);self.setEventBody=UI.ScrollText(f,370,-200,534,110);self.eventCounts=UI.Label(f,'',370,-320,562,28)
  self.rsvpButtons={};for i,status in ipairs({'Y','M','N'})do self.rsvpButtons[i]=UI.Button(f,STATUS[status],370+(i-1)*180,-360,166,function()local ok,message=self:RSVP(self.selectedEvent,status,self.choiceRole or 'U');self:Notice(message);self:RefreshWindows()end)end
  UI.Label(f,'RESPONSES · role is member-declared',370,-408,562,24);self.signupRows={}
  for i=1,8 do self.signupRows[i]=UI.Label(f,'',370,-438-(i-1)*18,562,18)end
  UI.Button(f,'Previous replies',370,-598,150,function()self.signupPage=math.max(1,self.signupPage-1);self:RefreshWindows()end)
  UI.Button(f,'Next replies',534,-598,150,function()self.signupPage=self.signupPage+1;self:RefreshWindows()end)
  self.eventsStatus=UI.Label(f,'',24,-646,908,30)
 end
 self:RequestSync();self:RefreshWindows();show(self.eventsFrame)
end
function H:RefreshWindows()
 if not self.eventsFrame then return end
 local list=self:List('E');self.eventPage=math.min(math.max(1,self.eventPage or 1),math.max(1,math.ceil(#list/5)))
 local selected
 for _,e in ipairs(list)do if self.selectedEvent and A:Key(e.author)==A:Key(self.selectedEvent.author)and e.id==self.selectedEvent.id then selected=e end end
 self.selectedEvent=selected or list[1]
 for i,row in ipairs(self.eventRows)do local e=list[(self.eventPage-1)*5+i];row.event=e;row:SetShown(e~=nil);if e then row.title:SetText(safe(e.title));row.meta:SetText(stamp(e.starts)..'\n'..safe(e.author))end end
 local e=self.selectedEvent
 local db=self:DB();local own=db and db.roles[A:Key(me())]
 self.choiceRole=self.choiceRole or(own and now()-own.rev<=604800 and own.role)or 'U';self.roleChoice:SetText('My role: '..ROLE[self.choiceRole]..' (change)')
 self.newEventButton:SetEnabled(self:IsAdmin(me())==true);self.cancelEventButton:SetEnabled(e and self:IsAdmin(me())and A:Key(e.author)==A:Key(me())or false)
 self.eventTitle:SetText(e and safe(e.title)or 'No upcoming events');self.eventMeta:SetText(e and(stamp(e.starts)..' · local time\nOrganized by '..safe(e.author))or 'Guild admins can publish an event.');self.setEventBody(e and safe(e.body)or '')
 local responses=e and self:Responses(e)or {Y=0,M=0,N=0,members={}}
 self.eventCounts:SetText(('%d going · %d maybe · %d declined'):format(responses.Y,responses.M,responses.N))
 for _,b in ipairs(self.rsvpButtons)do b:SetEnabled(e~=nil)end
 self.signupPage=math.min(math.max(1,self.signupPage or 1),math.max(1,math.ceil(#responses.members/8)))
 for i,row in ipairs(self.signupRows)do local r=responses.members[(self.signupPage-1)*8+i];row:SetText(r and(safe(r.name)..' · '..STATUS[r.status]..' · '..ROLE[r.role])or '')end
 self.eventsStatus:SetText(self.notice or 'Responses are cached addon records; a queued send does not prove delivery.');
end
function H:FilteredMembers()
 local model=O.model;if not model then return {}end
 local members={}
 if self.filterKind=='role'then local roles=self:RoleSummary(model);members=roles.rows and roles.rows[self.filterKey]or {}
 else for _,g in ipairs(self.filterKind=='class'and model.classes or model.races)do if g.key==self.filterKey then members=g.members;break end end end
 local out={};local find=(self.filterSearch and self.filterSearch:GetText()or ''):lower()
 for _,r in ipairs(members)do if(not self.filterOnline or not self.filterOnline:GetChecked()or r.online)and(find==''or(r.name..' '..r.class..' '..r.race..' '..r.zone):lower():find(find,1,true))then out[#out+1]=r end end
 table.sort(out,function(a,b)if a.online~=b.online then return a.online end;return a.name<b.name end);return out
end
function H:ShowMembers(kind,g)
 if not A:Allowed()then return end
 if not self.filterFrame then
  local f=panel('TranquilityGuildMembers','GUILD MEMBER FILTER',940,670);self.filterFrame=f;self.filterPage=1
  self.filterHeading=UI.Label(f,'',24,-62,890,30)
  self.filterSearch=UI.Edit(f,'',24,-112,480);self.filterSearch:SetScript('OnTextChanged',function()self.filterPage=1;self:RefreshMembers()end)
  self.filterOnline=CreateFrame('CheckButton',nil,f,'UICheckButtonTemplate');self.filterOnline:SetPoint('TOPLEFT',540,-110);self.filterOnline:SetSize(26,26);self.filterOnline:SetScript('OnClick',function()self.filterPage=1;self:RefreshMembers()end);UI.Label(f,'Online only',574,-116,250,24)
  UI.Label(f,'NAME / LEVEL / CLASS',24,-154,360,24);UI.Label(f,'RACE / LOCATION',400,-154,500,24)
  self.memberRows={}
 for i=1,12 do local row=CreateFrame('Frame',nil,f);row:SetPoint('TOPLEFT',24,-190-(i-1)*31);row:SetSize(890,29);row.left=UI.Label(row,'',0,0,360,29);row.right=UI.Label(row,'',376,0,514,29);if row.left.SetMaxLines then row.left:SetMaxLines(2);row.right:SetMaxLines(2)end;self.memberRows[i]=row end
  UI.Button(f,'Previous',24,-596,150,function()self.filterPage=math.max(1,self.filterPage-1);self:RefreshMembers()end)
  UI.Button(f,'Next',190,-596,150,function()self.filterPage=self.filterPage+1;self:RefreshMembers()end);self.filterCount=UI.Label(f,'',370,-601,540,28)
 end
 self.filterKind,self.filterKey,self.filterName=kind,g.key,g.name;self.filterPage=1
 if kind=='role'then self.filterOnline:SetChecked(true)end;self.filterOnline:SetEnabled(kind~='role')
 show(self.filterFrame);self:RefreshMembers()
end
function H:RefreshMembers()
 if not self.filterFrame or not self.filterKey or not self.filterFrame:IsShown()then return end
 local members=self:FilteredMembers();self.filterPage=math.min(math.max(1,self.filterPage),math.max(1,math.ceil(#members/12)))
 self.filterHeading:SetText((self.filterKind=='class'and 'Class: 'or self.filterKind=='race'and 'Race: 'or 'Online role: ')..safe(self.filterName))
 for i,row in ipairs(self.memberRows)do local r=members[(self.filterPage-1)*12+i];row:SetShown(r~=nil);if r then row.left:SetText(safe(r.name)..' · '..(r.level or '?')..' '..safe(r.class));row.right:SetText(safe(r.race)..' · '..(r.online and safe(r.zone)or 'Offline'))end end
 self.filterCount:SetText(('%d matching members · Page %d/%d'):format(#members,self.filterPage,math.max(1,math.ceil(#members/12))))
end
local function card(parent,title,width)
 local f=CreateFrame('Frame',nil,parent,'BackdropTemplate');f:SetSize(width,100);f:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=10});f:SetBackdropColor(.025,.065,.09,.95);f:SetBackdropBorderColor(.1,.3,.4,1);f.heading=UI.Label(f,title,16,-14,width-32,24);f.heading:SetTextColor(.25,.85,1);return f
end
function H:BuildOverview(f)
 self.freshness=UI.Label(f,'',24,-82,850,24)
 for i,item in ipairs({{'Guild map',function()T.dashboard:Select('guild-map')end},{'Guild groups',function()T.dashboard:Select('lfg')end},{'Events & signups',function()self:ShowEvents()end},{'Pinned announcements',function()self:ShowPins()end}})do UI.Button(f,item[1],24+(i-1)*216,-116,204,item[2])end
 self.eventCard=card(f,'UPCOMING EVENTS & SIGNUPS',524);self.overviewEvents={}
 for i=1,3 do local row=CreateFrame('Button',nil,self.eventCard);row:SetPoint('TOPLEFT',16,-48-(i-1)*66);row:SetSize(492,60);row.title=UI.Label(row,'',0,0,480,24);row.meta=UI.Label(row,'',0,-28,480,30);row:SetScript('OnClick',function()self.selectedEvent=row.event;self:ShowEvents()end);self.overviewEvents[i]=row end
 self.eventsEmpty=UI.Label(self.eventCard,'No upcoming guild events have been received.',16,-48,492,45)
 self.eventsLink=UI.Button(self.eventCard,'Open events / RSVP',16,-254,220,function()self:ShowEvents()end)
 self.pinnedCard=card(f,'PINNED ANNOUNCEMENTS',524);self.pinText=UI.Label(self.pinnedCard,'',16,-48,492,100);self.pinLink=UI.Button(self.pinnedCard,'View / manage announcements',16,-160,270,function()self:ShowPins()end)
 self.roleCard=card(f,'ONLINE ROLES',304);self.roleButtons={}
 for i,role in ipairs({'T','H','D','U'})do self.roleButtons[role]=UI.Button(self.roleCard,'',14+((i-1)%2)*142,-48-math.floor((i-1)/2)*34,134,function()self:ShowMembers('role',{key=role,name=ROLE[role]})end)end
 self.roleCoverage=UI.Label(self.roleCard,'',14,-124,276,48)
 O.chart:SetScript('OnMouseUp',function(_,button)if button~='LeftButton'then return end;local kind,g=H:ChartHit();if g then O:HideTooltip();H:ShowMembers(kind,g)end end)
 O.chartHint=UI.Label(f,'Click a class/race segment to filter members.',590,-760,268,30)
end
function H:ChartHit()
 if not O.model or not GetCursorPosition then return end
 local x,y=GetCursorPosition();local cx,cy=O.chart:GetCenter();local scale=O.chart:GetEffectiveScale()
 local function valid(v)return A:Public(v)~=nil and type(v)=='number'and v==v and v~=math.huge and v~=-math.huge end
 if not valid(x)or not valid(y)or not valid(cx)or not valid(cy)or not valid(scale)then return end
 if scale<=0 then return end;return O:Hit(x/scale-cx,y/scale-cy)
end
function H:Freshness()
 if not self.freshness or not O.model then return end
 local age=math.max(0,math.floor(GetTime()-(O.model.at or GetTime())))
 local board=self.lastReceived and(math.max(0,now()-self.lastReceived)..'s ago')or 'cached / awaiting peers'
 if #self.queue>0 or #self.syncRecords>0 then board=board..' · sync queued'end
 if self.delivery=='Guild sync delayed.'or self.delivery=='Native addon transport unavailable.'then board=board..' · sync delayed'end
 self.freshness:SetText(('Roster read %ds ago · Races %d/%d known · Board: %s'):format(age,O.model.knownRaces,O.model.total,board))
end
function H:Layout()
 if not O.model or not self.eventCard then return end
 local list=self:List('E');for i,row in ipairs(self.overviewEvents)do local e=list[i];row.event=e;row:SetShown(e~=nil);if e then local r=self:Responses(e);row.title:SetText(safe(e.title));row.meta:SetText(stamp(e.starts)..' · '..r.Y..' going / '..r.M..' maybe · '..safe(e.author))end end
 self.eventsEmpty:SetShown(#list==0);self.eventCard:SetHeight(#list>0 and 290 or 136);self.eventsLink:ClearAllPoints();self.eventsLink:SetPoint('TOPLEFT',16,#list>0 and -250 or -94)
 local pins=self:List('P');local lines={};for i=1,math.min(2,#pins)do local r=pins[i];lines[#lines+1]=safe(r.title)..'\n'..safe(r.author)..' · '..stamp(r.rev)..'\n'..safe(r.body)end
 self.pinText:SetText(#lines>0 and table.concat(lines,'\n\n')or 'No pinned announcements have been received.');self.pinText:SetHeight(20);local height=self.pinText:GetStringHeight();height=type(height)=='number'and math.min(2000,height+4)or 60;self.pinText:SetHeight(math.max(40,height));self.pinnedCard:SetHeight(100+math.max(40,height));self.pinLink:ClearAllPoints();self.pinLink:SetPoint('TOPLEFT',16,-60-math.max(40,height))
 local y=-158
 for _,f in ipairs({self.eventCard,self.pinnedCard,O.motd,O.description,O.news})do f:ClearAllPoints();f:SetPoint('TOPLEFT',24,y);y=y-f:GetHeight()-16 end
 self.roleCard:ClearAllPoints();self.roleCard:SetPoint('TOPLEFT',572,-158);self.roleCard:SetHeight(190)
 local roles=self:RoleSummary(O.model);for role,b in pairs(self.roleButtons)do b:SetText(ROLE[role]..': '..roles[role])end
 self.roleCoverage:SetText(roles.native..' native · '..roles.declared..' declared\nRoles are not inferred from class.')
 O.dynamics:ClearAllPoints();O.dynamics:SetPoint('TOPLEFT',572,-366);O.dynamics:SetHeight(540)
 O.chart:ClearAllPoints();O.chart:SetPoint('TOPLEFT',584,-418)
 O.legend:ClearAllPoints();O.legend:SetPoint('TOPLEFT',590,-714)
 O.coverage:ClearAllPoints();O.coverage:SetPoint('TOPLEFT',590,-814)
 O.chartHint:ClearAllPoints();O.chartHint:SetPoint('TOPLEFT',590,-866)
 O.zones:ClearAllPoints();O.zones:SetPoint('TOPLEFT',572,-924)
 O.frame:SetHeight(math.max(1260,-y+16));if T.dashboard and T.dashboard.current==O.frame then T.dashboard.body:SetHeight(O.frame:GetHeight()+8)end
 self:Freshness();self:RefreshMembers()
end
function H:ShowPins()
 if not A:Allowed()then return end
 if not self.pinsFrame then
  local f=panel('TranquilityGuildAnnouncements','PINNED GUILD ANNOUNCEMENTS',860,640);self.pinsFrame=f;self.pinPage=1
  self.setPinBody=UI.ScrollText(f,24,-72,786,440)
  UI.Button(f,'Previous',24,-544,150,function()self.pinPage=math.max(1,self.pinPage-1);self:ShowPins()end)
  UI.Button(f,'Next',188,-544,150,function()self.pinPage=self.pinPage+1;self:ShowPins()end)
  self.newPin=UI.Button(f,'New announcement',366,-544,220,function()self:ShowEditor('P')end)
  self.removePin=UI.Button(f,'Remove own post',604,-544,232,function()local r=self.selectedPin;if r and A:Key(r.author)==A:Key(me())then local ok,message=self:Publish('P',r.title,r.body,0,r.id,true);self:Notice(message);if ok then self:ShowPins()end end end)
  self.pinsFooter=UI.Label(f,'',24,-592,812,26)
 end
 local list=self:List('P');self.pinPage=math.min(math.max(1,self.pinPage or 1),math.max(1,#list));local r=list[self.pinPage];self.selectedPin=r
 self.setPinBody(r and(safe(r.title)..'\n\n'..safe(r.author)..' · '..stamp(r.rev)..' (local time)\n\n'..safe(r.body))or 'No pinned announcements received. Guild admins can publish a new announcement.')
 self.newPin:SetEnabled(self:IsAdmin(me())==true);self.removePin:SetEnabled(r and self:IsAdmin(me())and A:Key(r.author)==A:Key(me())or false)
 self.pinsFooter:SetText(('Post %d/%d · Cached guild board; authors must be online to sync new clients.'):format(#list>0 and self.pinPage or 0,#list));self:RequestSync();show(self.pinsFrame)
end
local create=O.Create
function O:Create()
 local existed=self.frame;local f=create(self);if existed then return f end
 H:BuildOverview(f)
 local onShow=f:GetScript('OnShow');f:SetScript('OnShow',function(...)onShow(...);H:RequestSync()end)
 local onUpdate=f:GetScript('OnUpdate');local elapsed=0;f:SetScript('OnUpdate',function(frame,dt)onUpdate(frame,dt);elapsed=elapsed+dt;if elapsed>=1 then elapsed=0;H:Freshness()end end)
 return f
end
local render=O.Render
function O:Render()render(self);H:Layout()end
local refresh=O.RequestRefresh
function O:RequestRefresh(...)
 local previous=self.requested;refresh(self,...);if self.requested~=previous then H:RequestSync()end
end
function H:RefreshViews()
 if self.eventsFrame and self.eventsFrame:IsShown()then self:RefreshWindows()end
 self:RefreshMembers()
 if self.pinsFrame and self.pinsFrame:IsShown()then self:ShowPins()end
end
