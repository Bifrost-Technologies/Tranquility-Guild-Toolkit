-- Standalone local radar; no dashboard reparenting or extra guild messages.
local T,D,A=Tranquility,Tranquility.defense,TranquilityAccess
local R={dots={},rows={},range=100};D.radar=R
-- Preserve native false: UnitIsPlayer returns false for NPCs.
local function read(fn,...)
 if type(fn)~='function'then return end
 local ok,value=pcall(fn,...);if ok then return A:Public(value)end
end
local function number(v,lo,hi)return type(v)=='number'and v==v and v>=lo and v<=hi end
local function public(v)return A:Public(v)end
local function safe(fn,...)return pcall(fn,...)end
function R:Settings()
 local s=D:Settings()
 if type(s.radar)~='table'then s.radar={}end
 return s.radar
end
function R:Offset(x,y,range)
 if not number(x,-100000,100000)or not number(y,-100000,100000)or x*x+y*y>range*range then return end
 return x/range*86,-y/range*86
end
function R:Collect()
 local rows,seen={},{};local candidates={};local plates=read(C_NamePlate and C_NamePlate.GetNamePlates)
 if type(plates)=='table'then
  for i=1,math.min(#plates,80)do
   local plate=public(plates[i])
   if plate and read(plate.IsForbidden,plate)~=true and read(plate.IsShown,plate)==true then
    local unit=public(plate.namePlateUnitToken);if type(unit)=='string'and unit:match('^nameplate%d+$')then candidates[#candidates+1]=unit end
   end
  end
 end
 -- Native events also support skins that omit the frame token field.
 local count=0
 for unit in pairs(D.units)do
  if count>=80 then break end
  if type(unit)=='string'and unit:match('^nameplate%d+$')then candidates[#candidates+1]=unit;count=count+1 end
 end
 -- Bounded native token fallback also works before a skin supplies frame tokens.
 for i=1,80 do candidates[#candidates+1]='nameplate'..i end
 for _,unit in ipairs({'target','focus','mouseover'})do candidates[#candidates+1]=unit end
 local unique,keys={},{};local nameplates=0
 for _,unit in ipairs(candidates)do
  local plate=unit:match('^nameplate%d+$')
  if not keys[unit]and(not plate or nameplates<80)then
   keys[unit]=true;unique[#unique+1]=unit;if plate then nameplates=nameplates+1 end
  end
 end
 candidates=unique
 -- A missing map calibration must not prevent trying native unit map positions.
 local ok,own=safe(D.OwnPosition,D);if not ok then own=nil end
 local calibration
 if own then local good,value=safe(D.Calibrate,D,own);if good then calibration=value end end
 local w,h
 if own and C_Map and C_Map.GetMapWorldSize then
  local ok,a,b=pcall(C_Map.GetMapWorldSize,own.map);a,b=public(a),public(b)
  if ok and number(a,1,100000)and number(b,1,100000)then w,h=a,b end
 end
 for _,unit in ipairs(candidates)do safe(function()
  local player=read(UnitIsPlayer,unit)
  if read(UnitExists,unit)~=true or read(UnitIsVisible,unit)~=true or read(UnitIsDeadOrGhost,unit)==true or
   read(UnitCanAttack,'player',unit)~=true or (player~=true and player~=false)then return end
  local guid=read(UnitGUID,unit);local duplicate=false
  for _,prior in ipairs(seen)do
   if type(guid)=='string'and prior.guid==guid or read(UnitIsUnit,unit,prior.unit)==true then duplicate=true;break end
  end
  if duplicate or #rows>=80 then return end
  seen[#seen+1]={guid=type(guid)=='string'and guid or nil,unit=unit}
  local name=read(GetUnitName,unit,true)
  name=type(name)=='string'and #name<=100 and name:gsub('[%c|]','')or 'Unknown'
  local row={name=name,kind=player and 'P'or 'M',unit=unit,guid=type(guid)=='string'and guid or nil}
  -- Retain the detected contact even when its coordinate API throws.
  rows[#rows+1]=row
  if own and w then
   local good,x,y=safe(D.ExactPosition,D,unit,calibration,own)
   if good and number(x,0,1)and number(y,0,1)then
    local dx,dy=(x-own.x)*w,(y-own.y)*h
    if dx*dx+dy*dy<=2500^2 then row.dx,row.dy=dx,dy;row.map,row.x,row.y=own.map,x,y end
   end
  end
 end)end
 self.positionStatus=#rows==0 and 'No contacts: check enemy nameplates' or not own and 'Player map unavailable' or not w and 'Map scale unavailable' or 'Native unit positions only'
 self.rows=rows;return rows
end
function R:Active()
 return A:Allowed()and (D:Settings().enabled or self.frame and self.frame:IsShown())
end
function R:UpdateBar()
 if not self:Active()then if D.alertFrame then D.alertFrame:Hide()end;return end
 if not self.barConfigured then
  local f=D.alertFrame or CreateFrame('Frame','TranquilityPvPDanger',UIParent,'BackdropTemplate');D.alertFrame=f;self.barConfigured=true
  f:ClearAllPoints()
  f:SetSize(310,24);f:SetPoint('TOP',UIParent,'TOP',0,-8);f:SetFrameStrata('MEDIUM');f:SetClampedToScreen(true)
  f:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8'});f:SetBackdropColor(.025,.04,.06,.85)
  f.text=f:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall');f.text:SetPoint('CENTER');f.text:SetSize(298,18)
  f:EnableMouse(true)
  f:SetScript('OnEnter',function(frame)safe(function()
   if not GameTooltip then return end
   GameTooltip:SetOwner(frame,'ANCHOR_BOTTOM');GameTooltip:SetText('Local radar contacts')
   GameTooltip:AddLine('Enemies = attackable players; mobs = attackable NPCs. Visible native contacts only.',1,1,1,true)
   GameTooltip:AddLine((self.unknown or 0)..' without coordinates · '..(self.outside or 0)..' outside radar range',1,1,1,true)
   GameTooltip:AddLine('Red P: player · Amber M: mob · North-up. Counts do not imply plotted positions.',.3,.9,1,true)
   for i=1,math.min(10,#self.rows)do
    local row=self.rows[i];local x=self:Offset(row.dx,row.dy,self.range)
    GameTooltip:AddLine(row.kind..' · '..row.name..(x and ' · plotted' or row.dx and ' · outside range' or ' · coordinates unavailable'),1,1,1,true)
   end
   if #self.rows>10 then GameTooltip:AddLine('+'..(#self.rows-10)..' more contacts',1,1,1)end
   GameTooltip:Show()
  end)end)
  f:SetScript('OnLeave',function()if GameTooltip then safe(GameTooltip.Hide,GameTooltip)end end)
 end
 local players,mobs,unknown,outside=0,0,0,0
 for _,row in ipairs(self.rows)do
  if row.kind=='P'then players=players+1 else mobs=mobs+1 end
  if not number(row.dx,-100000,100000)or not number(row.dy,-100000,100000)then unknown=unknown+1
  elseif not self:Offset(row.dx,row.dy,self.range)then outside=outside+1 end
 end
 self.unknown,self.outside=unknown,outside
 D.alertFrame.text:SetText(('|cffff4055%d enemies detected|r  ·  |cffffb833%d mobs|r'):format(players,mobs))
 D.alertFrame:Show()
end
function R:Clear()
 self.rows={}
 self.unknown,self.outside=0,0
 if D.alertFrame then D.alertFrame:Hide()end
 for _,dot in ipairs(self.dots)do safe(dot.Hide,dot)end
end
function R:Paint()
 local players,mobs,unknown,outside,plotted=0,0,0,0,0
 for _,dot in ipairs(self.dots)do dot:Hide()end
 for _,row in ipairs(self.MarkerRows and self:MarkerRows()or self.rows)do
  if row.kind=='P'then players=players+1 else mobs=mobs+1 end
  local x,y=self:Offset(row.dx,row.dy,self.range)
  if x then
   local slot=plotted+1;local dot=self.dots[slot]
   if not dot then
    dot=CreateFrame('Frame',nil,self.chart);self.dots[slot]=dot;dot:SetSize(16,16);dot:EnableMouse(true)
    if dot.SetMouseClickEnabled then dot:SetMouseClickEnabled(false)end
    dot.text=dot:CreateFontString(nil,'OVERLAY','GameFontNormalSmall');dot.text:SetAllPoints()
    dot:SetScript('OnEnter',function(f)safe(function()
     if not GameTooltip or not f.row then return end;local r=f.row
     GameTooltip:SetOwner(f,'ANCHOR_RIGHT');GameTooltip:SetText(r.name)
     GameTooltip:AddLine((r.kind=='P'and 'Hostile player'or 'Hostile mob')..(' · approximately %.0f yd'):format(math.sqrt(r.dx*r.dx+r.dy*r.dy)))
     GameTooltip:AddLine(r.at and ('Last located '..self.history:Age(r.at)..' · may have moved.')or 'Local native observation; north-up.');GameTooltip:Show()
    end)end)
    dot:SetScript('OnLeave',function()if GameTooltip then safe(GameTooltip.Hide,GameTooltip)end end)
   end
   dot.row=row;if dot.SetAlpha then dot:SetAlpha(row.alpha or 1)end;dot.text:SetText(row.kind)
   if row.kind=='P'then dot.text:SetTextColor(1,.22,.3)else dot.text:SetTextColor(1,.72,.2)end
   dot:ClearAllPoints();dot:SetPoint('CENTER',self.chart,'CENTER',x,y);dot:Show();plotted=slot
  elseif row.dx then outside=outside+1 else unknown=unknown+1 end
 end
 self.unknown,self.outside=unknown,outside
 self:UpdateBar()
 self.info:SetText(('%d player marks · %d mob marks\n%d plotted · %d no position · %d out\n%s'):format(players,mobs,plotted,unknown,outside,self.positionStatus or ''))
end
function R:SavePosition()
 local x,y=self.frame:GetCenter();local w,h=UIParent:GetWidth(),UIParent:GetHeight()
 if number(w,1,100000)and number(h,1,100000)and number(x,0,w)and number(y,0,h)then self:Settings().position={x=x/w,y=y/h}end
end
function R:RestorePosition()
 local p=self:Settings().position
 self.frame:ClearAllPoints()
 if type(p)=='table'and number(p.x,0,1)and number(p.y,0,1)then
  self.frame:SetPoint('CENTER',UIParent,'BOTTOMLEFT',p.x*UIParent:GetWidth(),p.y*UIParent:GetHeight())
 else self.frame:SetPoint('TOPRIGHT',UIParent,'TOPRIGHT',-30,-220)end
end
function R:Create()
 if self.frame then return end
 local f=CreateFrame('Frame','TranquilityFloatingRadar',UIParent,'BackdropTemplate');self.frame=f
 f:SetSize(248,334);f:SetMovable(true);f:SetClampedToScreen(true);f:EnableMouse(true);f:SetFrameStrata('MEDIUM')
 f:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Tooltips\\UI-Tooltip-Border',edgeSize=12});f:SetBackdropColor(.025,.04,.06,.94)
 local title=f:CreateFontString(nil,'OVERLAY','GameFontNormal');title:SetPoint('TOPLEFT',12,-13);title:SetText('RADAR · Players / Mobs')
 local drag=CreateFrame('Frame',nil,f);self.drag=drag;drag:SetPoint('TOPLEFT',0,0);drag:SetSize(212,34);drag:EnableMouse(true);drag:RegisterForDrag('LeftButton')
 drag:SetScript('OnDragStart',function()safe(function()if not self:Settings().locked then f:StartMoving()end end)end)
 drag:SetScript('OnDragStop',function()safe(function()f:StopMovingOrSizing();self:SavePosition()end)end)
 local close=CreateFrame('Button',nil,f,'UIPanelCloseButton');close:SetPoint('TOPRIGHT',-2,-2);close:SetScript('OnClick',function()f:Hide()end)
 local chart=CreateFrame('Frame',nil,f);self.chart=chart;chart:SetPoint('TOPLEFT',24,-39);chart:SetSize(200,200)
 local fill=chart:CreateTexture(nil,'BACKGROUND');fill:SetAllPoints();fill:SetColorTexture(.06,.12,.16,.95)
 if chart.CreateMaskTexture and fill.AddMaskTexture then
  local mask=chart:CreateMaskTexture(nil,'BACKGROUND');mask:SetAllPoints();mask:SetTexture('Interface\\CHARACTERFRAME\\TempPortraitAlphaMask');fill:AddMaskTexture(mask)
 end
 local function line(w,h)local t=chart:CreateTexture(nil,'ARTWORK');t:SetSize(w,h);t:SetPoint('CENTER');t:SetColorTexture(.25,.45,.5,.35)end
 line(176,1);line(1,176)
 local function label(text,point,x,y)
  local t=chart:CreateFontString(nil,'OVERLAY','GameFontNormalSmall');t:SetPoint(point,chart,point,x,y);t:SetText(text);return t
 end
 label('N','TOP',0,-2);label('S','BOTTOM',0,2);label('W','LEFT',2,0);label('E','RIGHT',-2,0)
 label('+','CENTER',0,0):SetTextColor(.3,1,1)
 self.info=f:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall');self.info:SetPoint('TOPLEFT',12,-244);self.info:SetSize(224,48)
 local function button(text,x,w,fn)
  local b=CreateFrame('Button',nil,f,'UIPanelButtonTemplate');b:SetPoint('TOPLEFT',x,-299);b:SetSize(w,23);b:SetText(text);b:SetScript('OnClick',function()safe(fn)end);return b
 end
 local range=self:Settings().range;self.range=(range==50 or range==100 or range==200 or range==500)and range or 100
 self.rangeButton=button(self.range..' yd',10,66,function()
  local nextRange={[50]=100,[100]=200,[200]=500,[500]=50};self.range=nextRange[self.range];self:Settings().range=self.range;self.rangeButton:SetText(self.range..' yd');self:Paint()
 end)
 self.lockButton=button(self:Settings().locked and 'Unlock'or 'Lock',82,68,function()
  local s=self:Settings();s.locked=not s.locked;self.lockButton:SetText(s.locked and 'Unlock'or 'Lock')
 end)
 button('Settings',156,82,function()D:Show()end)
 f:SetScript('OnHide',function()safe(function()f:StopMovingOrSizing();self:Settings().visible=false;self:Clear()end)end)
 table.insert(UISpecialFrames,'TranquilityFloatingRadar');self:RestorePosition()
end
function R:Show()
 if not A:Require()then return end
 self:Create();self:RestorePosition();self:Settings().visible=true;self.frame:Show();self:Collect();self:Paint()
end
function D:ShowRadar()safe(R.Show,R)end
local stop=D.Stop
function D:Stop()
 stop(self);R:Clear()
 if not A:Allowed()and R.frame then R.frame:Hide()end
end
-- Explicit native-setting experiments only; never run from login/update loops.
local rangeNames={'nameplateMaxDistance','nameplatePlayerMaxDistance'}
function R:NameplateValue(name)
 return read(C_CVar and C_CVar.GetCVar or GetCVar,name)
end
function R:NameplateRange(value)
 if not A:Allowed()then return 'Guild access unavailable.'end
 if value==nil or value==''then
  return 'Nameplate settings: general '..tostring(self:NameplateValue(rangeNames[1])or 'unavailable')..', players '..tostring(self:NameplateValue(rangeNames[2])or 'unavailable')..'. Saved values are not measured detection range.'
 end
 if read(InCombatLockdown)==true then return 'Leave combat before changing nameplate distance.'end
 local restore=value=='restore'
 local requested=value=='max'and 1000 or tonumber(value)
 if not restore and(not number(requested,1,1000)or requested%1~=0)then return 'Use /tqradar distance 1-1000, max, or restore.'end
 local set=C_CVar and C_CVar.SetCVar or SetCVar
 if type(set)~='function'then return 'Nameplate settings unavailable on this client.'end
 local s=self:Settings()
 if type(s.nameplatePrevious)~='table'then s.nameplatePrevious={}end
 local lines={}
 for _,name in ipairs(rangeNames)do
  local old=self:NameplateValue(name)
  local desired=restore and s.nameplatePrevious[name]or requested
  if type(old)=='string'and tonumber(old)and desired~=nil then
   local locked=false
   local info=C_CVar and C_CVar.GetCVarInfo or GetCVarInfo
   if type(info)=='function'then
    local ok,_,_,_,_,userLock,secure,readOnly=pcall(info,name)
    if ok then locked=public(userLock)==true or public(secure)==true or public(readOnly)==true end
   end
   if locked then lines[#lines+1]=name..': client locked'
   else
    if not restore and s.nameplatePrevious[name]==nil then s.nameplatePrevious[name]=old end
    local ok,result=pcall(set,name,tostring(desired));local actual=self:NameplateValue(name)
    if not ok or result==false or actual==nil then lines[#lines+1]=name..': rejected'
    else
     lines[#lines+1]=name..': requested '..desired..', readback '..tostring(actual)
     if restore and tonumber(actual)==tonumber(desired)then s.nameplatePrevious[name]=nil end
    end
   end
  elseif not restore then lines[#lines+1]=name..': unavailable'end
 end
 return (#lines>0 and table.concat(lines,'; ')or 'No saved settings to restore.')..' Readback is not proof of effective visibility. No automatic retries.'
end

SLASH_TQRADAR1='/tqradar'
SlashCmdList.TQRADAR=function(text)
 local arg=type(text)=='string'and text:match('^distance%s*(.-)%s*$')
 if arg~=nil then
  local ok,message=safe(R.NameplateRange,R,arg)
  if ok and DEFAULT_CHAT_FRAME then safe(DEFAULT_CHAT_FRAME.AddMessage,DEFAULT_CHAT_FRAME,'Tranquility: '..message)end
  return
 end
 if text=='hide'or text=='off'then if R.frame then R.frame:Hide()else R:Settings().visible=false end
 else D:ShowRadar()end
end
local f=CreateFrame('Frame');f:RegisterEvent('PLAYER_LOGIN');local elapsed=0
f:SetScript('OnEvent',function()safe(function()if A:Allowed()and R:Settings().visible then R:Show()end end)end)
f:SetScript('OnUpdate',function(_,dt)
 elapsed=elapsed+dt;if elapsed<.5 then return end;elapsed=0
 if not R:Active()then if not A:Allowed()and R.frame then R.frame:Hide()end;R:Clear();return end
 local ok=safe(function()
  if not A:Allowed()then if R.frame then R.frame:Hide()end;R:Clear();return end
  R:Collect()
  if R.frame and R.frame:IsShown()then R:Paint()else R:UpdateBar()end
 end)
 if not ok then R:Clear();if R.info then safe(R.info.SetText,R.info,'Native radar data unavailable')end end
end)
