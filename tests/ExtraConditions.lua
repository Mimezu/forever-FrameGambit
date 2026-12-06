__print = print
local root = arg and arg[1] or "Interface/AddOns/FrameGambit"
local now, driver, wakes = 10, nil, 0
GetTime = function() return now end
SlashCmdList = {}
C_Timer = { After = function() end }
CreateFrame = function()
    driver = { scripts = {}, events = {} }
    function driver:RegisterEvent(event) self.events[event] = true end
    driver.RegisterUnitEvent = driver.RegisterEvent
    function driver:SetScript(event, fn) self.scripts[event] = fn end
    function driver:GetScript(event) return self.scripts[event] end
    return driver
end
local ns = {}
assert(loadfile(root .. "/Core.lua"))("FrameGambit", ns)
assert(loadfile(root .. "/ExtraConditions.lua"))("FrameGambit", ns)
ns.Wake = function() wakes = wakes + 1 end
local secret = {}
issecretvalue = function(v) return rawequal(v, secret) end
local units, raid, instance, mapID = {}, false, false, 84
IsInRaid = function() return raid end
IsInInstance = function() return instance end
UnitExists = function(u) return units[u] ~= nil end
UnitIsConnected = function(u) return units[u] and units[u].connected ~= false end
UnitAffectingCombat = function(u) return units[u] and units[u].combat or false end
UnitGUID = function(u) return units[u] and units[u].guid end
UnitName = function(u) return units[u] and units[u].name, units[u] and units[u].realm end
UnitCanAttack = function(_, u) return units[u] and units[u].hostile or false end
UnitIsDeadOrGhost = function(u) return units[u] and units[u].dead or false end
UnitClassification = function(u) return units[u] and units[u].classification end
UnitThreatSituation = function(_, u) return units[u] and units[u].threat end
UnitDetailedThreatSituation = function(_, u) return false, 0, 0, 0, units[u] and units[u].rawThreat end
C_Map = {
    GetBestMapForUnit = function() return mapID end,
    GetMapInfo = function(id) return { parentMapID = id == 9999 and 84 or 0 } end,
}
local needed = { party_combat = true, major_city = true, elite_combat = true }
local function state()
    local c = {}
    ns:BuildExtraConditionContext(needed, c)
    return c
end
assert(state().major_city and not state().party_combat and not state().elite_combat)
mapID = 1453; assert(state().major_city, "Forever city")
mapID = 2393; assert(state().major_city, "Midnight city")
mapID = 9999; assert(state().major_city, "City interior inherits city")
mapID = 12; IsResting = function() return true end
assert(not state().major_city, "An outdoor inn is not a city")
mapID = 84; instance = true; assert(not state().major_city, "City dungeon is not outdoor city")
instance = false; mapID = secret; assert(not state().major_city)
mapID = nil; assert(not state().major_city)
mapID = 84
units.player = { combat = true, guid = "self", name = "Self" }
assert(not state().party_combat, "Player excluded")
units.party1 = { combat = true, guid = "friend", name = "Friend" }
assert(state().party_combat)
units.party1.connected = false; assert(not state().party_combat)
units.party1.connected = true; units.party1.combat = secret; assert(not state().party_combat)
units.party1.combat = true; raid = true; assert(not state().party_combat)
raid = false
units.target = { hostile = true, classification = "elite" }
assert(not state().elite_combat, "Targeting an idle elite does not count")
units.target.threat = 0; assert(not state().elite_combat, "Status zero needs readable positive threat")
units.target.rawThreat = 0; assert(not state().elite_combat, "No threat does not count")
units.target.rawThreat = secret; assert(not state().elite_combat, "Secret threat does not count")
units.target.rawThreat = 25; assert(state().elite_combat, "Non-tanking positive threat counts")
local detailedThreat = UnitDetailedThreatSituation
UnitDetailedThreatSituation = nil; assert(not state().elite_combat, "Missing detailed API is unavailable")
UnitDetailedThreatSituation = function() error("restricted") end
assert(not state().elite_combat, "Failing detailed API is unavailable")
UnitDetailedThreatSituation = detailedThreat
units.target.threat = secret; assert(not state().elite_combat)
units.target.threat = 2; units.target.classification = secret; assert(not state().elite_combat)
units.target.classification = "rare"; assert(not state().elite_combat, "Non-elite rare excluded")
units.target.classification = "rareelite"; assert(state().elite_combat)
units.target.dead = true; assert(not state().elite_combat)
units.target.dead = false; units.target.hostile = false; assert(not state().elite_combat)
units.nameplate40 = { hostile = true, classification = "worldboss", threat = 3 }
assert(state().elite_combat)
units.player.combat = false; assert(not state().elite_combat)
units.player.combat = secret; assert(not state().elite_combat)

LOOT_ITEM = "%s receives loot: %s."
LOOT_ITEM_MULTIPLE = "%s receives loot: %sx%d."
LOOT_ITEM_PUSH = "%s receives item: %s."
LOOT_ITEM_PUSH_MULTIPLE = "%s receives item: %sx%d."
LOOT_ROLL_WON = "%s won: %s"
LOOT_ROLL_YOU_WON = "You won: %s"
LOOT_ROLL_WON_NO_SPAM_NEED = "%1$s won: %3$s (Need - %2$d)"
LOOT_ROLL_YOU_WON_NO_SPAM_DE = "|HlootHistory:%d|h[Loot]|h: You (Disenchant - %d) Won: %s"
local function loot(message, name, guid)
    now = now + 1
    driver.scripts.OnEvent(driver, "CHAT_MSG_LOOT", message, name, nil, nil, nil, nil, nil, nil, nil, nil, nil, guid)
end
local item = "|cffabcdef|Hitem:123:0|h[Sword (Test)]|h|r"
loot("Friend receives loot: " .. item .. ".", "", nil)
assert(ns.runtime.moments.chat_party_loot == now, "Empty sender uses localized receiver")
assert(ns:ConditionIsMet("chat_party_loot", "chat", { duration = 3 }, false, now + 2))
assert(not ns:ConditionIsMet("chat_party_loot", "chat", { duration = 3 }, false, now + 4))
loot("Friend receives item: " .. item .. "x2.", "", "friend")
assert(ns.runtime.moments.chat_party_loot == now)
local last = ns.runtime.moments.chat_party_loot
loot("Self receives loot: " .. item .. ".", "Self", "self")
loot("Stranger receives loot: " .. item .. ".", "Stranger", "stranger")
loot("Friend receives loot: " .. item .. ".", "Friend", "stranger")
loot("Friend receives loot: " .. item .. ".", secret, nil)
loot("Friend receives loot: " .. item .. ".", "Friend", secret)
loot(secret, nil, nil)
assert(ns.runtime.moments.chat_party_loot == last, "Self/stranger/secret must not reveal party loot")
raid = true; loot("Friend receives loot: " .. item .. ".", "Friend", "friend")
assert(ns.runtime.moments.chat_party_loot == last); raid = false
units.party1.realm = "Other Realm"
loot("Friend receives loot: " .. item .. ".", "Friend", nil)
assert(ns.runtime.moments.chat_party_loot == last, "Cross-realm short names do not establish identity")
loot("Friend-OtherRealm receives loot: " .. item .. ".", "", nil)
assert(ns.runtime.moments.chat_party_loot == now)
units.party1.realm = nil
LOOT_ITEM = "%2$s a ete recu par %1$s (butin)."
loot(item .. " a ete recu par Friend (butin).", "", nil)
assert(ns.runtime.moments.chat_party_loot == now, "Positional localized receiver")
loot("Friend won: " .. item, nil, nil)
assert(ns.runtime.moments.chat_loot_winner == now)
loot("You won: " .. item, nil, nil)
assert(ns.runtime.moments.chat_loot_winner == now)
loot("Friend won: " .. item .. " (Need - 95)", nil, nil)
assert(ns.runtime.moments.chat_loot_winner == now)
loot("|HlootHistory:1|h[Loot]|h: You (Disenchant - 76) Won: " .. item, nil, nil)
assert(ns.runtime.moments.chat_loot_winner == now)
last = ns.runtime.moments.chat_loot_winner
loot("Friend selected Need for: " .. item, nil, nil)
loot("All passed on: " .. item, nil, nil)
assert(ns.runtime.moments.chat_loot_winner == last)
assert(ns:ConditionIsMet("chat_loot_winner", "chat", {}, true, last + 9))
assert(not ns:ConditionIsMet("chat_loot_winner", "chat", {}, true, last + 11))
assert(driver.events.CHAT_MSG_LOOT and wakes > 0)
-- Campfire sitting follows only a learned timer aura; learning needs /fg campfire.
local playerAuras, printed = {}, {}
print = function(text) printed[#printed + 1] = tostring(text) end
C_UnitAuras = {
    GetPlayerAuraBySpellID = function(id)
        for _, aura in ipairs(playerAuras) do if aura.spellId == id then return aura end end
    end,
    GetAuraDataByIndex = function(_, index, filter)
        local seen = 0
        for _, aura in ipairs(playerAuras) do
            if (aura.harmful and "HARMFUL" or "HELPFUL") == filter then
                seen = seen + 1
                if seen == index then return aura end
            end
        end
    end,
}
FrameGambitDB = {}
local campNeed = { campfire_sitting = true }
local function sitting() local c = {}; ns:BuildExtraConditionContext(campNeed, c); return c.campfire_sitting end
assert(sitting() == false, "No timer aura is not sitting")
playerAuras = { { spellId = 1229739, name = "Welcoming Campfire", duration = 60, expirationTime = now + 40 } }
assert(sitting() == true, "Welcoming Campfire is built in")
playerAuras = {}
ns:HandleCampfireCommand("")
assert(printed[#printed]:find("No auras"), "Empty aura list explains how to learn")
playerAuras = {
    { spellId = 1, name = "Power Word: Fortitude", duration = 1800, expirationTime = now + 1700 },
    { spellId = 1229451, name = "Boosted Rest", duration = 3600, expirationTime = now + 3000, harmful = true },
    { spellId = 777, name = "Campfire Timer", duration = 60, expirationTime = now + 42 },
}
ns:HandleCampfireCommand("")
assert(FrameGambitDB.campfireAuras[777] == "Campfire Timer", "Single short aura is learned")
assert(sitting() == true)
table.remove(playerAuras, 3); assert(sitting() == false, "Timer gone: standing or buffed")
playerAuras[3] = { spellId = 777, name = secret, duration = 60, expirationTime = now + 30 }
assert(sitting() == true, "Learned IDs do not need a readable name")
C_UnitAuras.GetPlayerAuraBySpellID = function() return secret end
assert(sitting() == false, "Secret aura data is not sitting")
ns:HandleCampfireCommand("clear"); assert(FrameGambitDB.campfireAuras == nil)
playerAuras = {
    { spellId = 5, name = "Food", duration = 30, expirationTime = now + 20 },
    { spellId = 6, name = "Cozy Fire", duration = 60, expirationTime = now + 50 },
}
ns:HandleCampfireCommand("")
assert(FrameGambitDB.campfireAuras == nil, "Ambiguous short auras are not guessed")
ns:HandleCampfireCommand("9"); assert(FrameGambitDB.campfireAuras == nil)
ns:HandleCampfireCommand("2"); assert(FrameGambitDB.campfireAuras[6] == "Cozy Fire", "Numbered pick")
playerAuras = { { spellId = 8, name = "Warm Glow", duration = 0, expirationTime = 0 } }
FrameGambitDB.campfireAuras = nil
ns:HandleCampfireCommand(""); assert(FrameGambitDB.campfireAuras == nil, "Untimed aura needs a pick")
ns:HandleCampfireCommand("1"); assert(FrameGambitDB.campfireAuras[8])
print = _G.__print

-- Eating or drinking: one condition for Food, Drink and their combined buffs.
local mealNeed = { eating_drinking = true }
local function eating() local c = {}; ns:BuildExtraConditionContext(mealNeed, c); return c.eating_drinking end
playerAuras = { { spellId = 1, name = "Power Word: Fortitude" } }
assert(eating() == false, "Other buffs are not a meal")
playerAuras[2] = { spellId = 1131, name = "Food" }; assert(eating() == true, "Food")
playerAuras[2] = { spellId = 1135, name = "Drink" }; assert(eating() == true, "Drink")
playerAuras[2] = { spellId = 9, name = "Food & Drink" }; assert(eating() == true, "Food & Drink")
playerAuras[2] = { spellId = 9, name = "Well Fed" }; assert(eating() == false, "Well Fed is after eating")
playerAuras[2] = { spellId = 9, name = secret }; assert(eating() == false, "Secret name is not a meal")
playerAuras[2] = { spellId = 9, name = "Drink", harmful = true }; assert(eating() == false, "Only helpful auras")

-- Fishing pole: main-hand item is Weapon (2) / Fishing Pole (20).
local mainHand, items = nil, { [6256] = { 2, 20 }, [25] = { 2, 7 } }
GetInventoryItemID = function(_, slot) return slot == 16 and mainHand or nil end
C_Item = { GetItemInfoInstant = function(id)
    local info = items[id]; if info then return id, nil, nil, nil, nil, info[1], info[2] end
end }
local poleNeed = { fishing_pole = true }
local function pole() local c = {}; ns:BuildExtraConditionContext(poleNeed, c); return c.fishing_pole end
assert(pole() == false, "Empty main hand")
mainHand = 6256; assert(pole() == true, "Fishing Pole")
mainHand = 25; assert(pole() == false, "Sword")
mainHand = secret; assert(pole() == nil, "Secret item is unknown")
local wakesBefore = wakes
mainHand = 6256; driver.scripts.OnEvent(driver, "PLAYER_EQUIPMENT_CHANGED", 16, true)
assert(wakes == wakesBefore + 1, "Main-hand swap wakes")
driver.scripts.OnEvent(driver, "PLAYER_EQUIPMENT_CHANGED", 1, true)
assert(wakes == wakesBefore + 1, "Other slots do not wake")

-- Out of combat the city and meal answers are kept until a zone, aura,
-- loading or combat event; in combat they are read every tick.
local function fire(event, ...) driver.scripts.OnEvent(driver, event, ...) end
for _, event in ipairs({ "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
    "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "UNIT_AURA" }) do
    assert(driver.events[event], event .. " registered")
end
local combat = false
InCombatLockdown = function() return combat end
local cityNeed = { major_city = true }
local function city() local c = {}; ns:BuildExtraConditionContext(cityNeed, c); return c.major_city end
local mapReads, getBest = 0, C_Map.GetBestMapForUnit
C_Map.GetBestMapForUnit = function(...) mapReads = mapReads + 1; return getBest(...) end
instance = false; mapID = 84; fire("ZONE_CHANGED_NEW_AREA")
assert(city() == true and city() == true and mapReads == 1, "City kept between ticks")
mapID = 12
assert(city() == true, "Kept until the zone event")
for _, event in ipairs({ "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "PLAYER_ENTERING_WORLD" }) do
    mapID = (mapID == 84) and 12 or 84
    fire(event)
    assert(city() == (mapID == 84), event .. " clears the city")
end
mapID = nil; fire("ZONE_CHANGED")
assert(city() == nil); mapID = 84
assert(city() == true, "Unknown is never kept")
combat = true; fire("PLAYER_REGEN_DISABLED")
mapReads = 0; city(); city(); assert(mapReads == 2, "Combat reads every tick")
mapID = 12; assert(city() == false); mapID = 84; assert(city() == true)
combat = false; fire("PLAYER_REGEN_ENABLED")
mapReads = 0; city(); city(); assert(mapReads == 1, "Kept again after combat")
C_Map.GetBestMapForUnit = getBest

local auraReads, byIndex = 0, C_UnitAuras.GetAuraDataByIndex
C_UnitAuras.GetAuraDataByIndex = function(...) auraReads = auraReads + 1; return byIndex(...) end
playerAuras = { { spellId = 1, name = "Power Word: Fortitude" } }
fire("UNIT_AURA", "player")
assert(eating() == false and eating() == false and auraReads == 2, "Meal kept between ticks")
playerAuras[2] = { spellId = 1131, name = "Food" }
assert(eating() == false, "Kept until the aura event")
fire("UNIT_AURA", "player"); assert(eating() == true, "Aura event clears the meal")
playerAuras[2] = nil; fire("PLAYER_ENTERING_WORLD"); assert(eating() == false, "Loading clears the meal")
playerAuras[2] = { spellId = 9, name = secret }; fire("UNIT_AURA", "player")
auraReads = 0; eating(); eating(); assert(auraReads == 6, "Unreadable names are read again")
playerAuras[2] = { spellId = 1131, name = "Drink" }; assert(eating() == true)
playerAuras[2] = nil; fire("UNIT_AURA", "player")
combat = true; fire("PLAYER_REGEN_DISABLED")
auraReads = 0; eating(); eating(); assert(auraReads == 4, "Combat reads every tick")
playerAuras[2] = { spellId = 1131, name = "Food" }; assert(eating() == true)
combat = false; fire("PLAYER_REGEN_ENABLED"); playerAuras[2] = nil
C_UnitAuras.GetAuraDataByIndex = byIndex
InCombatLockdown = nil

-- The module uses the same shared evaluator and profile wire format as Core.
ns.IsCinematicActive = function() return false end
ns.ResolveTarget = function() return {} end
local reactions = {}
for index, id in ipairs({ "major_city", "party_combat", "elite_combat", "chat_party_loot", "chat_loot_winner", "campfire_sitting", "eating_drinking", "fishing_pole" }) do
    reactions[index] = { id = index, condition = id, opacity = 1 }
end
FrameGambitDB = { profile = "Default", profiles = { Default = { targets = {
    chat = { enabled = true, reactions = reactions },
} } } }
ns:GetTargetSettings("chat")
ns:BuildStateContext()
assert(ns:ConditionIsMet("major_city", "chat", reactions[1]), "shared evaluator calls module")
local parsed = assert(ns:ParseProfileImport(assert(ns:ExportProfile("Default"))))
for index, reaction in ipairs(reactions) do
    assert(parsed.targets.chat.reactions[index].condition == reaction.condition)
end

-- Fishing: a channel named like the localized Fishing spell counts; the name
-- is read until readable, then kept.
local chatReactions = ns:GetTargetSettings("chat").reactions
chatReactions[#chatReactions + 1] = { id = 99, condition = "fishing", opacity = 1 }
local channel, spellName, nameReads = nil, nil, 0
UnitChannelInfo = function() if channel then return channel, nil, nil, nil, nil, nil, nil, 123 end end
C_Spell = { GetSpellName = function(id) nameReads = nameReads + 1; assert(id == 7620); return spellName end }
local function fishing() ns:BuildStateContext(); return ns.runtime.context.fishing end
channel = "Angeln"
assert(fishing() == false, "No readable spell name")
spellName = secret; assert(fishing() == false, "Secret spell name")
spellName = "Angeln"; assert(fishing() == true, "Localized name matches")
channel = "Fireball"; assert(fishing() == false)
local reads = nameReads
channel = "Angeln"; assert(fishing() == true); assert(nameReads == reads, "Name kept once readable")
UnitChannelInfo = nil
print("PASS: party combat/loot identity, localized roll winners, city maps, engaged elites, secret values, moment expiry, campfire timer learning")
