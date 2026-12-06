-- Per-character profile choice: resolution, This character / All characters,
-- logout puts the account pointer back, deleted profiles fall back, and a
-- character without a choice is untouched.
local root = arg and arg[1] or "Interface/AddOns/FrameGambit"
unpack = unpack or table.unpack
GetTime = function() return 0 end
InCombatLockdown = function() return false end
SlashCmdList = {}
C_Timer = { After = function() end }
local driver
CreateFrame = function()
    driver = { RegisterEvent = function() end, RegisterUnitEvent = function() end,
        GetScript = function() end, SetScript = function(self, name, callback) self[name] = callback end }
    return driver
end
local player = { guid = "Player-1-A", name = "Mime", last = "Noir" }
UnitGUID = function(unit) return unit == "player" and player.guid or nil end
UnitFullName = function() return player.name, player.last end

local ns = {}
assert(loadfile(root .. "/Core.lua"))("FrameGambit", ns)
for _, name in ipairs({ "Wake", "RefreshOptions", "EnsureConnectedHoverRules" }) do ns[name] = function() end end

local function empty() return { targets = {}, groups = {}, links = {}, visibilityLinks = {} } end
local function fresh()
    ns.runtime.characterSession = nil
    FrameGambitDB = { profile = "Default", cinematic = { profileName = "Cinematic Mode" },
        inputModeProfiles = { enabled = true, gamepad = "Pad" },
        profiles = { Default = empty(), Pad = empty(), Raid = empty(), ["Cinematic Mode"] = { cinematicSystem = true, targets = {} } } }
    return FrameGambitDB
end
local function login(guid) player.guid = guid; return ns:BeginCharacterProfile() end
local function logout() ns:EndCharacterProfile() end

-- Resolution (pure)
local db = { profile = "Raid", profiles = { Default = {}, Raid = {}, Mime = {} }, characterProfiles = { A = "Mime", B = "Gone" } }
assert(ns.ResolveProfileName(db, "A") == "Mime" and select(2, ns.ResolveProfileName(db, "A")) == true, "own choice")
assert(ns.ResolveProfileName(db, "B") == "Raid" and select(2, ns.ResolveProfileName(db, "B")) == false, "deleted choice: account")
assert(ns.ResolveProfileName(db, "C") == "Raid", "no choice: account")
assert(ns.ResolveProfileName(db, nil) == "Raid", "no GUID: account")

-- A character without a choice: nothing changes, nothing is written
db = fresh()
assert(login("Player-1-A") == false and db.profile == "Default")
assert(db.characterProfiles == nil and db.characters == nil, "no tables for a character without a choice")
assert(ns:SelectProfile("Raid"), "default pick")
assert(db.profile == "Raid" and db.characterProfiles == nil, "default pick moves the account pointer, as before")
logout()
assert(db.profile == "Raid" and db.characterProfiles == nil and db.inputModeProfiles.gamepad == "Pad")

-- This character: own choice; logout restores the account pointer
db = fresh()
login("Player-1-A")
assert(ns:SelectProfile("Raid", nil, "character"))
assert(db.profile == "Raid" and ns:HasOwnProfile() and ns:GetAccountProfileName() == "Default")
assert(db.characterProfiles["Player-1-A"] == "Raid" and db.characters["Player-1-A"].name == "Mime")
assert(db.inputModeProfiles.enabled == false and db.inputModeProfiles.gamepad == nil, "own input settings")
assert(ns:GetProfileUsers("Raid")[1] == "Mime" and #ns:GetProfileUsers("Default") == 0)
-- A later plain pick stays this character's
assert(ns:SelectProfile("Pad"))
assert(db.characterProfiles["Player-1-A"] == "Pad" and ns:GetAccountProfileName() == "Default")
db.inputModeProfiles.keyboard = "Raid"
db.cinematic.returnProfile = "Pad"
logout()
assert(db.profile == "Default", "account pointer back on logout")
assert(db.inputModeProfiles.gamepad == "Pad" and db.inputModeProfiles.keyboard == nil, "account input settings back")
assert(db.cinematic.returnProfile == nil, "account Cinematic return back")
assert(db.characters["Player-1-A"].inputModeProfiles.keyboard == "Raid" and db.characters["Player-1-A"].returnProfile == "Pad")
-- Another character follows the account
assert(login("Player-1-B") == false and db.profile == "Default")
logout()
-- The first one starts on its own again
assert(login("Player-1-A") == true and db.profile == "Pad" and db.cinematic.returnProfile == "Pad")
assert(db.inputModeProfiles.keyboard == "Raid")
-- All characters: the pick becomes the account pointer; the character follows it
assert(ns:SelectProfile("Raid", nil, "all"))
assert(db.profile == "Raid" and not ns:HasOwnProfile() and db.characterProfiles["Player-1-A"] == nil)
assert(db.inputModeProfiles.gamepad == "Pad", "account input settings in use again")
logout()
assert(db.profile == "Raid")
-- All characters on a character without a choice: as a plain pick
assert(login("Player-1-A") == false and ns:SelectProfile("Pad", nil, "all") and db.profile == "Pad")
logout()

-- Delete: the character's own profile falls back to the account pointer
db = fresh()
login("Player-1-A")
assert(ns:SelectProfile("Raid", nil, "character"))
db.characterProfiles["Player-1-B"] = "Raid"
db.characters["Player-1-B"] = { name = "Bob", returnProfile = "Raid", inputModeProfiles = { gamepad = "Raid" } }
assert(ns:DeleteProfile("Raid"))
assert(db.profile == "Default" and not ns:HasOwnProfile() and db.characterProfiles["Player-1-A"] == nil)
assert(db.characterProfiles["Player-1-B"] == nil, "other characters' choice dropped")
assert(db.characters["Player-1-B"].returnProfile == "Default" and db.characters["Player-1-B"].inputModeProfiles.gamepad == nil)
assert(db.inputModeProfiles.gamepad == "Pad")
-- Deleting the account pointer while on its own: the account goes to Default
db = fresh()
db.profile = "Pad"
login("Player-1-A")
assert(ns:SelectProfile("Raid", nil, "character"))
assert(ns:DeleteProfile("Pad"))
assert(db.profile == "Raid" and ns:GetAccountProfileName() == "Default")
assert(ns:GetAccountProfileName() == "Default")
logout()
assert(db.profile == "Default" and db.inputModeProfiles.gamepad == nil, "account input pick of a deleted profile dropped")
-- A stale choice (profile gone since) falls back at login
db = fresh()
db.characterProfiles = { ["Player-1-A"] = "Gone" }
assert(login("Player-1-A") == false and db.profile == "Default" and db.characterProfiles["Player-1-A"] == nil)
logout()

-- Make my own: named after the character, then "Name Last", then numbered
db = fresh()
login("Player-1-A")
local ok, name = ns:MakeOwnProfile()
assert(ok and name == "Mime" and db.profile == "Mime" and db.profiles.Mime ~= db.profiles.Default)
assert(db.characterProfiles["Player-1-A"] == "Mime" and ns:GetAccountProfileName() == "Default")
ok, name = ns:MakeOwnProfile()
assert(ok and name == "Mime" and db.profiles["Mime Noir"] == nil, "already its own: no copy")
logout()
assert(db.profile == "Default")
player.guid = "Player-1-C"
login("Player-1-C")
ok, name = ns:MakeOwnProfile()
assert(ok and name == "Mime Noir" and db.profile == "Mime Noir", "first name taken: Name Last")
logout()
login("Player-1-D")
ok, name = ns:MakeOwnProfile()
assert(ok and name == "Mime 2", "both taken: numbered")
logout()
player.name = "Mimé"
login("Player-1-E")
ok, name = ns:MakeOwnProfile()
assert(ok and name == "Mimé", "accented name")
logout()
player.name = "Mime"

-- Login through the event driver
for _, method in ipairs({ "MigrateDatabase", "MigrateLegacyCinematicBinding", "EnsureCinematicProfile",
    "RefreshInputModeProfile", "PrimeProfileTargets", "EnsureShowcaseProfile" }) do ns[method] = function() end end
ns.runtime.characterSession = nil
db = fresh()
db.characterProfiles = { ["Player-1-A"] = "Raid" }
player.guid = "Player-1-A"
driver.OnEvent(driver, "PLAYER_LOGIN")
db = FrameGambitDB
assert(db.profile == "Raid" and ns:GetAccountProfileName() == "Default", "login starts on its own choice")
driver.OnEvent(driver, "PLAYER_LOGOUT")
assert(db.profile == "Default" and db.characterProfiles["Player-1-A"] == "Raid", "logout saves the account pointer")
print("CharacterProfiles: ok")
