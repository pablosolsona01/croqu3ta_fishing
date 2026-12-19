-- The fishing loop: cast, wait, strike, reel, catch card. Runs only while the player holds a rod.
Fishing = { active = false }

local KEY_ACTION = 22 -- INPUT_JUMP (Space): cast, strike, reel
local KEY_CANCEL = 73 -- INPUT_VEH_DUCK (X): reel in and stop
local KEY_CONTINUE = 38 -- INPUT_PICKUP (E): close the catch card

local ANIM_DICT, ANIM_NAME = 'amb@world_human_stand_fishing@idle_a', 'idle_c'
local ROD_MODEL = `prop_fishing_rod_01`

local rodItem, rodProp
local castRes = nil -- server answer of the cast in progress

-- Open water at a point: (true, surface height) or (false).
-- GTA keeps water planes under parts of the coast, so a hit alone is not enough: a downward ray
-- from above the point must reach the surface without touching ground or a structure first.
function Fishing.waterAt(point, standZ)
    standZ = standZ or point.z
    local top = standZ + 5.0
    local waterZ
    local hit, pos = TestProbeAgainstWater(point.x, point.y, top, point.x, point.y, top - 50.0)
    if hit and pos then
        waterZ = pos.z
    else
        local found, height = GetWaterHeight(point.x, point.y, top)
        if found then waterZ = height end
    end
    if not waterZ or waterZ > top or waterZ < standZ - Config.MaxHeightAboveWater then return false end
    local ray = StartExpensiveSynchronousShapeTestLosProbe(point.x, point.y, top, point.x, point.y, waterZ - 0.3, 1 | 16, cache.ped, 7)
    local _, rayHit, endPos = GetShapeTestResult(ray)
    if (rayHit == 1 or rayHit == true) and endPos and endPos.z > waterZ + 0.15 then return false end
    return true, waterZ
end

local function hints(list)
    SendNUIMessage({ action = 'hints', hints = list })
end

local function hud(data)
    data.action = 'hud'
    SendNUIMessage(data)
end

local function blockControls()
    DisableControlAction(0, KEY_ACTION, true)
    DisableControlAction(0, KEY_CANCEL, true)
    DisableControlAction(0, 24, true)  -- attack
    DisableControlAction(0, 25, true)  -- aim
    DisableControlAction(0, 37, true)  -- weapon wheel
    DisableControlAction(0, 140, true) -- melee
    DisableControlAction(0, 141, true)
    DisableControlAction(0, 142, true)
    DisableControlAction(0, 30, true)  -- move
    DisableControlAction(0, 31, true)
    DisableControlAction(0, 21, true)  -- sprint
end

local function pressed(key) return IsDisabledControlJustPressed(0, key) end
local function held(key) return IsDisabledControlPressed(0, key) end
local function released(key) return IsDisabledControlJustReleased(0, key) end

-- Returns false when the player can no longer fish (dead, in water, in a vehicle, ragdoll).
local function canContinue()
    local ped = cache.ped
    return not IsEntityDead(ped) and not IsPedSwimming(ped) and not IsPedInAnyVehicle(ped, true) and not IsPedRagdoll(ped)
end

local function equip()
    lib.requestAnimDict(ANIM_DICT, 5000)
    lib.requestModel(ROD_MODEL, 5000)
    local ped = cache.ped
    local pos = GetEntityCoords(ped)
    rodProp = CreateObject(ROD_MODEL, pos.x, pos.y, pos.z, true, true, false)
    SetModelAsNoLongerNeeded(ROD_MODEL)
    AttachEntityToEntity(rodProp, ped, GetPedBoneIndex(ped, 18905), 0.1, 0.05, 0.0, 80.0, 120.0, 160.0, true, true, false, true, 1, true)
    TaskPlayAnim(ped, ANIM_DICT, ANIM_NAME, 8.0, -8.0, -1, 1, 0, false, false, false)
end

local function unequip()
    if rodProp and DoesEntityExist(rodProp) then
        DetachEntity(rodProp, true, true)
        DeleteEntity(rodProp)
    end
    rodProp = nil
    ClearPedTasks(cache.ped)
    RemoveAnimDict(ANIM_DICT)
end

local function call(name, ...)
    return lib.callback.await(RES .. ':' .. name, false, ...)
end

-- ---------------------------------------------------------------- phases. Each returns 'next', 'retry' or 'stop'.

-- Hold Space: the power swings 0 -> 1 -> 0 until released.
local function castPhase()
    hints({ { key = 'SPACE', label = L('hint_cast') }, { key = 'X', label = L('hint_cancel') } })
    hud({ mode = 'cast', power = 0 })
    local power, charging, startAt = 0, false, 0
    while true do
        Wait(0)
        blockControls()
        if not canContinue() or pressed(KEY_CANCEL) then return 'stop' end
        if pressed(KEY_ACTION) then charging, startAt = true, GetGameTimer() end
        if charging then
            local t = ((GetGameTimer() - startAt) / 1100.0) % 2.0
            power = t <= 1.0 and t or 2.0 - t
            hud({ mode = 'cast', power = power, held = true })
            if released(KEY_ACTION) then break end
        end
    end

    local ped = cache.ped
    local dist = Config.Cast.minDistance + (Config.Cast.maxDistance - Config.Cast.minDistance) * power
    local target = GetEntityCoords(ped) + GetEntityForwardVector(ped) * dist
    local water, waterZ = Fishing.waterAt(target)
    if not water then
        Notify(L('err_no_water'), 'error')
        return 'retry'
    end
    local res = call('cast', {
        rod = rodItem,
        target = { x = target.x, y = target.y, z = waterZ },
        waterZ = waterZ,
        hour = GetClockHours(),
        raining = GetRainLevel() > 0.1,
    })
    if not res or not res.ok then
        Notify(res and res.message or L('err_invalid'), 'error')
        return 'stop'
    end
    castRes = res
    return 'next'
end

-- Wait for the bite, then strike within the reaction time.
local function waitPhase()
    hints({ { key = 'X', label = L('hint_cancel') } })
    hud({ mode = 'wait' })
    local biteAt = GetGameTimer() + castRes.biteIn
    while GetGameTimer() < biteAt do
        Wait(0)
        blockControls()
        if not canContinue() or pressed(KEY_CANCEL) then call('lose'); return 'stop' end
    end

    hints({ { key = 'SPACE', label = L('hint_strike') } })
    hud({ mode = 'bite', reaction = Config.Cast.reactionTime })
    PlaySoundFrontend(-1, 'Beep_Red', 'DLC_HEIST_HACKING_SNAKE_SOUNDS', true)
    ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.08)
    local deadline = GetGameTimer() + Config.Cast.reactionTime
    while GetGameTimer() < deadline do
        Wait(0)
        blockControls()
        if not canContinue() or pressed(KEY_CANCEL) then call('lose'); return 'stop' end
        if pressed(KEY_ACTION) then
            local res = call('strike')
            if res and res.ok then return 'next' end
            Notify(res and res.message or L('fish_escaped'), 'error')
            return 'retry'
        end
    end
    call('lose')
    Notify(L('too_late'), 'error')
    return 'retry'
end

-- Tension minigame. Holding Space raises tension, releasing lowers it, the fish pulls in bursts.
-- Progress fills while the tension sits inside the safe zone; too long in the red snaps the line.
local DANGER = 0.88

local function reelPhase()
    hints({ { key = 'SPACE', label = L('hint_reel') }, { key = 'X', label = L('hint_cancel') } })
    local d = castRes.difficulty
    local zoneSize = d.zone
    local drift = (castRes.rarity == 'rare' or castRes.rarity == 'epic' or castRes.rarity == 'legendary') and 0.12 * d.pull or 0.0
    local centerMin, centerMax = zoneSize / 2 + 0.05, DANGER - 0.03 - zoneSize / 2
    local fillTime = 3.5 + d.pull * 3.5
    local t, progress, red = 0.35, 0.2, 0
    local burst, burstUntil = 0.0, 0
    local last = GetGameTimer()
    local started = last
    while true do
        Wait(0)
        blockControls()
        if not canContinue() or pressed(KEY_CANCEL) then call('lose'); return 'stop' end
        local now = GetGameTimer()
        local dt = math.min(0.05, (now - last) / 1000.0)
        last = now

        if now > burstUntil then
            burst = math.random() < 0.45 and (0.25 + math.random() * 0.75) * d.pull or 0.0
            burstUntil = now + math.random(400, 1200)
        end
        local center = (centerMin + centerMax) / 2 + math.sin((now - started) / 900.0) * drift
        center = math.max(centerMin, math.min(centerMax, center))
        local low, high = center - zoneSize / 2, center + zoneSize / 2

        local reeling = held(KEY_ACTION)
        -- Releasing always beats the strongest pull (max burst 1.25 * 0.55 = 0.69 < 0.85), so the line can always come down.
        t = t + ((reeling and 0.8 or -0.85) + burst * 0.55) * dt
        t = math.max(0.0, math.min(1.0, t))

        if t >= low and t <= high then
            progress = progress + dt / fillTime
        else
            progress = progress - dt / 12.0
        end
        if t >= DANGER then red = red + dt * 1000 else red = math.max(0, red - dt * 500) end

        hud({ mode = 'reel', held = reeling, t = t, progress = progress, low = low, high = high, danger = DANGER, red = red / d.snap, rarity = castRes.rarity })

        if red >= d.snap then
            call('lose')
            PlaySoundFrontend(-1, 'Hack_Failed', 'DLC_HEIST_BIOLAB_PREP_HACKING_SOUNDS', true)
            Notify(L('line_snapped'), 'error')
            return 'retry'
        end
        if progress <= 0 then
            call('lose')
            Notify(L('fish_escaped'), 'error')
            return 'retry'
        end
        if progress >= 1 then return 'next' end
    end
end

-- Catch card. Epic and legendary fish get a short slow motion.
local function catchPhase()
    hud({ mode = nil })
    local res = call('catch')
    if not res or not res.ok then
        Notify(res and res.message or L('err_invalid'), 'error')
        return 'retry'
    end
    local f = FishById[res.fish.id]
    res.name = FishLabel(f)
    res.zone = castRes.zone
    SendNUIMessage({ action = 'catch', catch = res })
    PlaySoundFrontend(-1, 'PICK_UP', 'HUD_FRONTEND_DEFAULT_SOUNDSET', true)
    local slow = res.fish.rarity == 'epic' or res.fish.rarity == 'legendary'
    if slow then SetTimeScale(0.35) end
    hints({ { key = 'E', label = L('hint_keep') } })
    local slowUntil = GetGameTimer() + 1400
    local closeAt = GetGameTimer() + 9000
    while GetGameTimer() < closeAt do
        Wait(0)
        blockControls()
        if slow and GetGameTimer() > slowUntil then SetTimeScale(1.0); slow = false end
        if IsControlJustPressed(0, KEY_CONTINUE) or pressed(KEY_CANCEL) then break end
    end
    if slow then SetTimeScale(1.0) end
    SendNUIMessage({ action = 'hideCatch' })
    return 'next'
end

-- ---------------------------------------------------------------- entry point

local function stop()
    Fishing.active = false
    castRes = nil
    SetTimeScale(1.0)
    hud({ mode = nil })
    hints(nil)
    SendNUIMessage({ action = 'hideCatch' })
    unequip()
end

function Fishing.start(item)
    if Fishing.active then return end
    if Nui.focused then return end
    if IsPedInAnyVehicle(cache.ped, true) then return Notify(L('err_in_vehicle'), 'error') end
    if IsPedSwimming(cache.ped) then return Notify(L('err_no_water'), 'error') end
    Fishing.active, rodItem = true, item
    equip()
    CreateThread(function()
        SendNUIMessage({ action = 'locale', locale = LocaleTable() })
        while Fishing.active do
            local r = castPhase()
            if r == 'next' then r = waitPhase() end
            if r == 'next' then r = reelPhase() end
            if r == 'next' then r = catchPhase() end
            castRes = nil
            if r == 'stop' then break end
            if not IsEntityPlayingAnim(cache.ped, ANIM_DICT, ANIM_NAME, 3) then
                TaskPlayAnim(cache.ped, ANIM_DICT, ANIM_NAME, 8.0, -8.0, -1, 1, 0, false, false, false)
            end
        end
        stop()
    end)
end

RegisterNetEvent(RES .. ':useRod', function(item)
    if Fishing.active then return end
    Fishing.start(item)
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then return end
    if Fishing.active then SetTimeScale(1.0); unequip() end
end)
