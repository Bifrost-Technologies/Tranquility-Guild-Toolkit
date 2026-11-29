-- Standalone local radar; no dashboard reparenting or extra guild messages.
local T,D,A=Tranquility,Tranquility.defense,TranquilityAccess
local R={dots={},rows={},range=100};D.radar=R
local function read(fn,...)return A:Read(fn,...)end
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
 for _,unit in ipairs({'target','focus','mouseover'})do candidates[#candidates+1]=unit end
 local own=D:OwnPosition();local calibration=own and D:Calibrate(own)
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
  local row={name=name,kind=player and 'P'or 'M',unit=unit}
  if own and calibration and w then
   local x,y=D:ExactPosition(unit,calibration)
   if number(x,0,1)and number(y,0,1)then row.dx,row.dy=(x-own.x)*w,(y-own.y)*h end
  end
  rows[#rows+1]=row
 end)end
 self.rows=rows;return rows
end
function R:Clear()
 self.rows={}
 for _,dot in ipairs(self.dots)do safe(dot.Hide,dot)end
end
function R:Paint()
 local players,mobs,unknown,outside,plotted=0,0,0,0,0
 for _,dot in ipairs(self.dots)do dot:Hide()end
 for _,row in ipairs(self.rows)do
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
     GameTooltip:AddLine('Local native observation; north-up.');GameTooltip:Show()
    end)end)
    dot:SetScript('OnLeave',function()if GameTooltip then safe(GameTooltip.Hide,GameTooltip)end end)
   end
   dot.row=row;dot.text:SetText(row.kind)
   if row.kind=='P'then dot.text:SetTextColor(1,.22,.3)else dot.text:SetTextColor(1,.72,.2)end
   dot:ClearAllPoints();dot:SetPoint('CENTER',self.chart,'CENTER',x,y);dot:Show();plotted=slot
  elseif row.dx then outside=outside+1 else unknown=unknown+1 end
 end
 self.info:SetText(('%d players · %d mobs · %d plotted\n%d no position · %d outside range'):format(players,mobs,plotted,unknown,outside))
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
 f:SetSize(248,318);f:SetMovable(true);f:SetClampedToScreen(true);f:EnableMouse(true);f:SetFrameStrata('MEDIUM')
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
 self.info=f:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall');self.info:SetPoint('TOPLEFT',12,-244);self.info:SetSize(224,34)
 local function button(text,x,w,fn)
  local b=CreateFrame('Button',nil,f,'UIPanelButtonTemplate');b:SetPoint('TOPLEFT',x,-283);b:SetSize(w,23);b:SetText(text);b:SetScript('OnClick',function()safe(fn)end);return b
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
SLASH_TQRADAR1='/tqradar'
SlashCmdList.TQRADAR=function(text)
 if text=='hide'or text=='off'then if R.frame then R.frame:Hide()else R:Settings().visible=false end
 else D:ShowRadar()end
end
local f=CreateFrame('Frame');f:RegisterEvent('PLAYER_LOGIN');local elapsed=0
f:SetScript('OnEvent',function()safe(function()if A:Allowed()and R:Settings().visible then R:Show()end end)end)
f:SetScript('OnUpdate',function(_,dt)
 elapsed=elapsed+dt;if elapsed<.5 then return end;elapsed=0
 if not R.frame or not R.frame:IsShown()then return end
 local ok=safe(function()
  if not A:Allowed()then R.frame:Hide();return end
  R:Collect();R:Paint()
 end)
 if not ok then R:Clear();safe(R.info.SetText,R.info,'Native radar data unavailable')end
end)
