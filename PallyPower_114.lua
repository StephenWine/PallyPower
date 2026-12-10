if not (C_ChatInfo ~= nil or C_Container ~= nil or (_VERSION == "Lua 5.1")) then
  return
end

local PP_PREFIX = "PLPWR"
local initalized = false
local PP_IsPally = false
local PP_Symbols = 0
local PP_PendingCast = nil
local PP_DebugEnabled = false

AllPallys = AllPallys or {}
PallyPower_Assignments = PallyPower_Assignments or {}
LastCast = LastCast or {}
PP_SavedTimers = PP_SavedTimers or {}
LastCastOn = LastCastOn or {}
CurrentBuffs = CurrentBuffs or {}

PP_PerUser = PP_PerUser or {
  scalemain = 1,
  scalebar = 1,
  scanfreq = 10,
  scanperframe = 1,
  chatfeedback = false,
}
local PP_NextScan = PP_PerUser.scanfreq or 10

local BlessingIcon = {
  [0] = "Interface\\Icons\\Spell_Holy_GreaterBlessingofWisdom",
  [1] = "Interface\\Icons\\Spell_Holy_GreaterBlessingofKings",
  [2] = "Interface\\Icons\\Spell_Holy_GreaterBlessingofSalvation",
  [3] = "Interface\\Icons\\Spell_Holy_GreaterBlessingofLight",
  [4] = "Interface\\Icons\\Spell_Magic_GreaterBlessingofKings",
  [5] = "Interface\\Icons\\Spell_Holy_GreaterBlessingofSanctuary",
}

local BuffIcon = {
  [-1] = "Interface\\Icons\\Ability_Stealth",
  [0] = "Interface\\Icons\\Spell_Holy_GreaterBlessingofWisdom",
  [1] = "Interface\\Icons\\Spell_Holy_GreaterBlessingofKings",
  [2] = "Interface\\Icons\\Spell_Holy_GreaterBlessingofSalvation",
  [3] = "Interface\\Icons\\Spell_Holy_GreaterBlessingofLight",
  [4] = "Interface\\Icons\\Spell_Magic_GreaterBlessingofKings",
  [5] = "Interface\\Icons\\Spell_Holy_GreaterBlessingofSanctuary",
  [6] = "Interface\\Icons\\Spell_Holy_SealOfWisdom",
  [7] = "Interface\\Icons\\Spell_Holy_FistOfJustice",
  [8] = "Interface\\Icons\\Spell_Holy_SealOfSalvation",
  [9] = "Interface\\Icons\\Spell_Holy_PrayerOfHealing02",
  [10] = "Interface\\Icons\\Spell_Magic_MageArmor",
  [11] = "Interface\\Icons\\Spell_Nature_LightningShield",
}

local ClassTexture = {
  [0] = "Interface\\AddOns\\PallyPower\\Icons\\Warrior",
  [1] = "Interface\\AddOns\\PallyPower\\Icons\\Rogue",
  [2] = "Interface\\AddOns\\PallyPower\\Icons\\Priest",
  [3] = "Interface\\AddOns\\PallyPower\\Icons\\Druid",
  [4] = "Interface\\AddOns\\PallyPower\\Icons\\Paladin",
  [5] = "Interface\\AddOns\\PallyPower\\Icons\\Hunter",
  [6] = "Interface\\AddOns\\PallyPower\\Icons\\Mage",
  [7] = "Interface\\AddOns\\PallyPower\\Icons\\Warlock",
  [8] = "Interface\\AddOns\\PallyPower\\Icons\\Shaman",
}

local ClassTokenMap = {
  WARRIOR = 0, ROGUE = 1, PRIEST = 2, DRUID = 3, PALADIN = 4,
  HUNTER = 5, MAGE = 6, WARLOCK = 7, SHAMAN = 8,
}

local function PP_StripRealm(name)
  if not name then return nil end
  return string.match(name, "^([^%-]+)") or name
end

local function PP_GetCommChannel()
  local inInstance, instanceType = IsInInstance()
  if inInstance and (instanceType == "pvp" or instanceType == "arena") then
    if IsInGroup and LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
      return "INSTANCE_CHAT"
    end
    return "BATTLEGROUND"
  end
  if IsInGroup and LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
    return "INSTANCE_CHAT"
  end
  if IsInRaid() then
    return "RAID"
  elseif GetNumSubgroupMembers() > 0 then
    return "PARTY"
  end
  return nil
end

local function PP_SendMessage(msg)
  local ch = PP_GetCommChannel()
  if ch and C_ChatInfo and C_ChatInfo.SendAddonMessage then
    C_ChatInfo.SendAddonMessage(PP_PREFIX, msg, ch)
  end
end

local function PP_ShowFeedback(msg, r, g, b)
  if PP_PerUser.chatfeedback then
    DEFAULT_CHAT_FRAME:AddMessage("[PallyPower] " .. msg, r or 1, g or 1, b or 1)
  else
    UIErrorsFrame:AddMessage(msg, r or 1, g or 1, b or 1)
  end
end

local function PP_CheckRaidLeader(nick)
  if not IsInRaid() then
    for idx = 1, GetNumSubgroupMembers() do
      if nick == PP_StripRealm(UnitName("party" .. idx)) and UnitIsGroupLeader("party" .. idx) then
        return true
      end
    end
    return false
  end
  for idx = 1, GetNumGroupMembers() do
    local name, rank = GetRaidRosterInfo(idx)
    if rank and rank >= 1 and PP_StripRealm(name) == nick then
      return true
    end
  end
  return false
end

local function PP_CanControl(pname)
  if UnitIsGroupLeader("player") or UnitIsGroupAssistant("player") then
    return true
  end
  return (pname == UnitName("player"))
end
local function PP_ScanInventory()
  if not PP_IsPally then return end
  local oldCount = PP_Symbols
  PP_Symbols = 0
  for bag = 0, 4 do
    local slots = C_Container and C_Container.GetContainerNumSlots(bag) or GetContainerNumSlots(bag)
    if slots then
      for slot = 1, slots do
        local link = C_Container and C_Container.GetContainerItemLink(bag, slot) or GetContainerItemLink(bag, slot)
        if link and string.find(link, PallyPower_Symbol, 1, true) then
          if C_Container and C_Container.GetContainerItemInfo then
            local info = C_Container.GetContainerItemInfo(bag, slot)
            PP_Symbols = PP_Symbols + (info and info.stackCount or 0)
          else
            local _, count = GetContainerItemInfo(bag, slot)
            PP_Symbols = PP_Symbols + (count or 0)
          end
        end
      end
    end
  end
  if PP_Symbols ~= oldCount then
    PP_SendMessage("SYMCOUNT " .. PP_Symbols)
  end
  local pname = UnitName("player")
  if AllPallys[pname] then
    AllPallys[pname]["symbols"] = PP_Symbols
  end
end

local function PP_SendSelf()
  local pname = UnitName("player")
  if not AllPallys[pname] then return end
  PP_ScanInventory()
  local msg = "SELF "
  local RankInfo = AllPallys[pname]
  for id = 0, 5 do
    local rinfo = RankInfo[id]
    if not rinfo then
      msg = msg .. "nn"
    else
      msg = msg .. (rinfo["rank"] or "0") .. (rinfo["talent"] or "0")
    end
  end
  msg = msg .. "@"
  local assign = PallyPower_Assignments[pname]
  for id = 0, 8 do
    local bid = assign and assign[id]
    if not bid or bid == -1 then
      msg = msg .. "n"
    else
      msg = msg .. bid
    end
  end
  PP_SendMessage(msg)
  PP_SendMessage("SYMCOUNT " .. (PP_Symbols or 0))
end

local function PP_ScanSpells()
  local RankInfo = {}
  local LesserInfo = {}
  local i = 1
  while true do
    local spellName, spellRank = GetSpellBookItemName(i, BOOKTYPE_SPELL)
    if not spellName then break end
    if not spellRank or spellRank == "" then spellRank = PallyPower_Rank1 end
    local rank = string.match(spellRank, PallyPower_RankSearch)
    local rankNum = tonumber(rank) or 1

    local gBless = string.match(spellName, PallyPower_BlessingSpellSearch)
    if gBless then
      for id, name in pairs(PallyPower_BlessingID) do
        if name == gBless then
          local rinfo = RankInfo[id]
          if not rinfo or rankNum > (tonumber(rinfo["rank"]) or 0) then
            RankInfo[id] = {
              rank = tostring(rankNum),
              id = i,
              name = name,
              spellName = spellName,
              talent = 0,
            }
          end
        end
      end
    else
      local lBless = string.match(spellName, PallyPower_LesserBlessingSpellSearch)
      if lBless then
        for id, name in pairs(PallyPower_BlessingID) do
          if name == lBless then
            local linfo = LesserInfo[id]
            if not linfo or rankNum > (tonumber(linfo["rank"]) or 0) then
              LesserInfo[id] = {
                rank = tostring(rankNum),
                id = i,
                name = name,
                spellName = spellName,
              }
            end
          end
        end
      end
    end
    i = i + 1
  end

  for id, lentry in pairs(LesserInfo) do
    if not RankInfo[id] then
      RankInfo[id] = {
        rank = "0",
        id = lentry["id"],
        name = lentry["name"],
        spellName = lentry["spellName"],
        talent = 0,
        lesserOnly = true,
      }
    end
    RankInfo[id]["lesser"] = lentry
  end

  if GetNumTalentTabs and GetTalentInfo then
    for t = 1, GetNumTalentTabs() do
      for tid = 1, GetNumTalents(t) do
        local nameTalent, _, _, _, currRank = GetTalentInfo(t, tid)
        if nameTalent then
          local bless = string.match(nameTalent, PallyPower_BlessingTalentSearch)
          if bless then
            for id, name in pairs(PallyPower_BlessingID) do
              if name == bless and RankInfo[id] then
                RankInfo[id]["talent"] = currRank
              end
            end
          end
        end
      end
    end
  end

  local _, class = UnitClass("player")
  if class == "PALADIN" then
    local pname = UnitName("player")
    AllPallys[pname] = RankInfo
    PallyPower_Assignments[pname] = PallyPower_Assignments[pname] or {}
    PP_IsPally = true
    initalized = true
    PP_SendSelf()
  else
    PP_IsPally = false
    initalized = true
  end
  PP_ScanInventory()
end

local function PP_GetBuffTextureID(text)
  if type(text) == "number" then
    local fileMap = {
      [135912] = 0, [135993] = 1, [135967] = 2, [135909] = 3, [135995] = 4, [135911] = 5,
      [135968] = 6, [135906] = 7, [135969] = 8, [135943] = 9, [135994] = 10, [136051] = 11,
    }
    return fileMap[text] or -2
  end
  for id, name in pairs(BuffIcon) do
    if name == text then return id end
  end
  return -2
end

local function PP_ScanRaid114()
  if not PP_IsPally then return end
  local scan = {}
  local units = {}
  if IsInRaid() then
    for idx = 1, GetNumGroupMembers() do
      table.insert(units, "raid" .. idx)
    end
  else
    table.insert(units, "player")
    for idx = 1, GetNumSubgroupMembers() do
      table.insert(units, "party" .. idx)
    end
  end

  for _, unit in ipairs(units) do
    local name = PP_StripRealm(UnitName(unit))
    local _, classToken = UnitClass(unit)
    local cid = classToken and ClassTokenMap[classToken]
    if name and cid then
      scan[cid] = scan[cid] or {}
      scan[cid][unit] = {
        name = name,
        visible = UnitIsVisible(unit),
      }
      local j = 1
      while true do
        local icon
        if C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
          local aura = C_UnitAuras.GetBuffDataByIndex(unit, j, "HELPFUL")
          icon = aura and aura.icon
        else
          local _, tex = UnitBuff(unit, j)
          icon = tex
        end
        if not icon then break end
        local txtID = PP_GetBuffTextureID(icon)
        if txtID >= 0 then
          if txtID > 5 then txtID = txtID - 6 end
          scan[cid][unit][txtID] = true
        end
        j = j + 1
      end
    end
  end
  CurrentBuffs = scan
  PP_NextScan = PP_PerUser.scanfreq or 10
  PP_ScanInventory()
end

local function PP_IsInMySubgroup(unit)
  if not IsInRaid() then return true end
  local mySub = nil
  local pname = UnitName("player")
  for idx = 1, GetNumGroupMembers() do
    local name, _, subgroup = GetRaidRosterInfo(idx)
    if PP_StripRealm(name) == pname then
      mySub = subgroup
      break
    end
  end
  if not mySub then return false end
  local uIdx = string.match(unit, "^raid(%d+)$")
  if uIdx then
    local _, _, uSub = GetRaidRosterInfo(tonumber(uIdx))
    return uSub == mySub
  end
  return false
end

local function PP_PrepareCast(button, mouseBtn)
  if InCombatLockdown() then
    PP_ShowFeedback("Combat kozben nem valthato celpont!", 1, 0.2, 0.2)
    return
  end
  button:SetAttribute("type", nil)
  button:SetAttribute("spell", nil)
  button:SetAttribute("unit", nil)

  local pname = UnitName("player")
  local spellInfo = AllPallys[pname] and AllPallys[pname][button.buffID]
  if not spellInfo then return end

  local useLesser = (mouseBtn == "RightButton") or spellInfo["lesserOnly"] or (PP_Symbols <= 0)
  local bName = PallyPower_BlessingID[button.buffID] or spellInfo["name"] or "Unknown"
  local castSpellName = spellInfo["spellName"]
  local castLabel = "Greater Blessing of " .. bName
  local castDur = 15 * 60

  if useLesser then
    if spellInfo["lesser"] then
      castSpellName = spellInfo["lesser"]["spellName"]
      castLabel = "Blessing of " .. bName
      castDur = 10 * 60
    elseif not spellInfo["lesserOnly"] and PP_Symbols <= 0 then
      PP_ShowFeedback("No Symbol of Kings and no lesser blessing learned!", 1, 0.2, 0.2)
      return
    end
  end

  local start, duration = GetSpellCooldown(castSpellName)
  if start and start > 0 and duration and duration > 1.5 then return end

  local cdata = CurrentBuffs[button.classID]
  if not cdata then return end

  local targetUnit = nil
  for unit, stats in pairs(cdata) do
    if not stats[button.buffID] and not UnitIsDeadOrGhost(unit) and UnitIsVisible(unit) and CheckInteractDistance(unit, 4) then
      targetUnit = unit
      break
    end
  end
  if not targetUnit then
    for unit, stats in pairs(cdata) do
      if (not useLesser or PP_IsInMySubgroup(unit)) and not UnitIsDeadOrGhost(unit) and UnitIsVisible(unit) and CheckInteractDistance(unit, 4) then
        targetUnit = unit
        break
      end
    end
  end

  if not targetUnit then
    PP_ShowFeedback(string.format(PallyPower_CouldntFind, castLabel, PallyPower_ClassID[button.classID]), 0, 1, 0)
    return
  end

  PP_PendingCast = {
    buffID = button.buffID,
    classID = button.classID,
    unit = targetUnit,
    name = PP_StripRealm(UnitName(targetUnit)),
    spellLabel = castLabel,
    duration = castDur,
  }

  button:SetAttribute("type", "spell")
  button:SetAttribute("spell", castSpellName)
  button:SetAttribute("unit", targetUnit)
end
local MainFrame, BuffBarFrame, OptionsFrame
local PlayerRows = {}
local BuffButtons = {}

local function PP_StyleBox(frame, bgAlpha)
  if frame.SetBackdrop then
    frame:SetBackdrop({
      bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
      tile = true,
      tileSize = 16,
      edgeSize = 16,
      insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    frame:SetBackdropColor(0, 0, 0, bgAlpha or 0.85)
    frame:SetBackdropBorderColor(0.8, 0.8, 0.8, 1)
  end
end

local function PP_CanBuff(pname, test)
  if test == 6 then return true end
  local pdata = AllPallys[pname]
  return pdata and pdata[test] ~= nil
end

local function PP_NeedsBuff(cls, test)
  if test == 6 or test == -1 then return true end
  if (cls == 0 or cls == 1) and test == 0 then return false end
  for pname, skills in pairs(PallyPower_Assignments) do
    if AllPallys[pname] and skills[cls] == test then
      return false
    end
  end
  return true
end

local function PP_PerformCycle(pname, cls, backwards)
  PallyPower_Assignments[pname] = PallyPower_Assignments[pname] or {}
  local cur = PallyPower_Assignments[pname][cls]
  if backwards then
    if not cur or cur == -1 then cur = 6 end
    PallyPower_Assignments[pname][cls] = -1
    for test = cur - 1, -1, -1 do
      cur = test
      if PP_CanBuff(pname, test) and PP_NeedsBuff(cls, test) then break end
    end
  else
    cur = cur or -1
    PallyPower_Assignments[pname][cls] = -1
    for test = cur + 1, 6 do
      if PP_CanBuff(pname, test) and PP_NeedsBuff(cls, test) then
        cur = test
        break
      end
    end
    if cur == 6 then cur = -1 end
  end
  PallyPower_Assignments[pname][cls] = cur
  PP_SendMessage("ASSIGN " .. pname .. " " .. cls .. " " .. cur)
  PP_UpdateUI114()
end

local function PP_Refresh114()
  local pname = UnitName("player")
  AllPallys = {}
  PP_ScanSpells()
  PP_SendSelf()
  PP_SendMessage("REQ")
  if PP_CanControl(pname) then
    for targetPally, classes in pairs(PallyPower_Assignments) do
      if classes then
        for cls = 0, 8 do
          local bid = classes[cls]
          if bid ~= nil then
            PP_SendMessage("ASSIGN " .. targetPally .. " " .. cls .. " " .. bid)
          end
        end
      end
    end
  end
  PP_UpdateUI114()
end

local function PP_Clear114(fromUpdate, who)
  who = who or UnitName("player")
  for name, skills in pairs(PallyPower_Assignments) do
    if PP_CheckRaidLeader(who) or name == who then
      for class in pairs(skills) do
        skills[class] = -1
      end
    end
  end
  PP_UpdateUI114()
  if not fromUpdate then
    PP_SendMessage("CLEAR")
  end
end

local function PP_BuildUI114()
  if MainFrame then return end

   MainFrame = CreateFrame("Frame", "PP114_MainFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  MainFrame:SetSize(654, 180)
  if PP_PerUser.mainPos then
    MainFrame:SetPoint(PP_PerUser.mainPos[1], UIParent, PP_PerUser.mainPos[2], PP_PerUser.mainPos[3], PP_PerUser.mainPos[4])
  else
    MainFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  end
  MainFrame:SetFrameStrata("MEDIUM")
  MainFrame:SetMovable(true)
  MainFrame:EnableMouse(true)
  MainFrame:SetClampedToScreen(true)
  MainFrame:RegisterForDrag("LeftButton")
  MainFrame:SetScript("OnDragStart", MainFrame.StartMoving)
  MainFrame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint()
    PP_PerUser.mainPos = { point, relPoint, x, y }
  end)
  MainFrame:Hide()
  PP_StyleBox(MainFrame, 0.88)

  local titleText = MainFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  titleText:SetPoint("TOP", MainFrame, "TOP", 0, -10)
  titleText:SetText("Pally Power")

  local closeBtn = CreateFrame("Button", nil, MainFrame, "UIPanelCloseButton")
  closeBtn:SetPoint("TOPRIGHT", MainFrame, "TOPRIGHT", -2, -2)

  local refreshBtn = CreateFrame("Button", nil, MainFrame, "GameMenuButtonTemplate")
  refreshBtn:SetSize(100, 20)
  refreshBtn:SetPoint("BOTTOMRIGHT", MainFrame, "BOTTOMRIGHT", -7, 7)
  refreshBtn:SetText(PALLYPOWER_REFRESH)
  refreshBtn:SetScript("OnClick", PP_Refresh114)

  local clearBtn = CreateFrame("Button", nil, MainFrame, "GameMenuButtonTemplate")
  clearBtn:SetSize(100, 20)
  clearBtn:SetPoint("BOTTOMRIGHT", refreshBtn, "BOTTOMLEFT", -7, 0)
  clearBtn:SetText(PALLYPOWER_CLEAR)
  clearBtn:SetScript("OnClick", function() PP_Clear114() end)

  local optBtn = CreateFrame("Button", nil, MainFrame, "GameMenuButtonTemplate")
  optBtn:SetSize(100, 20)
  optBtn:SetPoint("BOTTOMRIGHT", clearBtn, "BOTTOMLEFT", -7, 0)
  optBtn:SetText(PALLYPOWER_OPTIONS)
  optBtn:SetScript("OnClick", function()
    MainFrame:Hide()
    OptionsFrame:Show()
  end)

  local function PP_AttachResizeGrip(parentFrame, scaleKey)
    local grip = CreateFrame("Button", nil, parentFrame)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", parentFrame, "BOTTOMRIGHT", 1, -1)
    grip:SetNormalTexture("Interface\\AddOns\\PallyPower\\PallyPower-ResizeGrip")
    grip:SetHighlightTexture("Interface\\AddOns\\PallyPower\\PallyPower-ResizeGrip", "ADD")
    grip:SetScript("OnMouseDown", function(self, btn)
      if btn == "LeftButton" then
        self:LockHighlight()
        self.isScaling = true
        self.baseW = parentFrame:GetWidth() * parentFrame:GetParent():GetEffectiveScale()
        self.baseH = parentFrame:GetHeight() * parentFrame:GetParent():GetEffectiveScale()
      end
    end)
    grip:SetScript("OnMouseUp", function(self, btn)
      if btn == "LeftButton" then
        self.isScaling = false
        self:UnlockHighlight()
      end
    end)
    grip:SetScript("OnUpdate", function(self)
      if not self.isScaling then return end
      local oldScale = parentFrame:GetEffectiveScale()
      local fx = (parentFrame:GetLeft() or 0) * oldScale
      local fy = (parentFrame:GetTop() or 0) * oldScale
      local cx, cy = GetCursorPosition()
      local newScale
      if self.baseW > self.baseH then
        if (cx - fx) > 32 then newScale = (cx - fx) / self.baseW end
      else
        if (fy - cy) > 32 then newScale = (fy - cy) / self.baseH end
      end
      if newScale and newScale >= 0.4 and newScale <= 2.5 then
        local curScale = parentFrame:GetScale() or 1
        local left = (parentFrame:GetLeft() or 400) * curScale
        local top = (parentFrame:GetTop() or 400) * curScale
        parentFrame:SetScale(newScale)
        parentFrame:ClearAllPoints()
        parentFrame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / newScale, top / newScale)
        PP_PerUser[scaleKey] = newScale
      end
    end)
  end

  PP_AttachResizeGrip(MainFrame, "scalemain")
  MainFrame:SetScale(PP_PerUser.scalemain or 1)

  for c = 0, 8 do
    local x = 135 + (c * 56)
    local line = MainFrame:CreateTexture(nil, "ARTWORK")
    line:SetSize(2, 56)
    line:SetPoint("TOPLEFT", MainFrame, "TOPLEFT", x, -24)
    line:SetColorTexture(1, 1, 1, 0.35)

    local cTex = MainFrame:CreateTexture(nil, "ARTWORK")
    cTex:SetSize(32, 32)
    cTex:SetPoint("TOPLEFT", MainFrame, "TOPLEFT", x + 12, -36)
    cTex:SetTexture(ClassTexture[c])
    if c == 8 then
      cTex:SetTexCoord(0, 0.92, 0.08, 1)
    end
  end

  local iconX = { 2, 44, 86, 2, 44, 86 }
  local iconY = { -28, -28, -28, -54, -54, -54 }

  for p = 1, 12 do
    local row = CreateFrame("Frame", nil, MainFrame)
    row:SetSize(632, 80)
    row:SetPoint("TOPLEFT", MainFrame, "TOPLEFT", 7, -80 - ((p - 1) * 80))

    local topSep = row:CreateTexture(nil, "OVERLAY")
    topSep:SetSize(632, 2)
    topSep:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 2)
    topSep:SetColorTexture(1, 1, 1, 0.35)

    for c = 0, 8 do
      local vLine = row:CreateTexture(nil, "OVERLAY")
      vLine:SetSize(2, 80)
      vLine:SetPoint("TOPLEFT", row, "TOPLEFT", 128 + (c * 56), 0)
      vLine:SetColorTexture(1, 1, 1, 0.35)
    end

    local nameFs = row:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    nameFs:SetPoint("TOPLEFT", row, "TOPLEFT", 2, -3)
    nameFs:SetJustifyH("LEFT")

    local symFs = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    symFs:SetPoint("TOPRIGHT", row, "TOPLEFT", 122, -3)
    symFs:SetTextColor(1, 1, 0.5)

    local icons, skills = {}, {}
    for b = 0, 5 do
      local ic = row:CreateTexture(nil, "OVERLAY")
      ic:SetSize(23, 23)
      ic:SetPoint("TOPLEFT", row, "TOPLEFT", iconX[b + 1], iconY[b + 1])
      ic:SetTexture(BlessingIcon[b])
      icons[b] = ic

      local sk = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
      sk:SetPoint("TOPLEFT", ic, "TOPRIGHT", 1, 0)
      sk:SetSize(24, 23)
      sk:SetJustifyH("LEFT")
      skills[b] = sk
    end

    local classBtns = {}
    for c = 0, 8 do
      local btn = CreateFrame("Button", nil, row)
      btn:SetSize(54, 54)
      btn:SetPoint("TOPLEFT", row, "TOPLEFT", 130 + (c * 56), -12)
      btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
      btn:EnableMouseWheel(true)

      local tex = btn:CreateTexture(nil, "OVERLAY")
      tex:SetSize(32, 32)
      tex:SetPoint("TOPLEFT", btn, "TOPLEFT", 11, -11)
      btn.icon = tex

      btn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
      btn:SetScript("OnClick", function(self, mouseBtn)
        local pname = row.pallyName
        if pname and PP_CanControl(pname) then
          if mouseBtn == "RightButton" then
            PallyPower_Assignments[pname] = PallyPower_Assignments[pname] or {}
            PallyPower_Assignments[pname][c] = -1
            PP_SendMessage("ASSIGN " .. pname .. " " .. c .. " -1")
            PP_UpdateUI114()
          else
            PP_PerformCycle(pname, c, false)
          end
        end
      end)
      btn:SetScript("OnMouseWheel", function(self, delta)
        local pname = row.pallyName
        if pname and PP_CanControl(pname) then
          PP_PerformCycle(pname, c, delta > 0)
        end
      end)
      classBtns[c] = btn
    end

    PlayerRows[p] = {
      frame = row,
      name = nameFs,
      symbols = symFs,
      icons = icons,
      skills = skills,
      classBtns = classBtns,
    }
  end
   BuffBarFrame = CreateFrame("Frame", "PP114_BuffBar", UIParent)
  BuffBarFrame:SetSize(110, 32)
  if PP_PerUser.barPos then
    BuffBarFrame:SetPoint(PP_PerUser.barPos[1], UIParent, PP_PerUser.barPos[2], PP_PerUser.barPos[3], PP_PerUser.barPos[4])
  else
    BuffBarFrame:SetPoint("LEFT", UIParent, "LEFT", 20, 0)
  end
  BuffBarFrame:SetFrameStrata("LOW")
  BuffBarFrame:SetMovable(true)
  BuffBarFrame:EnableMouse(true)
  BuffBarFrame:SetClampedToScreen(true)

  local titleBtn = CreateFrame("Button", nil, BuffBarFrame)
  titleBtn:SetSize(110, 20)
  titleBtn:SetPoint("TOP", BuffBarFrame, "TOP", 0, -5)
  titleBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  titleBtn:RegisterForDrag("LeftButton")

  local titleFs = titleBtn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  titleFs:SetPoint("CENTER", titleBtn, "CENTER", 0, 0)
  BuffBarFrame.titleText = titleFs

  titleBtn:SetScript("OnDragStart", function()
    BuffBarFrame:StartMoving()
  end)
  titleBtn:SetScript("OnDragStop", function()
    BuffBarFrame:StopMovingOrSizing()
    local point, _, relPoint, x, y = BuffBarFrame:GetPoint()
    PP_PerUser.barPos = { point, relPoint, x, y }
  end)
  titleBtn:SetScript("OnClick", function()
    if MainFrame:IsVisible() then
      MainFrame:Hide()
    else
      MainFrame:Show()
      PP_UpdateUI114()
    end
  end)
  titleBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
    GameTooltip:SetText(PallyPower_Credits1, 1, 1, 1)
    GameTooltip:AddLine("Bal klikk: Ablak megnyitasa | Huzas: Mozgatas", 0.5, 1, 0.5)
    GameTooltip:Show()
  end)
  titleBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

  for i = 1, 9 do
    local tpl = BackdropTemplateMixin and "SecureActionButtonTemplate,BackdropTemplate" or "SecureActionButtonTemplate"
    local b = CreateFrame("Button", "PP114_BuffBtn" .. i, BuffBarFrame, tpl)
    b:SetSize(100, 34)
    b:SetPoint("TOPLEFT", BuffBarFrame, "TOPLEFT", 5, -25 - ((i - 1) * 34))
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp", "LeftButtonDown", "RightButtonDown")
    PP_StyleBox(b, 0.5)

    local cIc = b:CreateTexture(nil, "ARTWORK")
    cIc:SetSize(24, 24)
    cIc:SetPoint("LEFT", b, "LEFT", 5, 0)
    b.classIcon = cIc

    local bIc = b:CreateTexture(nil, "ARTWORK")
    bIc:SetSize(24, 24)
    bIc:SetPoint("LEFT", cIc, "RIGHT", 3, 0)
    b.buffIcon = bIc

    local tFs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tFs:SetPoint("TOPRIGHT", b, "TOPRIGHT", -5, -4)
    b.timeText = tFs

    local nFs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    nFs:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -5, 4)
    b.countText = nFs

    b:SetScript("PreClick", function(self, mouseBtn)
      PP_PrepareCast(self, mouseBtn)
    end)
    b:SetScript("OnEnter", function(self)
      if not self.classID or not self.buffID then return end
      GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
      GameTooltip:SetText((PallyPower_ClassID[self.classID] or "") .. PallyPower_BuffFrameText .. (PallyPower_BlessingID[self.buffID] or ""), 1, 1, 1)
      if self.have and table.getn(self.have) > 0 then GameTooltip:AddLine(PallyPower_Have .. table.concat(self.have, ", "), 0.5, 1, 0.5) end
      if self.need and table.getn(self.need) > 0 then GameTooltip:AddLine(PallyPower_Need .. table.concat(self.need, ", "), 1, 0.5, 0.5) end
      if self.range and table.getn(self.range) > 0 then GameTooltip:AddLine(PallyPower_NotHere .. table.concat(self.range, ", "), 0.5, 0.5, 1) end
      if self.dead and table.getn(self.dead) > 0 then GameTooltip:AddLine(PallyPower_Dead .. table.concat(self.dead, ", "), 1, 0, 0) end

      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    BuffButtons[i] = b
  end

  PP_AttachResizeGrip(BuffBarFrame, "scalebar")
  BuffBarFrame:SetScale(PP_PerUser.scalebar or 1)

  OptionsFrame = CreateFrame("Frame", "PP114_OptionsFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
  OptionsFrame:SetSize(300, 160)
  OptionsFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  OptionsFrame:SetFrameStrata("DIALOG")
  OptionsFrame:SetMovable(true)
  OptionsFrame:EnableMouse(true)
  OptionsFrame:RegisterForDrag("LeftButton")
  OptionsFrame:SetScript("OnDragStart", OptionsFrame.StartMoving)
  OptionsFrame:SetScript("OnDragStop", OptionsFrame.StopMovingOrSizing)
  OptionsFrame:Hide()
  PP_StyleBox(OptionsFrame, 0.9)

  local oTitle = OptionsFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  oTitle:SetPoint("TOP", OptionsFrame, "TOP", 0, -10)
  oTitle:SetText(PALLYPOWER_OPTIONS_TITLE)

  local oClose = CreateFrame("Button", nil, OptionsFrame, "UIPanelCloseButton")
  oClose:SetPoint("TOPRIGHT", OptionsFrame, "TOPRIGHT", 2, 2)

  local opt1Text = OptionsFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  opt1Text:SetPoint("TOPLEFT", OptionsFrame, "TOPLEFT", 10, -35)
  opt1Text:SetText(PALLYPOWER_OPTIONS_SCAN)

  local scan1 = CreateFrame("EditBox", nil, OptionsFrame, "InputBoxTemplate")
  scan1:SetSize(45, 20)
  scan1:SetPoint("TOPRIGHT", OptionsFrame, "TOPRIGHT", -12, -32)
  scan1:SetAutoFocus(false)
  scan1:SetNumeric(true)
  scan1:SetMaxLetters(4)
  scan1:SetScript("OnShow", function(self) self:SetText(tostring(PP_PerUser.scanfreq or 10)) end)
  scan1:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  scan1:SetScript("OnEscapePressed", function() OptionsFrame:Hide() end)
  scan1:SetScript("OnTextChanged", function(self)
    local val = self:GetNumber()
    if val and val > 0 then PP_PerUser.scanfreq = val end
  end)

  local opt2Text = OptionsFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  opt2Text:SetPoint("TOPLEFT", OptionsFrame, "TOPLEFT", 10, -65)
  opt2Text:SetText(PALLYPOWER_OPTIONS_SCAN2)

  local scan2 = CreateFrame("EditBox", nil, OptionsFrame, "InputBoxTemplate")
  scan2:SetSize(45, 20)
  scan2:SetPoint("TOPRIGHT", OptionsFrame, "TOPRIGHT", -12, -62)
  scan2:SetAutoFocus(false)
  scan2:SetNumeric(true)
  scan2:SetMaxLetters(4)
  scan2:SetScript("OnShow", function(self) self:SetText(tostring(PP_PerUser.scanperframe or 1)) end)
  scan2:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  scan2:SetScript("OnEscapePressed", function() OptionsFrame:Hide() end)
  scan2:SetScript("OnTextChanged", function(self)
    local val = self:GetNumber()
    if val and val > 0 then PP_PerUser.scanperframe = val end
  end)

  local opt3Text = OptionsFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  opt3Text:SetPoint("TOPLEFT", OptionsFrame, "TOPLEFT", 10, -95)
  opt3Text:SetText(PALLYPOWER_OPTIONS_FEEDBACK_CHAT)

  local cb = CreateFrame("CheckButton", nil, OptionsFrame, "UICheckButtonTemplate")
  cb:SetSize(24, 24)
  cb:SetPoint("TOPRIGHT", OptionsFrame, "TOPRIGHT", -10, -90)
  cb:SetScript("OnShow", function(self) self:SetChecked(PP_PerUser.chatfeedback) end)
  cb:SetScript("OnClick", function(self)
    PP_PerUser.chatfeedback = self:GetChecked()
  end)
end

function PP_UpdateUI114()
  if not initalized then PP_ScanSpells() end
  if not MainFrame then PP_BuildUI114() end
  MainFrame:SetScale(PP_PerUser.scalemain or 1)
  BuffBarFrame:SetScale(PP_PerUser.scalebar or 1)

  if not PP_IsPally then
    BuffBarFrame:Hide()
  else
    BuffBarFrame:Show()
    BuffBarFrame.titleText:SetText(string.format(PallyPower_BuffBarTitle, PP_Symbols))
    local buffNum = 1
    local pname = UnitName("player")
    local assign = PallyPower_Assignments[pname]
    if assign then
      for class = 0, 8 do
        local bid = assign[class]
        if bid and bid ~= -1 then
          local btn = BuffButtons[buffNum]
          btn.classID = class
          btn.buffID = bid
          btn.classIcon:SetTexture(ClassTexture[class])
          if class == 8 then
            btn.classIcon:SetTexCoord(0, 0.92, 0.08, 1)
          else
            btn.classIcon:SetTexCoord(0, 1, 0, 1)
          end
          btn.buffIcon:SetTexture(BlessingIcon[bid])
          btn.need, btn.have, btn.range, btn.dead = {}, {}, {}, {}
          local nneed, nhave, ndead = 0, 0, 0
          if CurrentBuffs[class] then
            for member, stats in pairs(CurrentBuffs[class]) do
              if stats["visible"] then
                if not stats[bid] then
                  if UnitIsDeadOrGhost(member) then
                    ndead = ndead + 1
                    table.insert(btn.dead, stats["name"])
                  else
                    nneed = nneed + 1
                    table.insert(btn.need, stats["name"])
                  end
                else
                  nhave = nhave + 1
                  table.insert(btn.have, stats["name"])
                end
              else
                nhave = nhave + 1
                table.insert(btn.range, stats["name"])
              end
            end
          end
          btn.countText:SetText(ndead > 0 and (nneed .. " (" .. ndead .. ")") or tostring(nneed))
          local rem = LastCast[bid .. class]
          if rem and rem > 0 then
            local mins = math.floor(rem / 60)
            local secs = math.floor(rem - (mins * 60))
            btn.timeText:SetText(string.format("%d:%02d", mins, secs))
          else
            btn.timeText:SetText("")
          end
          if (nneed > 0 or nhave > 0) then
            if btn.SetBackdropColor then
              if nhave == 0 then
                btn:SetBackdropColor(1, 0, 0, 0.65)
              elseif nneed > 0 then
                btn:SetBackdropColor(1, 1, 0.4, 0.65)
              else
                btn:SetBackdropColor(0, 0, 0, 0.65)
              end
            end
            btn:Show()
            buffNum = buffNum + 1
          end
        end
      end
    end
    for rest = buffNum, 9 do
      BuffButtons[rest]:Hide()
    end
        BuffBarFrame:SetHeight(30 + (34 * (buffNum - 1)))
  end

  if MainFrame:IsVisible() then
    local idx = 1
    for name, skills in pairs(AllPallys) do
      local r = PlayerRows[idx]
      if r then
        r.frame.pallyName = name
        r.name:SetText(name)
        r.symbols:SetText(skills["symbols"] or "")
        if PP_CanControl(name) then
          r.name:SetTextColor(1, 1, 1)
        elseif PP_CheckRaidLeader(name) then
          r.name:SetTextColor(0, 1, 0)
        else
          r.name:SetTextColor(1, 0, 0)
        end
        for b = 0, 5 do
          if skills[b] then
            r.icons[b]:Show()
            r.skills[b]:Show()
            local tal = tonumber(skills[b]["talent"]) or 0
            r.skills[b]:SetText(tal > 0 and ("+" .. tal) or "")
          else
            r.icons[b]:Hide()
            r.skills[b]:Hide()
          end
        end
        for c = 0, 8 do
          local bid = PallyPower_Assignments[name] and PallyPower_Assignments[name][c]
          r.classBtns[c].icon:SetTexture(bid and BlessingIcon[bid] or nil)
        end
        r.frame:Show()
        idx = idx + 1
      end
    end
    local count = idx - 1
    for rest = idx, 12 do
      PlayerRows[rest].frame:Hide()
    end
    MainFrame:SetHeight(14 + 24 + 56 + (count * 80) + 22)
  end
end

local function PP_ParseMessage114(sender, msg)
  sender = PP_StripRealm(sender)
  local pname = UnitName("player")
  if not sender or sender == pname then return end

  if msg == "VERCHECK" then
    PP_SendMessage("VERREPLY " .. PallyPower_Version .. " (1.14)")
  elseif string.find(msg, "^VERREPLY ") then
    local verInfo = string.match(msg, "^VERREPLY (.*)")
    DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[StonePower]|r " .. sender .. ": " .. (verInfo or "?"))
  elseif msg == "REQ" then
    PP_SendSelf()
    if PP_CanControl(pname) and PallyPower_Assignments[sender] then
      for cls = 0, 8 do
        local bid = PallyPower_Assignments[sender][cls]
        if bid ~= nil then
          PP_SendMessage("ASSIGN " .. sender .. " " .. cls .. " " .. bid)
        end
      end
    end
  elseif string.find(msg, "^SELF") then
    local oldSymbols = AllPallys[sender] and AllPallys[sender]["symbols"]
    PallyPower_Assignments[sender] = PallyPower_Assignments[sender] or {}
    AllPallys[sender] = { symbols = oldSymbols }
    local numbers, assign = string.match(msg, "^SELF ([0-9n]*)@?([0-9n]*)")
    if numbers then
      for id = 0, 5 do
        local rank = string.sub(numbers, id * 2 + 1, id * 2 + 1)
        local talent = string.sub(numbers, id * 2 + 2, id * 2 + 2)
        if rank ~= "n" and rank ~= "" then
          AllPallys[sender][id] = { rank = rank, talent = talent }
        end
      end
    end
    if assign and assign ~= "" then
      for id = 0, 8 do
        local tmp = string.sub(assign, id + 1, id + 1)
        local val = (tmp == "n" or tmp == "") and -1 or tonumber(tmp)
        if PallyPower_Assignments[sender][id] == nil or not PP_CanControl(pname) then
          PallyPower_Assignments[sender][id] = val
        end
      end
    end
    PP_UpdateUI114()
  elseif string.find(msg, "^ASSIGN") then
    local name, class, skill = string.match(msg, "^ASSIGN ([^ ]+) ([^ ]+) ([^ ]+)")
    name = PP_StripRealm(name)
    if name and (name == sender or PP_CheckRaidLeader(sender)) then
      PallyPower_Assignments[name] = PallyPower_Assignments[name] or {}
      PallyPower_Assignments[name][tonumber(class)] = tonumber(skill)
      PP_UpdateUI114()
    end
  elseif string.find(msg, "^MASSIGN") then
    local name, skill = string.match(msg, "^MASSIGN ([^ ]+) ([^ ]+)")
    name = PP_StripRealm(name)
    if name and (name == sender or PP_CheckRaidLeader(sender)) then
      PallyPower_Assignments[name] = PallyPower_Assignments[name] or {}
      for cls = 0, 8 do
        PallyPower_Assignments[name][cls] = tonumber(skill)
      end
      PP_UpdateUI114()
    end
  elseif string.find(msg, "^SYMCOUNT") then
    local count = string.match(msg, "^SYMCOUNT ([0-9]*)")
    if not AllPallys[sender] then
      AllPallys[sender] = {}
      PP_SendMessage("REQ")
    end
    AllPallys[sender]["symbols"] = count
    PP_UpdateUI114()
  elseif string.find(msg, "^CLEAR") then
    PP_Clear114(true, sender)
  end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("VARIABLES_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("SPELLS_CHANGED")
ev:RegisterEvent("GROUP_ROSTER_UPDATE")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
ev:RegisterEvent("UNIT_SPELLCAST_FAILED")
ev:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED")

ev:SetScript("OnEvent", function(_, event, a1, a2, a3, a4)
  if event == "VARIABLES_LOADED" then
    if MainFrame and PP_PerUser.mainPos then
      MainFrame:ClearAllPoints()
      MainFrame:SetPoint(PP_PerUser.mainPos[1], UIParent, PP_PerUser.mainPos[2], PP_PerUser.mainPos[3], PP_PerUser.mainPos[4])
    end
    if BuffBarFrame and PP_PerUser.barPos then
      BuffBarFrame:ClearAllPoints()
      BuffBarFrame:SetPoint(PP_PerUser.barPos[1], UIParent, PP_PerUser.barPos[2], PP_PerUser.barPos[3], PP_PerUser.barPos[4])
    end
  elseif event == "PLAYER_LOGIN" then
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
      C_ChatInfo.RegisterAddonMessagePrefix(PP_PREFIX)
    end
    PP_BuildUI114()
    PP_ScanSpells()
    if PP_SavedTimers then
      local now = GetTime()
      for key, expTime in pairs(PP_SavedTimers) do
        local rem = expTime - now
        if rem > 0 then
          LastCast[key] = rem
        else
          PP_SavedTimers[key] = nil
        end
      end
    end
    PP_ScanRaid114()
    PP_UpdateUI114()
  elseif event == "PLAYER_ENTERING_WORLD" or event == "SPELLS_CHANGED" or event == "GROUP_ROSTER_UPDATE" then
    PP_BuildUI114()
    PP_ScanSpells()
    if IsInRaid() or GetNumSubgroupMembers() > 0 then
      PP_SendSelf()
      PP_SendMessage("REQ")
    end
    PP_ScanRaid114()
    PP_UpdateUI114()
  elseif event == "CHAT_MSG_ADDON" and a1 == PP_PREFIX and (a3 == "PARTY" or a3 == "RAID" or a3 == "BATTLEGROUND" or a3 == "INSTANCE_CHAT") then
    PP_ParseMessage114(a4, a2)
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" and a1 == "player" and PP_PendingCast then
    local p = PP_PendingCast
    local key = p.buffID .. p.classID
    local dur = p.duration or (15 * 60)
    LastCast[key] = dur
    PP_SavedTimers[key] = GetTime() + dur
    PP_ShowFeedback(string.format(PallyPower_Casting, p.spellLabel or PallyPower_BlessingID[p.buffID], PallyPower_ClassID[p.classID], p.name), 0, 1, 0)
    PP_NextScan = 0.5
    PP_PendingCast = nil
  elseif (event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED") and a1 == "player" and PP_PendingCast then
    PP_PendingCast = nil
  end
end)

ev:SetScript("OnUpdate", function(_, elapsed)
  PP_NextScan = PP_NextScan - elapsed
  if PP_NextScan <= 0 and PP_IsPally then
    PP_ScanRaid114()
    PP_UpdateUI114()
  end
  for k, v in pairs(LastCast) do
    LastCast[k] = v - elapsed
  end
end)

SlashCmdList["PALLYPOWER"] = function(msg)
  if not MainFrame then PP_BuildUI114() end
  if msg == "debug" then
    PP_DebugEnabled = not PP_DebugEnabled
    return
  end
  if msg == "ver" or msg == "version" then
    DEFAULT_CHAT_FRAME:AddMessage("|cff33ff99[StonePower] Verzio ellenorzes kuldese...|r")
    DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[StonePower]|r " .. UnitName("player") .. ": " .. PallyPower_Version .. " (1.14)")
    PP_SendMessage("VERCHECK")
    return
  end
  if MainFrame:IsVisible() then
    MainFrame:Hide()
  else
    MainFrame:Show()
    PP_UpdateUI114()
  end
end