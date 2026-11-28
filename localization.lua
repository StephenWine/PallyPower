PallyPower_Version = "1.066"
SLASH_PALLYPOWER1 = "/pp"
SLASH_PALLYPOWER2 = "/pallypower"

PallyPower_BlessingID = {}
rawset(PallyPower_BlessingID, 0, "Wisdom")
rawset(PallyPower_BlessingID, 1, "Might")
rawset(PallyPower_BlessingID, 2, "Salvation")
rawset(PallyPower_BlessingID, 3, "Light")
rawset(PallyPower_BlessingID, 4, "Kings")
rawset(PallyPower_BlessingID, 5, "Sanctuary")

PallyPower_BlessingTalentSearch = "Improved Blessing of (.*)"
PallyPower_BlessingSpellSearch = "Greater Blessing of (.*)"
PallyPower_Rank1 = "Rank 1"
PallyPower_RankSearch = "Rank (.*)"
PallyPower_Symbol = "Symbol of Kings"

PallyPower_Paladin = "PALADIN"

PallyPower_BuffFrameText = ": Blessing of "
PallyPower_Have = "Have: "
PallyPower_Need = "Need: "
PallyPower_NotHere = "Not Here: "
PallyPower_Dead = "Dead: "

PallyPower_BuffBarTitle = "Pally Buffs (%d)"

PallyPower_Credits1 = "Pally Power - by Aznamir"
PallyPower_Credits2 = "Version "..PallyPower_Version
PallyPower_Credits3 = ""
PallyPower_Credits4 = "Originaly by Sneakyfoot of Resurrection of Nathrezim"
PallyPower_Credits5 = "Special Thanks: Gnarf, Blackoz"

PallyPower_CouldntFind = "Couldn't find a target for %s on %s!"
PallyPower_Casting = "Casting %s on %s (%s)"
PallyPower_Assignments1 = "--- Paladin assignments ---"
PallyPower_Assignments2 = "--- end of assignments ---"

PallyPower_ClassID = {}
rawset(PallyPower_ClassID, 0, "Warrior")
rawset(PallyPower_ClassID, 1, "Rogue")
rawset(PallyPower_ClassID, 2, "Priest")
rawset(PallyPower_ClassID, 3, "Druid")
rawset(PallyPower_ClassID, 4, "Paladin")
rawset(PallyPower_ClassID, 5, "Hunter")
rawset(PallyPower_ClassID, 6, "Mage")
rawset(PallyPower_ClassID, 7, "Warlock")
rawset(PallyPower_ClassID, 8, "Shaman")

PALLYPOWER_CLEAR = "Clear"
PALLYPOWER_REFRESH = "Refresh"
PALLYPOWER_OPTIONS = "Options"
PALLYPOWER_OPTIONS_TITLE = "Pally Power Options"
PALLYPOWER_OPTIONS_SCAN = "Scan Frequency (seconds):"
PALLYPOWER_OPTIONS_SCAN2 = "Poll Per Frame: "
PALLYPOWER_OPTIONS_FEEDBACK_CHAT = "Show feedback in chat"

if (GetLocale() == "deDE") then
    rawset(PallyPower_BlessingID, 0, "Weisheit")
    rawset(PallyPower_BlessingID, 1, "Macht")
    rawset(PallyPower_BlessingID, 2, "Rettung")
    rawset(PallyPower_BlessingID, 3, "Lichts")
    rawset(PallyPower_BlessingID, 4, "K\195\182nige")
    rawset(PallyPower_BlessingID, 5, "Refugiums")

    PallyPower_BlessingTalentSearch = "Verbesserter Segen de[rs] (.*)"
    PallyPower_BlessingSpellSearch = "Gro\195\159er Segen de[rs] (.*)"

    PallyPower_Rank1 = "Rang 1"
    PallyPower_RankSearch = "Rang (.*)"
    PallyPower_Symbol = "Symbol der K\195\182nige"

    PallyPower_Paladin = "PALADIN"

    PallyPower_BuffFrameText = ": Segen der "
    PallyPower_BuffFrameText_Alt = ": Segen des "
    PallyPower_Have = "Hat: "
    PallyPower_Need = "Braucht: "
    PallyPower_NotHere = "Nicht hier: "
    PallyPower_Dead = "Tot: "

    PallyPower_BuffBarTitle = "Pally Buffs (%d)"

    PallyPower_Credits1 = "Pally Power - von Gnarf aka Sneakyfoot"
    PallyPower_Credits2 = "Version "..PallyPower_Version
    PallyPower_Credits3 = "Deutsche Lokalisierung von Nextorus"
    PallyPower_Credits4 = "Erstellt f\195\188r Resurrection auf Nathrezim"
    PallyPower_Credits5 = "Vielen Dank an: Falline, Indada, Pinch, Tir, Ossijeanne"

    PallyPower_CouldntFind = "Konnte kein Ziel finden f\195\188r %s auf %s!"
    PallyPower_Casting = "Spreche %s auf %s (%s)"

    PallyPower_ClassID = {}
    rawset(PallyPower_ClassID, 0, "Krieger")
    rawset(PallyPower_ClassID, 1, "Schurke")
    rawset(PallyPower_ClassID, 2, "Priester")
    rawset(PallyPower_ClassID, 3, "Druide")
    rawset(PallyPower_ClassID, 4, "Paladin")
    rawset(PallyPower_ClassID, 5, "J\195\164ger")
    rawset(PallyPower_ClassID, 6, "Magier")
    rawset(PallyPower_ClassID, 7, "Hexenmeister")
    rawset(PallyPower_ClassID, 8, "Schamane")

    PALLYPOWER_CLEAR = "L\195\182schen"
    PALLYPOWER_REFRESH = "Neu abfragen"
elseif (GetLocale() == "frFR") then
    PallyPower_BlessingID = {}
    rawset(PallyPower_BlessingID, 0, "de sagesse")
    rawset(PallyPower_BlessingID, 1, "de puissance")
    rawset(PallyPower_BlessingID, 2, "de salut")
    rawset(PallyPower_BlessingID, 3, "de lumi\195\168re")
    rawset(PallyPower_BlessingID, 4, "des rois")
    rawset(PallyPower_BlessingID, 5, "du sanctuaire")
    
    PallyPower_BlessingTalentSearch = "B\195\169n\195\169diction (.*) am\195\169lior\195\169e"
    PallyPower_BlessingSpellSearch = "B\195\169n\195\169diction (.*) sup\195\169rieure"
    PallyPower_Rank1 = "Rang 1"
    PallyPower_RankSearch = "Rang (.*)"
    PallyPower_Symbol = "Symbole des rois"
    
    PallyPower_Paladin = "PALADIN"
    
    PallyPower_BuffFrameText = ": B\195\169n\195\169diction de "
    PallyPower_Have = "A : "
    PallyPower_Need = "Besoin : "
    PallyPower_NotHere = "Pas ici : "
    PallyPower_Dead = "Mort : "
    
    PallyPower_BuffBarTitle = "Pally Buffs (%d)"
    
    PallyPower_Credits1 = "Pally Power - by Gnarf aka Sneakyfoot"
    PallyPower_Credits2 = "Version "..PallyPower_Version
    PallyPower_Credits3 = "Localisation Francaise par Gagou"
    PallyPower_Credits4 = "Made for Resurrection of Nathrezim"
    PallyPower_Credits5 = "Special Thanks: Falline, Indada, Pinch, Tir"
    
    PallyPower_CouldntFind = "Ne peut trouver une cible pour b\195\169n\195\169diction %s sur %s!"
    PallyPower_Casting = "Lance b\195\169n\195\169diction %s sur %s (%s)"
    
    PallyPower_ClassID = {}
    rawset(PallyPower_ClassID, 0, "Guerrier")
    rawset(PallyPower_ClassID, 1, "Voleur")
    rawset(PallyPower_ClassID, 2, "Pr\195\170tre")
    rawset(PallyPower_ClassID, 3, "Druide")
    rawset(PallyPower_ClassID, 4, "Paladin")
    rawset(PallyPower_ClassID, 5, "Chasseur")
    rawset(PallyPower_ClassID, 6, "Mage")
    rawset(PallyPower_ClassID, 7, "D\195\169moniste")
    rawset(PallyPower_ClassID, 8, "Chaman")
    
    PALLYPOWER_CLEAR = "Nettoyer"
    PALLYPOWER_REFRESH = "Rafraichir"
end