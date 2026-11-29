local T,G,A=Tranquility,Tranquility.gear,TranquilityAccess
local P={members={},labels={},cursor=0,refresh=120,expiry=300};G.party=P
local function read(fn,...)
 if type(fn)~='function'then return end
 local ok,v=pcall(fn,...);if ok then return T.Public(v)end
end
local function clock()return GetTime()end
local function yes(v)return v==true or v==1 end
local function combat()return yes(read(InCombatLockdown))end
local function allowed()return A and read(A.Allowed,A)==true end
local function shown(f)return f and yes(read(f.IsShown,f))end
function P:Units()
 local list={}
 if yes(read(IsInRaid))then
  local n=read(GetNumGroupMembers)
  if type(n)=='number'and n>=1 and n<=40 and n%1==0 then for i=1,n do list[#list+1]='raid'..i end end
  return list,'RAID'
 end
 local n=read(GetNumSubgroupMembers)
 if type(n)=='number'and n>=0 and n<=4 and n%1==0 then
  if n==0 then return list end
  list[1]='player';for i=1,n do list[#list+1]='party'..i end
 else
  -- Legacy clients: infer the exposed party without inventing missing slots.
  if yes(read(UnitExists,'player'))then list[1]='player'end
  for i=1,4 do if yes(read(UnitExists,'party'..i))then list[#list+1]='party'..i end end
 end
 return list,'PARTY'
end
function P:IsSelf(unit)
 local guid=read(UnitGUID,'player');return type(guid)=='string'and guid==read(UnitGUID,unit)
end
function P:Eligible(unit)
 return not combat()and allowed()and
  yes(read(UnitExists,unit))and yes(read(UnitIsConnected,unit))and
  yes(read(CanInspect,unit,false))and yes(read(CheckInteractDistance,unit,1))and
  not shown(InspectFrame)
end
function P:Cancel()
 if G.pendingAuto then
  G.pending,G.pendingUnit,G.pendingAuto=nil,nil,nil
  if not shown(InspectFrame)then read(ClearInspectPlayer)end
 end
end
function P:Reset()
 self:Cancel();self.members={};self.report=nil
 for _,label in pairs(self.labels)do pcall(label.Hide,label)end
end
function P:Sync()
 local present={}
 if allowed()then
  local units=self:Units()
  for _,unit in ipairs(units)do
   local guid=read(UnitGUID,unit)
   if type(guid)=='string'and yes(read(UnitExists,unit))then
    present[guid]=true
    local state=self.members[guid]
    if not state then state={attempts=0,scans=0,next=0};self.members[guid]=state end
    state.unit=unit
   end
  end
 end
 for guid in pairs(self.members)do if not present[guid]then self.members[guid]=nil;if G.pendingAuto and G.pending==guid then self:Cancel()end end end
end
function P:Complete(guid,record)
 local s=self.members[guid];if not s or read(UnitGUID,s.unit)~=guid then return end
 if not self:IsSelf(s.unit)and not shown(InspectFrame)then read(ClearInspectPlayer)end
 if record.unknown>0 or record.empty>=#G.slots then s.scans=0;s.signature=nil;return end
 if s.signature==record.signature then s.scans=s.scans+1 else
  s.signature=record.signature;s.scans=1
  if s.verified and s.verified.signature~=record.signature then s.verified=nil end
 end
 if s.scans>=3 then
  s.verified=record;s.at=clock();s.next=clock()+self.refresh;s.attempts=0;s.scans=0;s.signature=nil
  G.records[guid]=record;pcall(G.Refresh,G)
  -- Start the idle window when the entire group is ready, including large raids.
  local complete=true
  for _,member in pairs(self.members)do
   if not member.verified or not member.at or clock()-member.at>=self.expiry or member.scans>0 then complete=false;break end
  end
  if complete then for _,member in pairs(self.members)do member.next=clock()+self.refresh end end
 end
end
function P:Tick()
 self:Sync()
 if G.pendingAuto and (combat()or shown(InspectFrame)or clock()-(G.pendingAt or 0)>=12 or read(UnitGUID,G.pendingUnit)~=G.pending)then self:Cancel()end
 if G.pending or self.report or combat()or not allowed()or shown(InspectFrame)then return end
 if G.lastRequest and clock()-G.lastRequest<5 then return end
 local units=self:Units()
 for offset=1,#units do
  local i=(self.cursor+offset-1)%#units+1;local unit=units[i];local guid=read(UnitGUID,unit);local s=guid and self.members[guid]
  if s and clock()>=s.next and (self:IsSelf(unit)or self:Eligible(unit))then
   self.cursor=i
   if s.attempts>=9 then s.attempts=0;s.scans=0;s.signature=nil;s.next=clock()+60;return end
   s.attempts=s.attempts+1;G.lastRequest=clock();G.pendingAt=clock()
   if self:IsSelf(unit)then
    local ok,record=pcall(G.Snapshot,G,unit);if ok and record then self:Complete(guid,record)end
    return
   end
   G.requestSerial=(G.requestSerial or 0)+1
   G.pending,G.pendingUnit,G.pendingAuto=guid,unit,true
   local ok=pcall(NotifyInspect,unit);if not ok then self:Cancel()end
   return
  end
 end
end
-- Rebuild and validate the complete roster at click/send time, never from old ranking rows.
function P:Report()
 if not allowed()or G.pending then return end
 local units,channel=self:Units();if #units<2 or not channel then return end
 local rows,identity,seen={},{},{}
 for _,unit in ipairs(units)do
  local guid=read(UnitGUID,unit);local s=guid and self.members[guid]
  if type(guid)~='string'or seen[guid]or not yes(read(UnitIsConnected,unit))or not s or
   not s.verified or not s.at or clock()-s.at>=self.expiry or clock()>=s.next or s.scans>0 then return end
  local name=read(GetUnitName,unit,true);local level=T.Public(s.verified.ilvl)
  if type(name)~='string'or #name>100 or name==''or name:find('[%c|]')or type(level)~='number'or level~=level or level<0 or level==math.huge then return end
  seen[guid]=true;identity[#identity+1]=guid
  rows[#rows+1]=name..' ilvl '..('%.1f'):format(level)
 end
 table.sort(identity);table.sort(rows)
 local lines,line={},'Tranquility ilvls: '
 for _,entry in ipairs(rows)do
  local separator=line=='Tranquility ilvls: 'and ''or ', '
  if #line+#separator+#entry>240 then lines[#lines+1]=line;line='Tranquility ilvls: ';separator=''end
  line=line..separator..entry
 end
 lines[#lines+1]=line
 return {channel=channel,identity=table.concat(identity,';'),lines=lines}
end
function P:Broadcast()
 if self.report or self.lastBroadcast and clock()-self.lastBroadcast<15 then return false end
 local report=self:Report();if not report then return false end
 self.report=report;report.index=1;report.next=clock();self.lastBroadcast=clock()
 return true
end
function P:SendReport()
 local report=self.report;if not report or clock()<report.next then return end
 local current=self:Report()
 if not current or current.channel~=report.channel or current.identity~=report.identity then self.report=nil;return end
 local send=C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
 if type(send)~='function'then self.report=nil;return end
 local ok,value=pcall(send,report.lines[report.index],report.channel)
 if not ok or value==false then self.report=nil;return end
 report.index=report.index+1;report.next=clock()+1.5
 if report.index>#report.lines then self.report=nil end
end
function P:BroadcastUI()
 if not G.frame or not shown(G.frame)or not G.broadcastButton then return end
 local ready=self:Report()
 G.broadcastButton:SetEnabled(ready~=nil and not self.report and (not self.lastBroadcast or clock()-self.lastBroadcast>=15))
 G.broadcastButton:SetText(ready and ('Broadcast to /'..ready.channel:lower())or 'Waiting for full group scans')
end
function P:Text(unit)
 local guid=read(UnitGUID,unit);local s=guid and self.members[guid]
 if s and s.verified and s.at and clock()-s.at<self.expiry then return ('ilvl %.1f'):format(s.verified.ilvl)end
end
function P:Label(key,host,unit)
 local label=self.labels[key];local text=self:Text(unit)
 if not text or not host or yes(read(host.IsForbidden,host))or not shown(host)then if label then label:Hide()end;return end
 if combat()then
  -- Never create/reanchor frames during combat; existing safe labels may update.
  if label and label.host==host and label.guid==read(UnitGUID,unit)then label.text:SetText(text);label:Show()end
  return
 end
 if not label then
  label=CreateFrame('Frame',nil,UIParent);self.labels[key]=label;label:EnableMouse(false);label:SetSize(74,16)
  label.text=label:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall');label.text:SetAllPoints();label.text:SetJustifyH('LEFT');label.text:SetTextColor(.3,1,1)
 end
 if label.host~=host then label:ClearAllPoints();label:SetPoint('LEFT',host,'RIGHT',5,0);label.host=host end
 label.guid=read(UnitGUID,unit);label.text:SetText(text);label:Show()
end
function P:Labels()
 for _,label in pairs(self.labels)do label:Hide()end
 if not allowed()then return end
 for i=1,4 do
  pcall(function()
   local unit='party'..i
   local frame=PartyFrame and PartyFrame['MemberFrame'..i]or _G['PartyMemberFrame'..i]
   if frame and not yes(read(frame.IsForbidden,frame))then self:Label('party'..i,frame.name or frame.Name or frame,unit)end
   local plate=read(C_NamePlate and C_NamePlate.GetNamePlateForUnit,unit)
   if plate and not yes(read(plate.IsForbidden,plate))then
    local uf=plate.UnitFrame;self:Label('plate'..i,uf and (uf.name or uf.Name)or plate,unit)
   end
  end)
 end
 -- Native compact party layouts can include the player and order members differently.
 for i=1,5 do pcall(function()
  local frame=_G['CompactPartyFrameMember'..i]
  if frame and not yes(read(frame.IsForbidden,frame))then
   local unit=read(frame.GetAttribute,frame,'unit')or T.Public(frame.unit)
   if type(unit)=='string'and unit:match('^party[1-4]$')then self:Label('compact'..i,frame.name or frame,unit)end
  end
 end)end
end
local f=CreateFrame('Frame');local elapsed=0
f:SetScript('OnUpdate',function(_,dt)
 elapsed=elapsed+dt;if elapsed<.5 then return end;elapsed=0
 pcall(P.Tick,P);pcall(P.Labels,P)
 pcall(P.SendReport,P);pcall(P.BroadcastUI,P)
end)
