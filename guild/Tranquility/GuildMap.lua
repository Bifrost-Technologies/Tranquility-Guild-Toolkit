-- Guild members running this addon automatically share public native coordinates.
local T,A=Tranquility,TranquilityAccess
local M={prefix='TQPOS1',peers={},pins={},zones={},rosterMembers={},ttl=20,interval=5};T.guildMap=M
local function read(fn,...)return A:Read(fn,...)end
local function num(v,lo,hi)return type(v)=='number'and v==v and v>=lo and v<=hi end
local function now()return GetTime()end
-- Contain failures in this feature only. Never replace the game's error handler.
function M:Guard(fn,...)
 return pcall(fn,...)
end
local function text(v)v=A:Public(v);return type(v)=='string'and #v<=200 and not v:find('[%c|]')and v~=''and v or nil end
function M:ReadRoster()
 local count=read(GetNumGuildMembers)
 if not num(count,0,2000)or type(GetGuildRosterInfo)~='function'then return end
 local zones,members={},{}
 for i=1,count do
  -- One unreadable member must not discard the rest of the roster.
  self:Guard(function()
   local _,name,_,_,_,_,zone,_,_,online=pcall(GetGuildRosterInfo,i)
   name,zone,online=text(name),text(zone),A:Public(online)
   if name and (online==true or online==1)then
    local key=A:Key(name)
    if not members[key]then
     members[key]={name=name,zone=zone}
     if zone then local z=zones[zone]or {name=zone,count=0,names={}};zones[zone]=z;z.count=z.count+1;z.names[#z.names+1]=name end
    end
   end
  end)
 end
 for _,zone in pairs(zones)do table.sort(zone.names)end
 self.zones,self.rosterMembers,self.rosterAt=zones,members,now();self.dirty=true
end
function M:RefreshZoneTooltip()
 local tip=self.zoneTooltip;if not tip or not tip:IsShown()then return end
 local zone=self.zones[self.tooltipZone];local names=zone and zone.names or {};local count=#names
 self.tooltipOffset=math.min(math.max(0,self.tooltipOffset or 0),math.max(0,count-10))
 tip.title:SetText(self.tooltipZone or '')
 tip.stats:SetText(count..(count==1 and ' player in zone'or ' players in zone'))
 local shown=math.min(10,count)
 tip:SetSize(310,72+shown*19+(count>10 and 22 or 0))
 for i,label in ipairs(tip.names)do
  local index=self.tooltipOffset+i;local name=names[index]
  if i<=shown and name then label:SetText(index..'. '..name);label:Show()else label:Hide()end
 end
 tip.updating=true
 tip.scroll:SetMinMaxValues(0,math.max(0,count-10));tip.scroll:SetValue(self.tooltipOffset)
 if count>10 then
  tip.scroll:Show();tip.footer:SetText((self.tooltipOffset+1)..'–'..math.min(count,self.tooltipOffset+10)..' of '..count..' · Scroll');tip.footer:Show()
 else tip.scroll:Hide();tip.footer:Hide()end
 tip.updating=nil
end
function M:ScrollZoneTooltip(delta)
 local zone=self.zones[self.tooltipZone];local count=zone and #zone.names or 0
 self.tooltipOffset=math.min(math.max(0,(self.tooltipOffset or 0)-delta),math.max(0,count-10));self:RefreshZoneTooltip()
end
function M:ShowZoneTooltip(pin)
 if not pin.peer or not pin.peer.zone then return end
 if GameTooltip then GameTooltip:Hide()end
 local tip=self.zoneTooltip
 if not tip then
  tip=CreateFrame('Frame',nil,UIParent,'BackdropTemplate');self.zoneTooltip=tip
  tip:SetFrameStrata('TOOLTIP');tip:SetClampedToScreen(true);tip:EnableMouse(true);tip:EnableMouseWheel(true)
  tip:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=12});tip:SetBackdropColor(.035,.045,.06,.98)
  local function label(font,x,y,w)
   local t=tip:CreateFontString(nil,'OVERLAY',font);t:SetPoint('TOPLEFT',x,y);t:SetWidth(w);t:SetJustifyH('LEFT');return t
  end
  tip.title=label('GameFontNormal',12,-12,280);tip.stats=label('GameFontHighlightSmall',12,-36,280);tip.names={}
  for i=1,10 do tip.names[i]=label('GameFontHighlightSmall',12,-61-(i-1)*19,260)end
  tip.footer=tip:CreateFontString(nil,'OVERLAY','GameFontDisableSmall');tip.footer:SetPoint('BOTTOMLEFT',12,12)
  tip.scroll=CreateFrame('Slider',nil,tip,'UIPanelScrollBarTemplate');tip.scroll:SetPoint('TOPRIGHT',-14,-75);tip.scroll:SetPoint('BOTTOMRIGHT',-14,36);tip.scroll:SetOrientation('VERTICAL');tip.scroll:SetValueStep(1)
  if tip.scroll.SetObeyStepOnDrag then tip.scroll:SetObeyStepOnDrag(true)end
  tip.scroll:SetScript('OnValueChanged',function(_,value)M:Guard(function()if not tip.updating then M.tooltipOffset=math.floor(value+.5);M:RefreshZoneTooltip()end end)end)
  tip:SetScript('OnMouseWheel',function(_,delta)M:Guard(M.ScrollZoneTooltip,M,delta)end)
  tip:SetScript('OnEnter',function()tip.inside=true end)
  tip:SetScript('OnLeave',function()tip.inside=false;tip.leaveAt=now()+.2 end)
  local elapsed=0
  tip:SetScript('OnUpdate',function(_,dt)
   elapsed=elapsed+dt;if elapsed<.05 then return end;elapsed=0
   M:Guard(function()
    local owner=M.tooltipOwner
    if not A:Allowed()or not WorldMapFrame or not WorldMapFrame:IsShown()or not owner or not owner:IsShown()or not owner.peer or owner.peer.zone~=M.tooltipZone then tip:Hide();return end
    if not tip.inside and not tip.pinInside and read(MouseIsOver,tip)~=true and read(MouseIsOver,owner)~=true and now()>=(tip.leaveAt or 0)then tip:Hide()end
   end)
  end)
 end
 if self.tooltipZone~=pin.peer.zone then self.tooltipOffset=0 end
 self.tooltipZone,self.tooltipOwner=pin.peer.zone,pin
 tip.inside=false;tip.pinInside=true;tip.leaveAt=nil
 tip:ClearAllPoints();tip:SetPoint('TOPLEFT',pin,'TOPRIGHT',10,0);tip:Show();self:RefreshZoneTooltip()
end
-- Use native localized map names. Never guess a map for an ambiguous zone name.
function M:ZoneMarkers(map)
 if self.zoneMap==map and self.zoneMarkers then return self.zoneMarkers end
 local candidates={};local function add(info)
  if type(info)~='table'then return end
  local name,id=text(info.name),A:Public(info.mapID)
  if name and num(id,1,999999)then
   if candidates[name]and candidates[name]~=id then candidates[name]=false
   elseif candidates[name]==nil then candidates[name]=id end
  end
 end
 local info=C_Map and read(C_Map.GetMapInfo,map);add(info)
 local children=C_Map and read(C_Map.GetMapChildrenInfo,map,nil,true)
 if type(children)=='table'then for i=1,math.min(#children,2000)do self:Guard(add,children[i])end end
 -- On a zone map its own name is authoritative over duplicate child floors.
 if type(info)=='table'then local name=text(info.name);if name then candidates[name]=map end end
 local markers={}
 for name,id in pairs(candidates)do
  if id then markers[#markers+1]={zone=name,map=id,x=.5,y=.5}end
 end
 self.zoneMap,self.zoneMarkers=map,markers;return markers
end
function M:Position()
 if not C_Map then return end
 local map=read(C_Map.GetBestMapForUnit,'player')
 if not num(map,1,999999)or map%1~=0 then return end
 local p=read(C_Map.GetPlayerMapPosition,map,'player');if not p or not p.GetXY then return end
 local ok,x,y=pcall(p.GetXY,p);x,y=A:Public(x),A:Public(y)
 if ok and num(x,0,1)and num(y,0,1)then return {map=map,x=x,y=y,at=now()}end
end
function M:Prune()
 local at=now()
 for key,p in pairs(self.peers)do
  local ok,keep=self:Guard(function()return num(p.at,0,at)and at-p.at<self.ttl and A:Member(p.name)end)
  if not ok or not keep then self.peers[key]=nil;self.dirty=true end
 end
end
function M:Receive(prefix,message,channel,sender)
 if not A:Allowed()or prefix~=self.prefix or channel~='GUILD' then return end
 message,sender=A:Public(message),A:Public(sender)
 if type(message)~='string'or #message>80 or type(sender)~='string'or not A:Member(sender)then return end
 local key=A:Key(sender);if key==A:Key(read(GetUnitName,'player',true))then return end
 local m,x,y=message:match('^1:(%d+):(%d+):(%d+)$');m,x,y=tonumber(m),tonumber(x),tonumber(y)
 if not num(m,1,999999)or not num(x,0,100000)or not num(y,0,100000)then return end
 local old=self.peers[key];if old and now()-old.at<1 then return end
 if not old then local count=0;for _ in pairs(self.peers)do count=count+1 end;if count>=2000 then return end end
 self.peers[key]={name=sender,map=m,x=x/100000,y=y/100000,at=now()}
 self.dirty=true
end
function M:Send()
 if not A:Allowed()then return end
 local p=self:Position();self.own=p;if not p then self.status='Native position unavailable';return end
 local send=C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage
 if not self.registered or not send then self.status='Guild transport unavailable';return end
 local ok,result=pcall(send,self.prefix,('1:%d:%d:%d'):format(p.map,math.floor(p.x*100000+.5),math.floor(p.y*100000+.5)),'GUILD')
 self.status=ok and (result==nil or result==true or result==0)and 'Automatic guild sharing active (delivery unconfirmed)'or 'Guild send unavailable or throttled'
end
function M:Project(p,map)
 if type(p)~='table'or not num(p.map,1,999999)or not num(p.x,0,1)or not num(p.y,0,1)then return end
 if p.map==map then return p.x,p.y end
 if not C_Map or not C_Map.GetWorldPosFromMapPos or not C_Map.GetMapPosFromWorldPos or not CreateVector2D then return end
 local ok,continent,world=pcall(C_Map.GetWorldPosFromMapPos,p.map,CreateVector2D(p.x,p.y))
 continent,world=A:Public(continent),A:Public(world);if not ok or not continent or not world then return end
 local good,_,v=pcall(C_Map.GetMapPosFromWorldPos,continent,world,map);v=A:Public(v)
 if not good or not v or not v.GetXY then return end
 local valid,x,y=pcall(v.GetXY,v);x,y=A:Public(x),A:Public(y)
 if valid and num(x,0,1)and num(y,0,1)then return x,y end
end
function M:ApplyZoneEmblem(pin)
 if not pin.emblem then
  pin.badge=pin:CreateTexture(nil,'BACKGROUND');pin.border=pin:CreateTexture(nil,'ARTWORK');pin.emblem=pin:CreateTexture(nil,'OVERLAY')
  for _,t in ipairs({pin.badge,pin.border})do t:SetPoint('TOP',pin,'TOP',0,0);t:SetSize(28,28);t:SetTexture('Interface\\GuildFrame\\GuildFrame')end
  pin.badge:SetTexCoord(.63183594,.69238281,.61914063,.74023438)
  pin.border:SetTexCoord(.63183594,.69238281,.74414063,.86523438)
  pin.emblem:SetPoint('TOP',pin,'TOP',0,-2);pin.emblem:SetSize(23,26)
 end
 if not self.tabardAt or now()-self.tabardAt>=30 then
  self.tabard=read(C_GuildInfo and C_GuildInfo.GetGuildTabardInfo,'player');self.tabardAt=now()
 end
 local info=self.tabard;local drawn=false
 if type(info)=='table'and type(A:Public(info.emblemFileID))=='number'and type(SetLargeGuildTabardTextures)=='function'then
  drawn=pcall(SetLargeGuildTabardTextures,'player',pin.emblem,pin.badge,pin.border,info)
 end
 if not drawn then
  pin.emblem:SetTexture('Interface\\GuildFrame\\GuildLogo-NoLogo');pin.emblem:SetTexCoord(0,1,0,1);pin.emblem:SetVertexColor(1,1,1)
  pin.badge:SetVertexColor(.16,.19,.23);pin.border:SetVertexColor(.7,.75,.8)
 end
 pin:SetSize(30,40);pin.dot:Hide()
 pin.badge:Show();pin.border:Show();pin.emblem:Show()
 pin.label:ClearAllPoints();pin.label:SetPoint('TOP',pin,'TOP',0,-27);pin.label:SetTextColor(1,1,1)
 if pin.label.SetShadowColor then pin.label:SetShadowColor(0,0,0,1);pin.label:SetShadowOffset(1,-1)end
end
function M:PrecisePinSize(map)
 local size=16 -- Native Classic party marker fallback.
 self:Guard(function()
  if type(map.EnumerateDataProviders)~='function'then return end
  local count=0
  for provider in map:EnumerateDataProviders()do
   count=count+1;if count>32 then break end
   local sizes=read(provider.GetUnitPinSizesTable,provider)
   if type(sizes)=='table'and num(sizes.party,1,64)then size=sizes.party;break end
  end
 end)
 local scale=read(map.GetCanvasScale,map)
 if num(scale,.05,20)then return size/scale end
 return size
end
function M:CreatePin(canvas)
 local pin=CreateFrame('Button',nil,canvas);pin:SetSize(16,16)
 pin.dot=pin:CreateTexture(nil,'OVERLAY');pin.dot:SetAllPoints(pin);pin.dot:SetTexture('Interface\\AddOns\\Tranquility\\GuildPlayerDot')
 pin.label=pin:CreateFontString(nil,'OVERLAY','GameFontNormalSmall')
 pin:SetScript('OnEnter',function(b)M:Guard(function()
  if not b.peer then return end
  if b.peer.zone then M:ShowZoneTooltip(b);return end
  if M.zoneTooltip then M.zoneTooltip:Hide()end
  if not GameTooltip then return end
  local r=b.peer;GameTooltip:SetOwner(b,'ANCHOR_RIGHT')
  if not r.zone then
   GameTooltip:SetText(r.name..' · Guild member')
   GameTooltip:AddLine(('%.1f, %.1f · %ds old'):format(r.x*100,r.y*100,math.floor(now()-r.at)))
   GameTooltip:AddLine('White / blue / gold dot: precise guild report; layer not verified.')
  end
  GameTooltip:Show()
 end)end)
 pin:EnableMouseWheel(true)
 pin:SetScript('OnMouseWheel',function(_,delta)M:Guard(M.ScrollZoneTooltip,M,delta)end)
 pin:SetScript('OnLeave',function()M:Guard(function()
  if M.zoneTooltip and M.tooltipOwner==pin then M.zoneTooltip.pinInside=false;M.zoneTooltip.leaveAt=now()+.2 end
  if GameTooltip then GameTooltip:Hide()end
 end)end)
 return pin
end
function M:Render()
 local function hide()if self.rendered then for _,pin in ipairs(self.pins)do pin:Hide()end;self.rendered=nil end end
 if not A:Allowed()then hide();return end
 local f=WorldMapFrame;if not f or f.IsForbidden and f:IsForbidden()or not f:IsShown()or not f.GetMapID then hide();return end
 local canvas=f.GetCanvas and f:GetCanvas();if not canvas or canvas.IsForbidden and canvas:IsForbidden()then return end
 local width,height=canvas:GetWidth(),canvas:GetHeight();local map=f:GetMapID();local index=0
 if not num(width,1,100000)or not num(height,1,100000)then return end
 local pinSize=self:PrecisePinSize(f)
 if self.rendered and self.pinSize==pinSize and not self.dirty and not self.mapDirty and self.mapID==map and self.width==width and self.height==height then return end
 self.pinSize=pinSize;self.mapID,self.width,self.height=map,width,height;self.mapDirty=false
 for _,pin in ipairs(self.pins)do pin:Hide()end
 self.rendered=true
 local created=0
 local function draw(p,x,y,zone)
  if not num(x,0,1)or not num(y,0,1)or index>=2000 then return end
  local slot=index+1;local pin=self.pins[slot]
  if not pin then
   if created>=25 then self.mapDirty=true;return end;created=created+1
   pin=self:CreatePin(canvas);self.pins[slot]=pin
  end
  pin:SetParent(canvas);pin.peer=p;pin.kind=zone and 'zone'or 'precise'
  if zone then self:ApplyZoneEmblem(pin);pin.label:SetText(tostring(p.count))
  else
   if pin.emblem then pin.emblem:Hide();pin.badge:Hide();pin.border:Hide()end
   pin:SetSize(self.pinSize or 16,self.pinSize or 16);pin.dot:Show();pin.label:SetText('')
  end
  pin:ClearAllPoints();pin:SetPoint('CENTER',canvas,'TOPLEFT',x*width,-y*height);pin:Show();index=slot
 end
 -- Each coordinate conversion and pin is isolated; a bad report cannot stop others.
 for _,anchor in ipairs(self:ZoneMarkers(map))do
  local zone=self.zones[anchor.zone]
  if zone then self:Guard(function()local x,y=self:Project(anchor,map);draw({zone=zone.name,count=zone.count},x,y,true)end)end
 end
 for key,p in pairs(self.peers)do
  local ok=self:Guard(function()
   if not num(p.x,0,1)or not num(p.y,0,1)or not num(p.map,1,999999)then self.peers[key]=nil;self.dirty=true;return end
   local x,y=self:Project(p,map);draw(p,x,y,false)
  end)
  if not ok then self.peers[key]=nil;self.dirty=true end
 end
end
function M:Refresh()
 if not self.frame or not self.frame:IsShown()then return end
 local rows=self.rows
 if not rows or self.listDirty or self.dirty then
  rows={};local seen={}
  for key,p in pairs(self.rosterMembers)do rows[#rows+1]=self.peers[key]or p;seen[key]=true end
  for key,p in pairs(self.peers)do if not seen[key]then rows[#rows+1]=p end end
  table.sort(rows,function(a,b)return a.name<b.name end);self.rows=rows;self.listDirty=false
 end
 local pages=math.max(1,math.ceil(#rows/15));self.page=math.min(self.page or 1,pages)
 local lines={};for i=(self.page-1)*15+1,math.min(self.page*15,#rows)do local p=rows[i]
  self:Guard(function()
   if p.map then
    local info=C_Map and read(C_Map.GetMapInfo,p.map);local zone=type(info)=='table'and text(info.name)
    lines[#lines+1]=('%s · %s · Cyan G · %.1f, %.1f · %ds old'):format(p.name,zone or ('Map '..p.map),p.x*100,p.y*100,math.floor(now()-p.at))
   else lines[#lines+1]=p.name..' · '..(p.zone or 'Zone unavailable')..' · Roster zone only' end
  end)
 end
 self.summary:SetText((self.status or 'Waiting for native position')..'\n'..#rows..' guild members · Guild emblem + count = zone total; white / blue / gold dot = precise report · Page '..self.page..'/'..pages..'\n\n'..table.concat(lines,'\n'))
end
function M:Show()
 if not A:Require()then return end
 if not self.frame then
  local U=T.featureUI;self.frame=U.Panel('TranquilityGuildMap','TRANQUILITY / GUILD MAP',940,700)
  U.Label(self.frame,'Guild emblems show online member counts at zone centers. Hover for the player list; scroll when there are more than ten. White / blue / gold dots show fresh guild coordinates at party-marker size. Automatic sharing: every 5s; reports expire after 20s. No movement history; layers may overlap.',24,-56,890,75)
  U.Button(self.frame,'Open world map',24,-144,260,function()self:Guard(function()if WorldMapFrame then WorldMapFrame:Show()end end)end)
  U.Button(self.frame,'Previous members',310,-144,260,function()self:Guard(function()self.page=math.max(1,(self.page or 1)-1);self:Refresh()end)end)
  U.Button(self.frame,'Next members',596,-144,260,function()self:Guard(function()self.page=(self.page or 1)+1;self:Refresh()end)end)
  self.summary=U.Label(self.frame,'',24,-200,890,440)
 end
 self.frame:Show();self:Refresh()
end
local frame=CreateFrame('Frame')
for _,event in ipairs({'PLAYER_LOGIN','CHAT_MSG_ADDON','PLAYER_GUILD_UPDATE','GUILD_ROSTER_UPDATE'})do pcall(frame.RegisterEvent,frame,event)end
local function eventHandler(_,event,...)
 if event=='PLAYER_LOGIN'then
  local register=C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or RegisterAddonMessagePrefix
  if register then local ok,value=pcall(register,M.prefix);M.registered=ok and value~=false end
  M.rosterPending=true;M:Guard(M.Send,M)
 elseif event=='CHAT_MSG_ADDON'then M:Receive(...)
 else M.rosterPending=true;M:Guard(M.Prune,M) end
end
frame:SetScript('OnEvent',function(...)M:Guard(eventHandler,...)end)
local elapsed,sendElapsed=0,0
local function update()
 if not A:Allowed()then
  if next(M.peers)or next(M.rosterMembers)then M.peers={};M.rosterMembers={};M.zones={};M.rows=nil;M.dirty=true end
  M.own=nil;M:Render();if M.frame and M.frame:IsShown()then M.frame:Hide()end;return
 end
 if M.rosterPending and (not M.rosterReadAt or now()-M.rosterReadAt>=5)then M.rosterPending=false;M.rosterReadAt=now();M:Guard(M.ReadRoster,M)end
 M:Guard(M.Prune,M);if sendElapsed>=M.interval then sendElapsed=0;M:Guard(M.Send,M)end
 if M.dirty then M.mapDirty=true;M.listDirty=true;M.dirty=false end
 local rendered=M:Guard(M.Render,M);if not rendered then M.mapDirty=true end
 M:Guard(M.Refresh,M);M:Guard(M.RefreshZoneTooltip,M)
end
frame:SetScript('OnUpdate',function(_,dt)
 elapsed=elapsed+dt;sendElapsed=sendElapsed+dt
 if elapsed<1 then return end;elapsed=0;M:Guard(update)
end)
-- Explicit UI callbacks use the same local containment as background callbacks.
local show=M.Show
function M:Show()self:Guard(show,self)end
