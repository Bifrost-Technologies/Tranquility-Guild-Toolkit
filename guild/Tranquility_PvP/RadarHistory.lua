-- Short-lived local last-location cache. Never infer positions from scout totals.
local T,A=Tranquility,TranquilityAccess
local D=T.defense;local R=D.radar
local H={records={},guids={},names={},serial=0,pins={},limit=512};R.history=H
local function read(fn,...)
 if type(fn)~='function'then return end
 local ok,v=pcall(fn,...);if ok then return A:Public(v)end
end
local function number(v,lo,hi)return type(v)=='number'and v==v and v>=lo and v<=hi end
local function now()return read(GetServerTime)or 0 end
local function ttl(kind)return kind=='P'and 900 or 300 end
function H:Age(at)
 local age=math.max(0,math.floor(now()-at))
 return age<60 and age..'s ago'or ('%dm %02ds ago'):format(math.floor(age/60),age%60)
end
function H:Remove(id)
 local r=self.records[id];if not r then return end
 if r.guid and self.guids[r.guid]==id then self.guids[r.guid]=nil end
 if r.playerName and self.names[r.playerName]==id then self.names[r.playerName]=nil end
 self.records[id]=nil
end
function H:Prune()
 local t=now()
 for id,r in pairs(self.records)do if t<r.at or t-r.at>=ttl(r.kind)then self:Remove(id)end end
end
function H:PlayerName(row)
 if row.kind~='P'or row.name=='Unknown'or row.name==''then return end
 local name=row.name
 if not name:find('-',1,true)then
  local realm=read(GetNormalizedRealmName)
  if type(realm)~='string'or realm==''then return end
  name=name..'-'..realm
 end
 return name:lower()
end
function H:Remember(row)
 local guid=row.guid
 if type(guid)~='string'or #guid==0 or #guid>120 then guid=nil end
 local name=self:PlayerName(row)
 -- Same-named creatures remain distinct; native GUID is mandatory for NPC history.
 if not guid and not name then return end
 local gid=guid and self.guids[guid];local nid=name and self.names[name]
 if gid and nid and gid~=nid then
  local one,two=self.records[gid],self.records[nid]
  if one and two then
   if two.at>one.at then one.map,one.x,one.y,one.at=two.map,two.x,two.y,two.at end
   if one.playerName and self.names[one.playerName]==gid then self.names[one.playerName]=nil end
   one.playerName=name or one.playerName
  end
  self:Remove(nid)
  if one and one.playerName then self.names[one.playerName]=gid end
 end
 local id=gid or nid;local old=id and self.records[id]
 if old and old.kind~=row.kind then return end
 if not number(row.map,1,999999)or not number(row.x,0,1)or not number(row.y,0,1)then row.historyId=id;return end
 if not id then
  local count,oldest=0,nil
  for key,r in pairs(self.records)do count=count+1;if not oldest or r.at<self.records[oldest].at then oldest=key end end
  if count>=self.limit then self:Remove(oldest)end
  self.serial=self.serial+1;id=self.serial
 end
 if old then self:Remove(id)end
 local r={id=id,guid=guid or old and old.guid,playerName=name or old and old.playerName,name=row.name,kind=row.kind,map=row.map,x=row.x,y=row.y,at=now()}
 self.records[id]=r
 if r.guid then self.guids[r.guid]=id end
 if r.playerName then self.names[r.playerName]=id end
 row.historyId=id
end
function H:Capture(rows)
 self:Prune()
 for _,row in ipairs(rows)do pcall(self.Remember,self,row)end
end
function H:Clear()
 self.records={};self.guids={};self.names={}
 for _,pin in ipairs(self.pins)do pin:Hide()end
end
function R:MarkerRows()
 H:Prune()
 local own=read(D.OwnPosition,D);local w,h
 if own and C_Map and C_Map.GetMapWorldSize then
  local ok,a,b=pcall(C_Map.GetMapWorldSize,own.map);a,b=A:Public(a),A:Public(b)
  if ok and number(a,1,100000)and number(b,1,100000)then w,h=a,b end
 end
 local rows={}
 if own and w then
  for _,r in pairs(H.records)do if r.map==own.map then
   rows[#rows+1]={name=r.name,kind=r.kind,at=r.at,dx=(r.x-own.x)*w,dy=(r.y-own.y)*h,alpha=math.max(0,1-(now()-r.at)/ttl(r.kind)),historyId=r.id}
  end end
 end
 for _,r in ipairs(self.rows)do
  if not r.historyId or not H.records[r.historyId]or not own or not w or H.records[r.historyId].map~=own.map then rows[#rows+1]=r end
 end
 table.sort(rows,function(a,b)return (a.at or now())>(b.at or now())end)
 -- Pooling stays bounded even after busy scouting sessions.
 while #rows>self.history.limit do rows[#rows]=nil end
 return rows
end
function H:Render()
 local map=WorldMapFrame
 for _,pin in ipairs(self.pins)do pin:Hide()end
 if not R:Active()or not map or read(map.IsShown,map)~=true or read(map.IsForbidden,map)==true then
  for _,pin in ipairs(self.pins)do pin:Hide()end;return
 end
 local canvas=read(map.GetCanvas,map);local mapID=read(map.GetMapID,map)
 if not canvas or read(canvas.IsForbidden,canvas)==true then return end
 local w,h=read(canvas.GetWidth,canvas),read(canvas.GetHeight,canvas)
 if not number(w,1,100000)or not number(h,1,100000)then return end
 self:Prune();local count=0
 for _,r in pairs(self.records)do if r.map==mapID then
  count=count+1;local pin=self.pins[count]
  if not pin then
   pin=CreateFrame('Frame',nil,canvas);self.pins[count]=pin;pin:SetSize(16,16);pin:EnableMouse(true)
   if pin.SetMouseClickEnabled then pin:SetMouseClickEnabled(false)end
   pin.text=pin:CreateFontString(nil,'OVERLAY','GameFontNormalSmall');pin.text:SetAllPoints()
   pin:SetScript('OnEnter',function(f)pcall(function()
    local r=f.record;if not r or not GameTooltip then return end
    GameTooltip:SetOwner(f,'ANCHOR_RIGHT');GameTooltip:SetText(r.name)
    GameTooltip:AddLine((r.kind=='P'and 'Enemy player'or 'Mob')..' · last located '..H:Age(r.at),1,1,1)
    GameTooltip:AddLine('Last known location; the unit may have moved.',1,1,1,true);GameTooltip:Show()
   end)end)
   pin:SetScript('OnLeave',function()if GameTooltip then pcall(GameTooltip.Hide,GameTooltip)end end)
  end
  pin.record=r;pin:SetParent(canvas);pin:ClearAllPoints();pin:SetPoint('CENTER',canvas,'TOPLEFT',r.x*w,-r.y*h)
  pin.text:SetText(r.kind)
  if r.kind=='P'then pin.text:SetTextColor(1,.22,.3)else pin.text:SetTextColor(1,.72,.2)end
  pin:SetAlpha(math.max(0,1-(now()-r.at)/ttl(r.kind)));pin:Show()
 end end
 for i=count+1,#self.pins do self.pins[i]:Hide()end
end
local collect=R.Collect
function R:Collect()
 local rows=collect(self);H:Capture(rows);return rows
end
local clear=R.Clear
function R:Clear()
 clear(self)
 for _,pin in ipairs(H.pins)do pin:Hide()end
 if not A:Allowed()then H:Clear()end
end
local f=CreateFrame('Frame');local elapsed=0
f:SetScript('OnUpdate',function(_,dt)
 elapsed=elapsed+dt;if elapsed<.5 then return end;elapsed=0
 if not A:Allowed()then H:Clear();return end
 local ok=pcall(H.Render,H)
 if not ok then for _,pin in ipairs(H.pins)do pcall(pin.Hide,pin)end end
end)
