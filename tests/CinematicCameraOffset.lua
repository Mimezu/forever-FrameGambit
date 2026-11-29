-- Run from the addon folder: lua tests/CinematicCameraOffset.lua .
-- The cinematic camera offset: its size (a share of the usual curve) and its side.
local root = arg and arg[1] or "."
local checks, failures = 0, 0
local function eq(a, b, label)
    checks = checks + 1
    if a ~= b then failures = failures + 1; print("FAIL: " .. label .. " (got " .. tostring(a) .. ", want " .. tostring(b) .. ")") end
end
local cvars = { cameraFov = 90, test_cameraOverShoulder = 0, CameraKeepCharacterCentered = 1, CameraReduceUnexpectedMovement = 1 }
C_CVar = { GetCVar = function(k) return cvars[k] end, SetCVar = function(k, v) cvars[k] = v; return true end }
C_Timer = { After = function(_, fn) fn() end, NewTicker = function() return { Cancel = function() end } end }
CreateFrame = function()
    local f = {}
    function f:RegisterEvent() end
    f.RegisterUnitEvent = f.RegisterEvent
    function f:SetScript() end
    return f
end
GetCameraZoom = function() return 10 end
CameraZoomIn = function() end
FrameGambitDB = { cinematic = { cameraOffsetDefault = true } }
local ns = { IsCinematicActive = function() return true end }
assert(loadfile(root .. "/CinematicCamera.lua"))("FrameGambit", ns)

local curve = { 0.361, -0.1654 }
local usual = 10 * curve[1] + curve[2]
eq(ns.CinematicShoulder(10, curve, 1, "left"), usual, "left, 100%: the usual curve")
eq(ns.CinematicShoulder(10, curve, 0.5, "left"), usual * 0.5, "half as far")
eq(ns.CinematicShoulder(10, curve, 1, "right"), -usual, "right: the other side")
eq(ns.CinematicShoulder(30, curve, 2, "left"), 5.5, "never past the game's limit")
eq(ns.CinematicShoulder(30, curve, 2, "right"), -5.5, "nor on the right")
eq(ns.CinematicShoulder(0.1, curve, 1, "left"), 0, "close in: centred")

local fov, onEntry, scale, side = ns:GetCinematicCameraSettings()
eq(scale, 1, "default size 100%")
eq(side, "left", "default side left")
ns:SetCinematicCameraOffsetShape(0.73, "right")
fov, onEntry, scale, side = ns:GetCinematicCameraSettings()
eq(scale, 0.75, "the size on its 5% steps")
eq(side, "right", "the side kept")
ns:SetCinematicCameraOffsetShape(9, nil)
fov, onEntry, scale = ns:GetCinematicCameraSettings()
eq(scale, 2, "at most 200%")

-- live: entering with the offset on, then the side flipped
ns:SetCinematicCameraOffsetShape(1, "left")
ns:AcquireCinematicCamera()
eq(cvars.test_cameraOverShoulder, usual, "on entry: left")
ns:SetCinematicCameraOffsetShape(nil, "right")
eq(cvars.test_cameraOverShoulder, -usual, "flipped live: right")
ns:SetCinematicCameraOffsetShape(0.5, nil)
eq(cvars.test_cameraOverShoulder, -usual * 0.5, "resized live")
ns:ReleaseCinematicCamera()
eq(cvars.test_cameraOverShoulder, 0, "released: as it was")

print(("CinematicCameraOffset: %d checks, %d failures"):format(checks, failures))
os.exit(failures == 0 and 0 or 1)
