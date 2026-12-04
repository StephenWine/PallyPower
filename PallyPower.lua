local initalized = false

BINDING_HEADER_PALLYPOWER_HEADER = "Pally Power";
BINDING_NAME_TOGGLE = "Toggle Buff Bar";
BINDING_NAME_REPORT = "Report Assignments";

AllPallys = {};
PallyPower_Assignments = {};
PallyPower = {};

BlessingIcon = {};
rawset(BlessingIcon, 0, "Interface\\Icons\\Spell_Holy_GreaterBlessingofWisdom");
rawset(BlessingIcon, 1, "Interface\\Icons\\Spell_Holy_GreaterBlessingofKings");
rawset(BlessingIcon, 2, "Interface\\Icons\\Spell_Holy_GreaterBlessingofSalvation");
rawset(BlessingIcon, 3, "Interface\\Icons\\Spell_Holy_GreaterBlessingofLight");
rawset(BlessingIcon, 4, "Interface\\Icons\\Spell_Magic_GreaterBlessingofKings");
rawset(BlessingIcon, 5, "Interface\\Icons\\Spell_Holy_GreaterBlessingofSanctuary");

BuffIcon = {};
rawset(BuffIcon, -1, "Interface\\Icons\\Ability_Stealth");
rawset(BuffIcon, 0, "Interface\\Icons\\Spell_Holy_GreaterBlessingofWisdom");
rawset(BuffIcon, 1, "Interface\\Icons\\Spell_Holy_GreaterBlessingofKings");
rawset(BuffIcon, 2, "Interface\\Icons\\Spell_Holy_GreaterBlessingofSalvation");
rawset(BuffIcon, 3, "Interface\\Icons\\Spell_Holy_GreaterBlessingofLight");
rawset(BuffIcon, 4, "Interface\\Icons\\Spell_Magic_GreaterBlessingofKings");
rawset(BuffIcon, 5, "Interface\\Icons\\Spell_Holy_GreaterBlessingofSanctuary");
rawset(BuffIcon, 6, "Interface\\Icons\\Spell_Holy_SealOfWisdom");
rawset(BuffIcon, 7, "Interface\\Icons\\Spell_Holy_FistOfJustice");
rawset(BuffIcon, 8, "Interface\\Icons\\Spell_Holy_SealOfSalvation");
rawset(BuffIcon, 9, "Interface\\Icons\\Spell_Holy_PrayerOfHealing02");
rawset(BuffIcon, 10, "Interface\\Icons\\Spell_Magic_MageArmor");
rawset(BuffIcon, 11, "Interface\\Icons\\Spell_Nature_LightningShield");

LastCast = {};
PP_SavedTimers = {};
LastCastOn = {};
PP_Symbols = 0;
PP_PendingCast = nil;

PallyPower_ClassTexture = {};
rawset(PallyPower_ClassTexture, 0, "Interface\\AddOns\\PallyPower\\Icons\\Warrior");
rawset(PallyPower_ClassTexture, 1, "Interface\\AddOns\\PallyPower\\Icons\\Rogue");
rawset(PallyPower_ClassTexture, 2, "Interface\\AddOns\\PallyPower\\Icons\\Priest");
rawset(PallyPower_ClassTexture, 3, "Interface\\AddOns\\PallyPower\\Icons\\Druid");
rawset(PallyPower_ClassTexture, 4, "Interface\\AddOns\\PallyPower\\Icons\\Paladin");
rawset(PallyPower_ClassTexture, 5, "Interface\\AddOns\\PallyPower\\Icons\\Hunter");
rawset(PallyPower_ClassTexture, 6, "Interface\\AddOns\\PallyPower\\Icons\\Mage");
rawset(PallyPower_ClassTexture, 7, "Interface\\AddOns\\PallyPower\\Icons\\Warlock");
rawset(PallyPower_ClassTexture, 8, "Interface\\AddOns\\PallyPower\\Icons\\Shaman");

PP_PerUser = {
	scalemain = 1,
	scalebar = 1,
	scanfreq = 10,
	scanperframe = 1,
}
PP_NextScan = PP_PerUser.scanfreq

Assignment = {};
CurrentBuffs = {};
PP_PREFIX = "PLPWR";

local function PP_Debug(string)
  if not string then string = "(nil)" end
  if (PP_DebugEnabled) then
    DEFAULT_CHAT_FRAME:AddMessage("[PP] "..string,1,0,0);
  end
end

function PallyPower_OnLoad()
  this:RegisterEvent("SPELLS_CHANGED");
  this:RegisterEvent("PLAYER_ENTERING_WORLD");
  this:RegisterEvent("CHAT_MSG_ADDON");
  this:RegisterEvent("CHAT_MSG_COMBAT_FRIENDLY_DEATH");
  this:RegisterEvent("PLAYER_LOGIN");
  this:RegisterEvent("PARTY_MEMBERS_CHANGED");
  this:RegisterEvent("RAID_ROSTER_UPDATE");
  this:RegisterEvent("SPELLCAST_STOP");
  this:RegisterEvent("SPELLCAST_FAILED");
  this:RegisterEvent("SPELLCAST_INTERRUPTED");
  this:SetBackdropColor(0.0, 0.0, 0.0, 0.5);
  this:SetScale(1);
  SlashCmdList["PALLYPOWER"] = function(msg)
    PallyPower_SlashCommandHandler(msg)
  end
end

function PallyPower_OnUpdate(tdiff)
  if (not PP_PerUser.scanfreq) then
    PP_PerUser.scanfreq = 10;
    PP_PerUser.scanperframe = 1;
  end
  PP_NextScan = PP_NextScan - tdiff
  if PP_NextScan < 0 and PP_IsPally then
    PP_Debug("Scanning");
    PallyPower_ScanRaid()
    PallyPower_UpdateUI()
  end
  for i,k in LastCast do LastCast[i] = k - tdiff end
end

function PallyPower_OnEvent(event)
  local type, id;
  if (event=="SPELLS_CHANGED" or event=="PLAYER_ENTERING_WORLD") then
    PallyPower_ScanSpells()
  end
  
  if (event=="PLAYER_ENTERING_WORLD" and (not PallyPower_Assignments[UnitName("player")])) then
    PallyPower_Assignments[UnitName("player")] = {};
    if UnitName("player") == "Aznamir" then PP_DebugEnabled = true end    
  end

  if (event=="PLAYER_ENTERING_WORLD" or event=="PARTY_MEMBERS_CHANGED" or event=="RAID_ROSTER_UPDATE") then
    PallyPower_ScanSpells();
    if GetNumRaidMembers() > 0 or GetNumPartyMembers() > 0 then
      PallyPower_SendSelf();
      PallyPower_RequestSend();
    end
    PP_NextScan = 0.2;
    PallyPower_UpdateUI();
  end

  if event=="CHAT_MSG_ADDON" and arg1==PP_PREFIX and (arg3=="PARTY" or arg3=="RAID") then
    PallyPower_ParseMessage(arg4, arg2)
  end

  if event=="CHAT_MSG_COMBAT_FRIENDLY_DEATH" and PP_NextScan > 1 then
    PP_NextScan = 1
  end
  
  if event == "PLAYER_LOGIN" then
    if PP_SavedTimers then
      local now = GetTime();
      for key, expTime in PP_SavedTimers do
        local rem = expTime - now;
        if rem > 0 then
          LastCast[key] = rem;
        else
          PP_SavedTimers[key] = nil;
        end
      end
    end
    PallyPower_UpdateUI();
  end

  if event == "SPELLCAST_STOP" and PP_PendingCast then
    local p = PP_PendingCast;
    local key = p.buffID..p.classID;
    LastCast[key] = 15 * 60;
    if not PP_SavedTimers then PP_SavedTimers = {} end
    PP_SavedTimers[key] = GetTime() + (15 * 60);
    if not LastCastOn[p.classID] then LastCastOn[p.classID] = {} end
    tinsert(LastCastOn[p.classID], p.unit);
    PallyPower_ShowFeedback(format(PallyPower_Casting, PallyPower_BlessingID[p.buffID], PallyPower_ClassID[p.classID], p.name), 0.0, 1.0, 0.0);
    PP_NextScan = 0.5;
    PP_PendingCast = nil;
  end

  if (event == "SPELLCAST_FAILED" or event == "SPELLCAST_INTERRUPTED") and PP_PendingCast then
    PP_PendingCast = nil;
  end
end

function PallyPower_SlashCommandHandler(msg)
  if (msg == "debug") then
    if PP_DebugEnabled then
      PP_DebugEnabled = nil
    else
      PP_DebugEnabled = true
    end
  end
  if (msg == "report") then
    PallyPower_Report()
    return true
  end
  if PallyPowerFrame:IsVisible() then
    PallyPowerFrame:Hide()
  else
    PallyPowerFrame:Show()
  end
  PallyPower_UpdateUI()
end
function PallyPower_Report()
  if PallyPower_CanControl(UnitName("player")) then
    local type
    if GetNumRaidMembers() > 0 then
      type = "RAID"
    else
      type = "PARTY"
    end
    PP_Debug(type);
    SendChatMessage(PallyPower_Assignments1, type)
    for name in AllPallys do
      local blessings
      local list = {}
      for j = 0, 5 do rawset(list, j, 0) end
      for id = 0, 8 do
        local bid = PallyPower_Assignments[name][id]
        if bid and bid >= 0 then
          rawset(list, bid, list[bid] + 1)
        end
      end
      for id = 0, 5 do
        if (list[id] > 0) then
          if (blessings) then 
            blessings = blessings .. ", " 
          else
            blessings = ""
          end
          blessings = blessings .. PallyPower_BlessingID[id]
        end
      end
      if not (blessings) then
        blessings = "Nothing"
      end
      SendChatMessage(name ..": ".. blessings, type)
      PP_Debug(name ..": ".. blessings)
    end
    SendChatMessage(PallyPower_Assignments2, type)
  end
end

function PallyPower_FormatTime(time)
  if not time or time < 0 then 
    return ""; 
  end
  mins = floor(time / 60)
  secs = time - (mins * 60)
  return string.format("%d:%02d", mins, secs);
end

function PallyPowerGrid_Update()
  if not initalized then PallyPower_ScanSpells() end
  local i = 1;
  local numPallys = 0
  local name,skills
  if PallyPowerFrame:IsVisible() then
    PallyPowerFrame:SetScale(PP_PerUser.scalemain);
    for name,skills in AllPallys do
      getglobal("PallyPowerFramePlayer"..i.."Name"):SetText(name)
      getglobal("PallyPowerFramePlayer"..i.."Symbols"):SetText(skills["symbols"])
      getglobal("PallyPowerFramePlayer"..i.."Symbols"):SetTextColor(1,1,0.5)
      if (PallyPower_CanControl(name)) then
        getglobal("PallyPowerFramePlayer"..i.."Name"):SetTextColor(1,1,1)
      else
        if (PallyPower_CheckRaidLeader(name)) then
          getglobal("PallyPowerFramePlayer"..i.."Name"):SetTextColor(0,1,0)
        else
          getglobal("PallyPowerFramePlayer"..i.."Name"):SetTextColor(1,0,0)
        end
      end          
      for id = 0, 5 do
        if (skills[id]) then
          getglobal("PallyPowerFramePlayer"..i.."Icon"..id):Show()
          getglobal("PallyPowerFramePlayer"..i.."Skill"..id):Show()
          local txt = "";
          if (skills[id]["talent"] and (skills[id]["talent"]+0 > 0)) then 
            txt = "+"..skills[id]["talent"] 
          end                  
          getglobal("PallyPowerFramePlayer"..i.."Skill"..id):SetText(txt)
        else
          getglobal("PallyPowerFramePlayer"..i.."Icon"..id):Hide()
          getglobal("PallyPowerFramePlayer"..i.."Skill"..id):Hide()      
        end   
      end
      for id = 0, 8 do
        if (PallyPower_Assignments[name]) then
          getglobal("PallyPowerFramePlayer"..i.."Class"..id.."Icon"):SetTexture(BlessingIcon[PallyPower_Assignments[name][id]])
        else
          getglobal("PallyPowerFramePlayer"..i.."Class"..id.."Icon"):SetTexture(nil)
        end
      end
      i = i + 1
      numPallys = numPallys + 1
    end
    PallyPowerFrame:SetHeight(14 + 24 + 56 + (numPallys*70) + 22 )
    for i = 1, 12 do
       if i <= numPallys then
         getglobal("PallyPowerFramePlayer"..i):Show()
       else
         getglobal("PallyPowerFramePlayer"..i):Hide()
       end
    end
  end
end

function PallyPower_UpdateUI()
  if not initalized then PallyPower_ScanSpells() end
  PallyPowerBuffBar:SetScale(PP_PerUser.scalebar);
  if ((GetNumRaidMembers() == 0 and GetNumPartyMembers() == 0) or (not PP_IsPally )) then
    PallyPowerBuffBar:Hide()
  else
    PallyPowerBuffBar:Show()
    PallyPowerBuffBarTitleText:SetText(format(PallyPower_BuffBarTitle, PP_Symbols));
    BuffNum = 1
    local pname = UnitName("player")
    if PallyPower_Assignments[pname] then
      local assign = PallyPower_Assignments[pname]
      for class = 0, 8 do 
        local bid = rawget(assign, class)
        if (bid and bid ~= -1) then
          getglobal("PallyPowerBuffBarBuff"..BuffNum.."ClassIcon"):SetTexture(PallyPower_ClassTexture[class]);
          getglobal("PallyPowerBuffBarBuff"..BuffNum.."BuffIcon"):SetTexture(BlessingIcon[bid]);
          local btn = getglobal("PallyPowerBuffBarBuff"..BuffNum);
          btn.classID = class;
          btn.buffID = bid;
          btn.need = {};
          btn.have = {};
          btn.range = {};
          btn.dead = {};
          local nneed = 0;
          local nhave = 0;
          local ndead = 0;
          if CurrentBuffs[class] then
            for member, stats in CurrentBuffs[class] do
              if stats["visible"] then
                if not rawget(stats, bid) then 
                  if UnitIsDeadOrGhost(member) then
                    ndead = ndead + 1;
                    tinsert(btn.dead, stats["name"]);
                  else
                    nneed = nneed + 1 
                    tinsert(btn.need, stats["name"]);
                  end
                else
                  tinsert(btn.have, stats["name"]);
                  nhave = nhave + 1
                end
              else
                tinsert(btn.range, stats["name"]);
                nhave = nhave + 1
              end
            end
          end
          if ndead > 0 then
            getglobal("PallyPowerBuffBarBuff"..BuffNum.."Text"):SetText(nneed.." ("..ndead..")");
          else
            getglobal("PallyPowerBuffBarBuff"..BuffNum.."Text"):SetText(nneed);
          end          
          getglobal("PallyPowerBuffBarBuff"..BuffNum.."Time"):SetText(PallyPower_FormatTime(LastCast[bid..class]));
          if not (nneed > 0 or nhave > 0) then
          else
            BuffNum = BuffNum + 1
            if (nhave == 0) then
              btn:SetBackdropColor(1.0, 0.0, 0.0, 0.5);
            elseif (nneed > 0) then 
              btn:SetBackdropColor(1.0, 1.0, 0.5, 0.5);
            else
              btn:SetBackdropColor(0.0, 0.0, 0.0, 0.5);
            end
            btn:Show();
          end
        end
      end
    end    
    for rest = BuffNum, 9 do
        local btn = getglobal("PallyPowerBuffBarBuff"..rest);
        btn:Hide();
    end        
    PallyPowerBuffBar:SetHeight(30 + (34 * (BuffNum-1)));
  end
end
function PallyPower_ScanSpells()
    local RankInfo = {}
    local i = 1
    while true do
       local spellName, spellRank = GetSpellName(i, BOOKTYPE_SPELL)
       if not spellName then
          do break end
       end
      
       if not spellRank or spellRank == "" then spellRank = PallyPower_Rank1 end
       local _,_,bless = string.find(spellName, PallyPower_BlessingSpellSearch) 
       if bless then
          for id,name in PallyPower_BlessingID do
            if name==bless then
              local _,_,rank = string.find(spellRank, PallyPower_RankSearch);
              local rinfo = rawget(RankInfo, id)
              if (rinfo and spellRank < rinfo["rank"]) then
              else
                local entry = {};
                entry["rank"] = rank;
                entry["id"] = i;
                entry["name"] = name;
                entry["talent"] = 0;
                rawset(RankInfo, id, entry);
              end
            end
          end
       end
       i = i + 1
    end	
    local numTabs = GetNumTalentTabs();
    for t=1, numTabs do
      local numTalents = GetNumTalents(t);
      for i=1, numTalents do
        nameTalent, icon, iconx, icony, currRank, maxRank= GetTalentInfo(t,i);
        local _,_,bless = string.find(nameTalent, PallyPower_BlessingTalentSearch) 
        if bless then
          initalized=true;
          for id,name in PallyPower_BlessingID do
            if name==bless then
              local rinfo = rawget(RankInfo, id)
              if (rinfo) then
                rinfo["talent"] = currRank;
              end
            end
          end
        end              
      end
    end
    _,class=UnitClass("player");
    if class=="PALADIN" then
      AllPallys[UnitName("player")] = RankInfo;
      if initalized then PallyPower_SendSelf(); end
      PP_IsPally = true
    else
      PP_Debug("I'm not a paladin?? "..class);
      PP_IsPally = nil
      initalized=true;
    end
    PallyPower_ScanInventory()
end

function PallyPower_Refresh()
  AllPallys = {}
  PallyPower_ScanSpells()
  PallyPower_SendSelf()
  PallyPower_RequestSend()
  PallyPower_UpdateUI()
end

function PallyPower_Clear(fromupdate, who)
  if not who then who=UnitName("player") end
  for name, skills in PallyPower_Assignments do
    if (PallyPower_CheckRaidLeader(who) or name==who) then
      for class, id in PallyPower_Assignments[name] do
        rawset(PallyPower_Assignments[name], class, -1)
      end
    end
  end
  PallyPower_UpdateUI()
  if not fromupdate then PallyPower_SendMessage("CLEAR") end
end

function PallyPower_RequestSend()
  PallyPower_SendMessage("REQ")
end

function PallyPower_SendSelf()
  if not initalized then PallyPower_ScanSpells() end
  local pname = UnitName("player")
  if not AllPallys[pname] then return end
  msg = "SELF "
  local RankInfo = AllPallys[pname]
  for id=0, 5 do
    local rinfo = rawget(RankInfo, id)
    if (not rinfo) then 
      msg=msg.."nn";
    else
      msg = msg .. rinfo["rank"]
      msg = msg .. rinfo["talent"]
    end
  end
  msg = msg .. "@"
  local assign = PallyPower_Assignments[pname]
  for id=0, 8 do 
    local bid = assign and rawget(assign, id) or nil
    if (not bid) or bid == -1 then
      msg = msg .. "n"
    else
      msg = msg .. bid
    end
  end
  PallyPower_SendMessage(msg)
  PallyPower_SendMessage("SYMCOUNT "..PP_Symbols);
end

function PallyPower_SendMessage(msg)
  if GetNumRaidMembers() == 0 then
    SendAddonMessage(PP_PREFIX, msg, "PARTY");
  else
    SendAddonMessage(PP_PREFIX, msg, "RAID");
  end
end

function PallyPower_ParseMessage(sender, msg)
    if not (sender == UnitName("player")) then
      if msg == "REQ" then
        PallyPower_SendSelf()
      end
      if string.find(msg, "^SELF") then
        PallyPower_Assignments[sender] = {}
        AllPallys[sender] = {}
        _, _, numbers, assign = string.find(msg, "SELF ([0-9n]*)@?([0-9n]*)")
        for id = 0,5 do
          rank = string.sub(numbers, id*2 + 1, id*2 + 1)
          talent = string.sub(numbers, id*2 + 2, id * 2 + 2)
          if not (rank == "n") then
            local entry = {}
            entry["rank"] = rank
            entry["talent"] = talent
            rawset(AllPallys[sender], id, entry)
          end
        end
        if assign then 
          for id = 0,8 do
            tmp = string.sub(assign, id+1, id+1)
            if (tmp == "n" or tmp == "") then tmp = -1 end
            rawset(PallyPower_Assignments[sender], id, tmp + 0)
          end
        end
        PallyPower_UpdateUI()
      end
      if string.find(msg, "^ASSIGN") then
         _, _, name, class, skill = string.find(msg, "^ASSIGN (.*) (.*) (.*)") 
         if (not(name==sender)) and (not PallyPower_CheckRaidLeader(sender)) then return false end
         if (not PallyPower_Assignments[name]) then PallyPower_Assignments[name] = {} end
         class=class+0
         skill=skill+0
         rawset(PallyPower_Assignments[name], class, skill);
         PallyPower_UpdateUI()
      end
      if string.find(msg, "^MASSIGN") then
         _, _, name, skill = string.find(msg, "^MASSIGN (.*) (.*)") 
         if (not(name==sender)) and (not PallyPower_CheckRaidLeader(sender)) then return false end
         if (not PallyPower_Assignments[name]) then PallyPower_Assignments[name] = {} end
         skill=skill+0
         for class=0, 8 do
           rawset(PallyPower_Assignments[name], class, skill);
         end
         PallyPower_UpdateUI()
      end
      if string.find(msg, "^SYMCOUNT ([0-9]*)") then
         _, _, count = string.find(msg, "^SYMCOUNT ([0-9]*)")
         if AllPallys[sender] then
           AllPallys[sender]["symbols"] = count;
         else
           PallyPower_SendMessage("REQ");
         end
      end
      if string.find(msg, "^CLEAR") then
         PallyPower_Clear(true, sender)
      end
   end
end
function PallyPower_ShowCredits()
   GameTooltip:SetOwner(this, "ANCHOR_TOPLEFT")
   GameTooltip:SetText(PallyPower_Credits1, 1, 1, 1)
   GameTooltip:AddLine(PallyPower_Credits2, 1, 1, 1)
   GameTooltip:AddLine(PallyPower_Credits3)
   GameTooltip:AddLine(PallyPower_Credits4, 0, 1, 0)
   GameTooltip:AddLine(PallyPower_Credits5)
   GameTooltip:Show()
end

function PallyPowerFrame_MouseDown(btnArg)
  if ((not PallyPowerFrame.isLocked) or (PallyPowerFrame.isLocked == 0)) and (btnArg == "LeftButton") then 
    PallyPowerFrame:StartMoving()
    PallyPowerFrame.isMoving = true
  end
end

function PallyPowerFrame_MouseUp()
  if PallyPowerFrame.isMoving then 
    PallyPowerFrame:StopMovingOrSizing()
    PallyPowerFrame.isMoving = false
  end
end

function PallyPowerBuffBar_MouseDown(btnArg)
  if ((not PallyPowerBuffBar.isLocked) or (PallyPowerBuffBar.isLocked == 0)) and (btnArg == "LeftButton") then 
    PallyPowerBuffBar:StartMoving()
    PallyPowerBuffBar.isMoving = true
    PallyPowerBuffBar.startPosX = PallyPowerBuffBar:GetLeft()
    PallyPowerBuffBar.startPosY = PallyPowerBuffBar:GetTop()
  end
end

function PallyPowerBuffBar_MouseUp()
  if PallyPowerBuffBar.isMoving then 
    PallyPowerBuffBar:StopMovingOrSizing()
    PallyPowerBuffBar.isMoving = false
  end
  if abs(PallyPowerBuffBar.startPosX - PallyPowerBuffBar:GetLeft()) < 2 and abs(PallyPowerBuffBar.startPosY - PallyPowerBuffBar:GetTop()) < 2 then 
    PallyPowerFrame:Show()
    PallyPower_UpdateUI()
  end
end

function PallyPowerGridButton_OnLoad(btn)
end

function PallyPowerGridButton_OnClick(btn, mouseBtn)
  local _, _, pnum, cls = string.find(btn:GetName(), "PallyPowerFramePlayer(.+)Class(.+)")
  pnum = pnum + 0
  cls = cls + 0
  local pname = getglobal("PallyPowerFramePlayer"..pnum.."Name"):GetText()
  if not PallyPower_CanControl(pname) then return false end

  if mouseBtn == "RightButton" then
    rawset(PallyPower_Assignments[pname], cls, -1)
    PallyPower_UpdateUI()
    PallyPower_SendMessage("ASSIGN "..pname.." "..cls.." -1")  
  else
    PallyPower_PerformCycle(pname, cls)
  end
end

function PallyPowerGridButton_OnLeave(btn)
end

function PallyPowerGridButton_OnEnter(btn)
end

function PallyPower_PerformCycleBackwards(pname, cls)
  local shift = IsShiftKeyDown()
  if shift then cls = 4 end

  local cur = rawget(PallyPower_Assignments[pname], cls)
  if not cur or cur == -1 then cur = 6 end

  rawset(PallyPower_Assignments[pname], cls, -1)

  for test = cur - 1, -1, -1 do
    cur = test
    if PallyPower_CanBuff(pname, test) and (PallyPower_NeedsBuff(cls, test) or shift) then
      break
    end
  end

  if shift then
    for idx = 0, 8 do
      rawset(PallyPower_Assignments[pname], idx, cur)
    end
    PallyPower_SendMessage("MASSIGN "..pname.." "..cur)
  else
    rawset(PallyPower_Assignments[pname], cls, cur)
    PallyPower_SendMessage("ASSIGN "..pname.." "..cls.." "..cur)
  end

  PallyPower_UpdateUI()
end

function PallyPower_PerformCycle(pname, cls)
  local shift = IsShiftKeyDown()
  if shift then cls = 4 end

  local cur = rawget(PallyPower_Assignments[pname], cls) or -1
  rawset(PallyPower_Assignments[pname], cls, -1)

  for test = cur + 1, 6 do
    if PallyPower_CanBuff(pname, test) and (PallyPower_NeedsBuff(cls, test) or shift) then
      cur = test
      break
    end
  end

  if cur == 6 then cur = -1 end

  if shift then
    for idx = 0, 8 do
      rawset(PallyPower_Assignments[pname], idx, cur)
    end
    PallyPower_SendMessage("MASSIGN "..pname.." "..cur)
  else
    rawset(PallyPower_Assignments[pname], cls, cur)
    PallyPower_SendMessage("ASSIGN "..pname.." "..cls.." "..cur)
  end

  PallyPower_UpdateUI()
end

function PallyPower_CanBuff(pname, test)
  if test == 6 then return true end
  local pdata = AllPallys[pname]
  if not pdata then return false end
  local bdata = rawget(pdata, test)
  if (not bdata) or (bdata["rank"] == 0) then return false end
  return true
end

function PallyPower_NeedsBuff(cls, test)
  if test == 6 or test == -1 then return true end
  if (cls == 0 or cls == 1) and test == 0 then return false end

  for pname, skills in PallyPower_Assignments do
    if AllPallys[pname] and (rawget(skills, cls) == test) then
      return false
    end
  end
  return true
end

function PallyPower_CheckRaidLeader(nick)
  local rnum = GetNumRaidMembers()
  if rnum == 0 then
    for idx = 1, GetNumPartyMembers() do
      if nick == UnitName("party"..idx) and UnitIsPartyLeader("party"..idx) then
        return true
      end
    end
    return false
  end
  for idx = 1, rnum do
    local name, rank = GetRaidRosterInfo(idx)
    if rank >= 1 and name == nick then
      return true
    end
  end
  return false
end

function PallyPower_CanControl(pname)
  return (IsPartyLeader() or IsRaidLeader() or IsRaidOfficer() or (pname == UnitName("player")))
end
function PallyPower_ScanInventory()
  if not PP_IsPally then return end
  PP_Debug("Scanning for symbols")
  local oldcount = PP_Symbols
  PP_Symbols = 0
  for bag = 0, 4 do
    local bagslots = GetContainerNumSlots(bag)
    if bagslots then
      for slot = 1, bagslots do
        local link = GetContainerItemLink(bag, slot)
        if link and string.find(link, PallyPower_Symbol) then
          local _, count = GetContainerItemInfo(bag, slot)
          PP_Symbols = PP_Symbols + count
        end
      end
    end
  end
  if PP_Symbols ~= oldcount then
    PallyPower_SendMessage("SYMCOUNT "..PP_Symbols)
  end
  AllPallys[UnitName("player")]["symbols"] = PP_Symbols
end

PP_ScanInfo = nil

function PallyPower_ScanRaid()
  if not PP_IsPally then return end
  if not PP_ScanInfo then
    PP_Scanners = {}
    PP_ScanInfo = {}
    local rnum = GetNumRaidMembers()
    if rnum > 0 then
      for idx = 1, rnum do
        tinsert(PP_Scanners, "raid"..idx)
      end
    else
      tinsert(PP_Scanners, "player")
      for idx = 1, GetNumPartyMembers() do
        tinsert(PP_Scanners, "party"..idx)
      end
    end
  end

  local tests = PP_PerUser.scanperframe or 1
  if GetNumRaidMembers() > 0 then
    tests = 40
  end
   
  while getn(PP_Scanners) > 0 do
    local unit = tremove(PP_Scanners, 1)
    local name = UnitName(unit)
    local class = UnitClass(unit)
    if name and class then
      local cid = PallyPower_GetClassID(class)
      if not rawget(PP_ScanInfo, cid) then 
        rawset(PP_ScanInfo, cid, {}) 
      end
      local cinfo = rawget(PP_ScanInfo, cid)
      cinfo[unit] = {}
      cinfo[unit]["name"] = name
      cinfo[unit]["visible"] = UnitIsVisible(unit)
      
      local j = 1
      while UnitBuff(unit, j, true) do
        local buffIcon = UnitBuff(unit, j, true)
        local txtID = PallyPower_GetBuffTextureID(buffIcon)
        if txtID > 5 then 
          txtID = txtID - 6 
        end        
        rawset(cinfo[unit], txtID, true)
        j = j + 1
      end
    end
    tests = tests - 1
    PP_Debug("Scanning "..unit.." and "..tests.." remain")
    if tests <= 0 then return end
  end
  CurrentBuffs = PP_ScanInfo
  PP_ScanInfo = nil
  PP_NextScan = PP_PerUser.scanfreq
  PallyPower_ScanInventory()
end

function PallyPower_GetClassID(class)
  for id, name in PallyPower_ClassID do
    if name == class then return id end
  end
  return -1
end

function PallyPower_GetBuffTextureID(text)
  for id, name in BuffIcon do
    if name == text then return id end
  end
  return -2
end

function PallyPowerBuffButton_OnLoad(btn)
  this:SetBackdropColor(0.0, 0.0, 0.0, 0.5)
end

function PallyPowerBuffButton_OnClick(btn, mousebtn)
  local pname = UnitName("player")
  local spellInfo = AllPallys[pname] and rawget(AllPallys[pname], btn.buffID)
  if not spellInfo then return end

  local start, duration = GetSpellCooldown(spellInfo["id"], BOOKTYPE_SPELL)
  if start > 0 and duration > 1.5 then
    return
  end
  if start > 0 and (start + duration - GetTime()) > 0.1 then
    return
  end

  local cdata = rawget(CurrentBuffs, btn.classID)
  if not cdata then return end

  ClearTarget()
  CastSpell(spellInfo["id"], BOOKTYPE_SPELL)

  for unit, stats in cdata do
    if SpellCanTargetUnit(unit) and not UnitIsDeadOrGhost(unit) then
      PP_PendingCast = {
        buffID = btn.buffID,
        classID = btn.classID,
        unit = unit,
        name = UnitName(unit)
      }
      SpellTargetUnit(unit)
      TargetLastTarget()
      return
    end
  end

  SpellStopTargeting()
  TargetLastTarget()
  PallyPower_ShowFeedback(format(PallyPower_CouldntFind, PallyPower_BlessingID[btn.buffID], PallyPower_ClassID[btn.classID]), 0.0, 1.0, 0.0)
end

function PallyPowerBuffButton_OnEnter(btn)
   GameTooltip:SetOwner(this, "ANCHOR_TOPLEFT")
   GameTooltip:SetText(PallyPower_ClassID[btn.classID]..PallyPower_BuffFrameText..PallyPower_BlessingID[btn.buffID], 1, 1, 1)
   GameTooltip:AddLine(PallyPower_Have..table.concat(btn.have, ", "), 0.5, 1, 0.5)
   GameTooltip:AddLine(PallyPower_Need..table.concat(btn.need, ", "), 1, 0.5, 0.5)
   GameTooltip:AddLine(PallyPower_NotHere..table.concat(btn.range, ", "), 0.5, 0.5, 1)
   GameTooltip:AddLine(PallyPower_Dead..table.concat(btn.dead, ", "), 1, 0, 0)
   GameTooltip:Show()
end

function PallyPowerBuffButton_OnLeave(btn)
   GameTooltip:Hide()
end

function PallyPower_StartScaling(mBtn)
  if mBtn == "LeftButton" then
    this:LockHighlight()
    PallyPower.FrameToScale = this:GetParent()
    PallyPower.ScalingWidth = this:GetParent():GetWidth() * PallyPower.FrameToScale:GetParent():GetEffectiveScale()
    PallyPower.ScalingHeight = this:GetParent():GetHeight() * PallyPower.FrameToScale:GetParent():GetEffectiveScale()
    PallyPower_ScalingFrame:Show()
  end
end

function PallyPower_StopScaling(mBtn)
  if mBtn == "LeftButton" then
    PallyPower_ScalingFrame:Hide()
    PallyPower.FrameToScale = nil
    this:UnlockHighlight()
  end
end

local function really_setpoint(frame, point, relTo, relPoint, xoff, yoff)
  frame:SetPoint(point, relTo, relPoint, xoff, yoff)
end

function PallyPower_ScaleFrame(scale)
  local frame = PallyPower.FrameToScale
  local oldscale = frame:GetScale() or 1
  local framex = (frame:GetLeft() or PallyPowerPerOptions.XPos) * oldscale
  local framey = (frame:GetTop() or PallyPowerPerOptions.YPos) * oldscale

  frame:SetScale(scale)
  if frame:GetName() == "PallyPowerFrame" then
    really_setpoint(PallyPowerFrame, "TOPLEFT", "UIParent", "BOTTOMLEFT", framex / scale, framey / scale)
    PP_PerUser.scalemain = scale
  end
  if frame:GetName() == "PallyPowerBuffBar" then
    really_setpoint(PallyPowerBuffBar, "TOPLEFT", "UIParent", "BOTTOMLEFT", framex / scale, framey / scale)
    PP_PerUser.scalebar = scale
  end
end

function PallyPower_ScalingFrame_OnUpdate(elapsed)
  if not PallyPower.ScalingTime then PallyPower.ScalingTime = 0 end
  PallyPower.ScalingTime = PallyPower.ScalingTime + elapsed
  if PallyPower.ScalingTime > 0.25 then
    PallyPower.ScalingTime = 0
    local frame = PallyPower.FrameToScale
    local oldscale = frame:GetEffectiveScale()
    local framex, framey, cursorx, cursory = frame:GetLeft() * oldscale, frame:GetTop() * oldscale, GetCursorPosition()
    if PallyPower.ScalingWidth > PallyPower.ScalingHeight then
      if (cursorx - framex) > 32 then
        local newscale = (cursorx - framex) / PallyPower.ScalingWidth
        PallyPower_ScaleFrame(newscale)
      end
    else
      if (framey - cursory) > 32 then
        local newscale = (framey - cursory) / PallyPower.ScalingHeight
        PallyPower_ScaleFrame(newscale)
      end
    end
  end
end

function PallyPower_SetOption(opt, value)
  PP_PerUser[opt] = value
end

function PallyPower_Options()
  PallyPowerFrame:Hide()
  PallyPower_OptionsFrame:Show()
end

function PallyPower_ShowFeedback(msg, r, g, b, a)
  if PP_PerUser.chatfeedback then
    DEFAULT_CHAT_FRAME:AddMessage("[PallyPower] "..msg, r, g, b, a)
  else
    UIErrorsFrame:AddMessage(msg, r, g, b, a)
  end
end

function PallyPowerGridButton_OnMouseWheel(btn, delta)
  local _, _, pnum, cls = string.find(btn:GetName(), "PallyPowerFramePlayer(.+)Class(.+)")
  pnum = pnum + 0
  cls = cls + 0
  local pname = getglobal("PallyPowerFramePlayer"..pnum.."Name"):GetText()
  if not PallyPower_CanControl(pname) then return false end

  if delta == -1 then
    PallyPower_PerformCycle(pname, cls)
  else
    PallyPower_PerformCycleBackwards(pname, cls)
  end
end

function PallyPower_BarToggle()
  if (GetNumRaidMembers() == 0 and GetNumPartyMembers() == 0) or (not PP_IsPally) then
    PallyPower_ShowFeedback(" Not in raid or not a paladin", 0.5, 1, 1, 1)
  else
    if PallyPowerBuffBar:IsVisible() then
      PallyPowerBuffBar:Hide()
      PallyPower_ShowFeedback(" Bar hidden", 0.5, 1, 1, 1)
    else
      PallyPowerBuffBar:Show()
      PallyPower_ShowFeedback(" Bar visible", 0.5, 1, 1, 1)
    end
  end
end