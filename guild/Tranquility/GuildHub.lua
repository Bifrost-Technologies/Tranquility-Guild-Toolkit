-- Guild board: native sender identity owns posts, RSVPs and declared roles.
local T,A=Tranquility,TranquilityAccess
local H={prefix='TQHUB1',queue={},syncRecords={},incoming={},windows={},counter=0};T.guildHub=H
local function now()return GetServerTime()end
local function pub(v)return A:Public(v)end
local function read(fn,...)return A:Read(fn,...)end
local function clean(v,max)v=pub(v);return type(v)=='string'and #v>0 and #v<=max and not v:find('[%c]')and v end
local function paragraph(v,max)v=pub(v);return type(v)=='string'and #v>0 and #v<=max and not v:gsub('\n',''):find('[%c]')and v end
local function integer(n,lo,hi)n=pub(n);return type(n)=='number'and n==n and n%1==0 and n>=lo and n<=hi end
local function key(who)return A:Key(who)end
local function me()return read(GetUnitName,'player',true)end
local function hex(s)return(s:gsub('.',function(c)return('%02x'):format(c:byte())end))end
local function unhex(s,max)if type(s)~='string'or #s>max*2 or #s%2~=0 or s:find('[^%x]')then return end;return(s:gsub('..',function(c)return string.char(tonumber(c,16))end))end
local function fields(s)local out={};for x in(s..'|'):gmatch('(.-)|')do out[#out+1]=x;if #out>12 then return end end;return out end
local function count(t)local n=0;for _ in pairs(t)do n=n+1 end;return n end
H.Hex,H.Unhex=hex,unhex
function H:Scope()
 local guild=read(GetGuildInfo,'player');local realm=read(GetNormalizedRealmName)or read(GetRealmName)
 if not clean(guild,160)or not clean(realm,100)then return end
 return realm:lower()..':'..guild:lower()..':'..tostring(read(UnitFactionGroup,'player')or '')
end
function H:DB()
 local scope=self:Scope();if not scope then return end
 TranquilityDB=type(TranquilityDB)=='table'and TranquilityDB or {}
 local root=TranquilityDB.guildHub
 if type(root)~='table'then root={};TranquilityDB.guildHub=root end
 if self.scope~=scope then self.queue={};self.syncRecords={};self.incoming={};self.pending={};self.windows={};self.requested=nil;self.replied=nil;self.lastReceived=nil;self.pruned=nil;self.database=nil;self.scope=scope;if type(A.RefreshRoster)=='function'then A:RefreshRoster()end end
 local db=root[scope];if type(db)~='table'then db={};root[scope]=db end
 if not integer(db.serial,0,1000000000)then db.serial=0 end
 for _,name in ipairs({'events','pins','roles'})do if type(db[name])~='table'then db[name]={}end end
 if self.database~=db then
  for _,name in ipairs({'events','pins','roles'})do
   local n=0;local limit=name=='roles'and 2000 or name=='events'and 32 or 16
   for id,r in pairs(db[name])do
    local valid=type(r)=='table'and clean(r.author,100)and integer(r.rev,now()-(name=='events'and 31622400 or 2678400),now()+30)
    if name~='roles'then valid=valid and clean(r.id,32)and r.id:match('^%d+%-%d+$')and id==key(r.author)..':'..r.id and clean(r.title,80)and paragraph(r.body,480)and(name~='events'or integer(r.starts,now()-86400,now()+31622400))
    else valid=valid and id==key(r.author)and ({T=true,H=true,D=true,U=true})[r.role]end
    if not valid or n>=limit then db[name][id]=nil else
     n=n+1
     r.deleted=r.deleted==true
     if name=='events'then
      r.signups=type(r.signups)=='table'and r.signups or {};local signups=0
      for sender,s in pairs(r.signups)do if type(s)~='table'or not clean(s.name,100)or sender~=key(s.name)or not ({Y=true,M=true,N=true})[s.status]or not ({T=true,H=true,D=true,U=true})[s.role]or not integer(s.rev,now()-31622400,now()+30)or signups>=200 then r.signups[sender]=nil else signups=signups+1 end end
     end
    end
   end
  end
  self.database=db
 end
 if not self.pruned or now()-self.pruned>=60 then
  self.pruned=now()
  for id,r in pairs(db.events)do if r.starts<now()-86400 then db.events[id]=nil end end
  for id,r in pairs(db.pins)do if now()-r.rev>2678400 then db.pins[id]=nil end end
  for id,r in pairs(db.roles)do if now()-r.rev>604800 then db.roles[id]=nil end end
 end
 return db
end
function H:IsAdmin(who)who=who or me();return clean(who,100)and A:Allowed()and A:Member(who)and A:Admin(who)or false end
function H:Changed()
 if T.guildOverview then T.guildOverview.dirty=true end
 if self.RefreshViews then self:RefreshViews()elseif self.RefreshWindows then self:RefreshWindows()end
end
function H:Send(body)
 if not A:Allowed()or type(body)~='string'or #body>1800 then return false,'Guild connection unavailable.'end
 if not self:DB()then return false,'Native guild identity is not ready.'end;local total=math.ceil(#body/180)
 if #self.queue+total>160 then return false,'Guild board is busy. Try again shortly.'end
 self.counter=self.counter+1;local id=tostring(now())..'-'..self.counter
 for i=1,total do self.queue[#self.queue+1]={scope=self.scope,text=table.concat({'F',id,i,total,body:sub((i-1)*180+1,i*180)},'|'),attempts=0}end
 return true
end
function H:Packet(kind,r)
 return table.concat({kind,r.id,r.rev,r.starts or 0,hex(r.title),hex(r.body),r.deleted and '1'or '0'},'|')
end
function H:Apply(body,sender)
 body=pub(body);if not clean(body,1800)then return false end
 if not A:Allowed()or not clean(sender,100)or not A:Member(sender)then return false end
 local p=fields(body);if not p then return false end
 local db=self:DB();if not db then return false end
 if p[1]=='E'or p[1]=='P'then
  if #p~=7 or not self:IsAdmin(sender)or not p[2]:match('^%d+%-%d+$')or #p[2]>32 or(p[7]~='0'and p[7]~='1')then return false end
  local rev,starts=tonumber(p[3]),tonumber(p[4]);local title,bodyText=unhex(p[5],80),unhex(p[6],480)
  if not integer(rev,now()-(p[1]=='E'and 31622400 or 2678400),now()+30)or not clean(title,80)or not paragraph(bodyText,480)then return false end
  if p[1]=='E'and not integer(starts,now()-86400,now()+31622400)then return false end
  if p[1]=='P'and starts~=0 then return false end
  local bucket=p[1]=='E'and db.events or db.pins;local id=key(sender)..':'..p[2];local old=bucket[id]
  if old and rev<=old.rev or not old and count(bucket)>=(p[1]=='E'and 32 or 16)then return false end
  bucket[id]={id=p[2],author=sender,title=title,body=bodyText,rev=rev,starts=starts,deleted=p[7]=='1',signups=old and old.signups or {}}
  if p[1]=='E'and self.pending then for pendingKey,row in pairs(self.pending)do if now()-row.at>60 then self.pending[pendingKey]=nil elseif row.event==id then self.pending[pendingKey]=nil;if A:Member(row.sender)then self:Apply(row.body,row.sender)end end end end
 elseif p[1]=='S'then
  if #p~=6 then return false end
  local author=unhex(p[2],100);local rev=tonumber(p[6]);if not clean(author,100)or not A:Member(author)or not p[3]:match('^%d+%-%d+$')or #p[3]>32 or not ({Y=true,M=true,N=true})[p[4]]or not({T=true,H=true,D=true,U=true})[p[5]]or not integer(rev,now()-31622400,now()+30)then return false end
  local eventKey=key(author)..':'..p[3];local event=db.events[eventKey]
  if not event then self.pending=self.pending or {};for k,row in pairs(self.pending)do if now()-row.at>60 then self.pending[k]=nil end end;if count(self.pending)<200 then self.pending[eventKey..':'..key(sender)]={at=now(),event=eventKey,body=body,sender=sender};return true end;return false end
  if event.deleted or event.starts<now()-14400 then return false end
  local k=key(sender);local old=event.signups[k]
  if old and old.rev>=rev or not old and count(event.signups)>=200 then return false end
  event.signups[k]={name=sender,status=p[4],role=p[5],rev=rev}
 elseif p[1]=='R'then
  local rev=tonumber(p[3]);if #p~=3 or not({T=true,H=true,D=true,U=true})[p[2]]or not integer(rev,now()-604800,now()+30)then return false end
  local k=key(sender);local old=db.roles[k];if old and old.rev>=rev or not old and count(db.roles)>=2000 then return false end
  db.roles[k]={author=sender,role=p[2],rev=rev}
 elseif p[1]=='Q'then
  if #p~=2 or not integer(tonumber(p[2]),now()-90,now()+10)or self.replied and now()-self.replied<60 or #self.syncRecords>0 then return false end
  self.replied=now();local mine=key(me())
  for _,pair in ipairs({{'E',db.events},{'P',db.pins}})do for _,r in pairs(pair[2])do if key(r.author)==mine and self:IsAdmin(me())then self.syncRecords[#self.syncRecords+1]=self:Packet(pair[1],r)end end end
  local role=db.roles[mine];if role and now()-role.rev<=604800 then self.syncRecords[#self.syncRecords+1]='R|'..role.role..'|'..role.rev end
  for _,event in pairs(db.events)do local s=event.signups[mine];if s then self.syncRecords[#self.syncRecords+1]=table.concat({'S',hex(event.author),event.id,s.status,s.role,s.rev},'|')end end
  return true
 else return false end
 self:Changed();return true
end
-- Parse four header separators; the payload is deliberately opaque until assembly.
function H:Receive(message,sender,channel)
 if issecretvalue and(issecretvalue(message)or issecretvalue(sender)or issecretvalue(channel))then return false end
 if not A:Allowed()or channel~='GUILD'or not clean(sender,100)or not A:Member(sender)or not clean(message,240)then return false end
 self:DB();local id,partText,totalText,chunk=message:match('^F|(%d+%-%d+)|(%d+)|(%d+)|(.*)$')
 local part,total=tonumber(partText),tonumber(totalText)
 if not id or #id>32 or not integer(total,1,10)or not integer(part,1,total)or #chunk>180 then return false end
 local k=key(sender);local win=self.windows[k]
 for name,r in pairs(self.windows)do if now()-r.at>60 then self.windows[name]=nil end end
 if not win then if count(self.windows)>=200 then return false end;win={at=now(),n=0};self.windows[k]=win end
 if win.at~=now()then win.at=now();win.n=0 end;if win.n>=20 then return false end;win.n=win.n+1
 for name,r in pairs(self.incoming)do if now()-r.at>15 then self.incoming[name]=nil end end
 local assemblyKey=k..':'..id;local r=self.incoming[assemblyKey]
 if not r then if count(self.incoming)>=32 then return false end;r={at=now(),total=total,parts={},n=0};self.incoming[assemblyKey]=r end
 if r.total~=total or r.parts[part]and r.parts[part]~=chunk then self.incoming[assemblyKey]=nil;return false end
 if not r.parts[part]then r.parts[part]=chunk;r.n=r.n+1 end
 if r.n==total then self.incoming[assemblyKey]=nil;local body=table.concat(r.parts);local ok=self:Apply(body,sender);if ok and body:sub(1,1)~='Q'and key(sender)~=key(me())then self.lastReceived=now()end;return ok end
 return true
end
function H:RequestSync()
 if not A:Allowed()or self.requested and now()-self.requested<60 then return false end
 local ok=self:Send('Q|'..now());if ok then self.requested=now()end;return ok
end
function H:Publish(kind,title,body,starts,id,deleted)
 if not self:IsAdmin(me())then return false,'Only the guild master or configured guild admins can publish.'end
 title,body=pub(title),pub(body);if kind=='P'then starts=0 end
 if type(body)=='string'then body=body:gsub('\r\n','\n')end
 if not clean(title,80)or not paragraph(body,480)or not({E=true,P=true})[kind]then return false,'Use a short title and details (80 / 480 bytes max); line breaks are allowed.'end
 if kind=='E'and not integer(starts,now()+60,now()+31622400)and not deleted then return false,'Choose a future event time within one year.'end
 local db=self:DB();if not db then return false,'Native guild identity is not ready.'end;local bucket=kind=='E'and db.events or db.pins
 if id and(not bucket[key(me())..':'..id])then return false,'Only the original author can change this post.'end
 if not id then db.serial=db.serial+1;id=now()..'-'..db.serial end
 local old=bucket[key(me())..':'..id];local rev=math.max(now(),old and old.rev+1 or now())
 local r={id=id,author=me(),title=title,body=body,starts=starts or 0,rev=rev,deleted=deleted==true}
 local packet=self:Packet(kind,r)
 if not old and count(bucket)>=(kind=='E'and 32 or 16)then return false,'Retained-record limit reached. Old records expire automatically.'end
 local ok,reason=self:Send(packet);if not ok then return false,reason end
 if not self:Apply(packet,me())then return false,'Post could not be saved.'end
 return true,'Saved locally and queued for guild sync; delivery is not yet confirmed.',bucket[key(me())..':'..id]
end
function H:RSVP(event,status,role)
 if not event or not A:Allowed()or not clean(me(),100)or not A:Member(me())or not({Y=true,M=true,N=true})[status]or not({T=true,H=true,D=true,U=true})[role]then return false,'Choose a valid event response.'end
 local db=self:DB();if not db or db.events[key(event.author)..':'..event.id]~=event then return false,'Refresh the current guild event before responding.'end
 local old=event.signups[key(me())];local rev=math.max(now(),old and old.rev+1 or now())
 local packet=table.concat({'S',hex(event.author),event.id,status,role,rev},'|')
 if event.deleted or event.starts<now()-14400 then return false,'Event is closed.'end
 if not old and count(event.signups)>=200 then return false,'This event has reached 200 responses.'end
 local ok,reason=self:Send(packet);if not ok then return false,reason end
 return self:Apply(packet,me()),'Response saved locally and queued for guild sync.'
end
function H:SetRole(role)
 if not({T=true,H=true,D=true,U=true})[role]or not A:Allowed()or not clean(me(),100)or not A:Member(me())then return false end
 local db=self:DB();local old=db and db.roles[key(me())];local rev=math.max(now(),old and old.rev+1 or now());local packet='R|'..role..'|'..rev
 local ok=self:Send(packet);if not ok then return false end;return self:Apply(packet,me())
end
function H:List(kind)
 local db=self:DB();local out={};if not db then return out end
 for _,r in pairs(kind=='E'and db.events or db.pins)do if not r.deleted and A:Member(r.author)and self:IsAdmin(r.author)and(kind~='E'or r.starts>=now()-14400)then out[#out+1]=r end end
 table.sort(out,function(a,b)if kind=='E'and a.starts~=b.starts then return a.starts<b.starts end;if a.rev~=b.rev then return a.rev>b.rev end;return a.author..a.id<b.author..b.id end);return out
end
function H:Responses(event)
 local result={Y=0,M=0,N=0,members={}}
 for _,s in pairs(event.signups or {})do if A:Member(s.name)then result[s.status]=result[s.status]+1;result.members[#result.members+1]=s end end
 table.sort(result.members,function(a,b)return a.name<b.name end);return result
end
function H:RoleSummary(model)
 local db=self:DB();local result={T=0,H=0,D=0,U=0,native=0,declared=0,members={T={},H={},D={},U={}},rows={T={},H={},D={},U={}}};local live={}
 local units={'player'};for i=1,4 do units[#units+1]='party'..i end;for i=1,40 do units[#units+1]='raid'..i end
 for _,unit in ipairs(units)do local guid=read(UnitGUID,unit);local role=read(UnitGroupRolesAssigned,unit);if type(guid)=='string'and({TANK=true,HEALER=true,DAMAGER=true})[role]then live[guid]=({TANK='T',HEALER='H',DAMAGER='D'})[role]end end
 for _,g in ipairs(model.classes or {})do for _,m in ipairs(g.members)do if m.online then
  local member=A:Member(m.name);local role=member and live[member.guid];local source=role and 'Native group role'
  local saved=db and db.roles[key(m.name)]
  if not role and saved and now()-saved.rev<=604800 and saved.role~='U'then role=saved.role;source='Member-declared'end
  role=role or 'U';result[role]=result[role]+1;result.members[role][#result.members[role]+1]=m.name..' · '..(source or 'Unknown')
  result.rows[role][#result.rows[role]+1]=m
  if source then result[source=='Native group role'and 'native'or 'declared']=result[source=='Native group role'and 'native'or 'declared']+1 end
 end end end
 return result
end
function H:Pump()
 if #self.queue==0 and #self.syncRecords==0 then return end
 if not A:Allowed()then self.queue={};self.syncRecords={};return end
 self:DB()
 if #self.queue<12 and #self.syncRecords>0 then local body=self.syncRecords[1];if self:Send(body)then table.remove(self.syncRecords,1)end end
 local packet=self.queue[1];if not packet then return end
 if packet.scope~=self.scope then table.remove(self.queue,1);return end
 local send=C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage
 if type(send)~='function'then table.remove(self.queue,1);self.delivery='Native addon transport unavailable.';return end
 local ok,result=pcall(send,self.prefix,packet.text,'GUILD')
 local success=ok and(result==nil or result==true or result==0 or Enum and Enum.SendAddonMessageResult and result==Enum.SendAddonMessageResult.Success)
 if success then table.remove(self.queue,1);self.delivery='Native send attempted; peer delivery is not confirmed.'else packet.attempts=packet.attempts+1;self.delivery='Guild sync delayed.';if packet.attempts>=3 then table.remove(self.queue,1)end end
end
local frame=CreateFrame('Frame');local elapsed=0
local function registerPrefix()local register=C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or RegisterAddonMessagePrefix;if register then pcall(register,H.prefix)end end
registerPrefix()
pcall(frame.RegisterEvent,frame,'CHAT_MSG_ADDON');pcall(frame.RegisterEvent,frame,'PLAYER_LOGIN')
for _,event in ipairs({'GROUP_ROSTER_UPDATE','PLAYER_ROLES_ASSIGNED','ROLE_CHANGED_INFORM'})do pcall(frame.RegisterEvent,frame,event)end
frame:SetScript('OnEvent',function(_,event,...)
 if event=='PLAYER_LOGIN'then registerPrefix()
 elseif event=='CHAT_MSG_ADDON'then local prefix,message,channel,sender=...;if prefix==H.prefix then pcall(H.Receive,H,message,sender,channel)end
 else H:Changed()end
end)
frame:SetScript('OnUpdate',function(_,dt)if #H.queue==0 and #H.syncRecords==0 then return end;elapsed=elapsed+dt;if elapsed>=.5 then elapsed=0;H:Pump()end end)
