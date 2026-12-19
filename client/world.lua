-- World side: shop and market NPCs, blips, interaction, debug overlay.
local peds, blips, points = {}, {}, {}
local textShown = nil

local function showText(key)
    if textShown == key then return end
    textShown = key
    lib.showTextUI(L(key))
end

local function hideText(key)
    if textShown and (not key or textShown == key) then
        textShown = nil
        lib.hideTextUI()
    end
end

local function spawnPed(model, c)
    lib.requestModel(model, 5000)
    local ped = CreatePed(4, model, c.x, c.y, c.z - 1.0, c.w, false, true)
    SetModelAsNoLongerNeeded(model)
    SetEntityInvincible(ped, true)
    FreezeEntityPosition(ped, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    return ped
end

local function addBlip(c, blip, label)
    local b = AddBlipForCoord(c.x, c.y, c.z)
    SetBlipSprite(b, blip.sprite)
    SetBlipColour(b, blip.color or 0)
    SetBlipScale(b, blip.scale or 0.7)
    SetBlipAsShortRange(b, true)
    BeginTextCommandSetBlipName('STRING')
    AddTextComponentSubstringPlayerName(label)
    EndTextCommandSetBlipName(b)
    blips[#blips + 1] = b
end

local function addPlace(place, textKey, targetKey, icon, open)
    local c = place.coords
    if place.blip then addBlip(c, place.blip, place.label) end
    local ped = place.ped and spawnPed(place.ped, c)
    if ped then peds[#peds + 1] = ped end
    if ped and Target.available() then
        Target.addPed(ped, { label = L(targetKey), icon = icon, distance = Config.InteractDistance, onSelect = open })
        return
    end
    points[#points + 1] = lib.points.new({
        coords = c.xyz,
        distance = Config.InteractDistance,
        onExit = function() hideText(textKey) end,
        nearby = function()
            if cache.vehicle or Nui.focused or Fishing.active then return hideText(textKey) end
            showText(textKey)
            if IsControlJustReleased(0, 38) then hideText(); open() end
        end,
    })
end

CreateThread(function()
    for i, shop in ipairs(Config.Shops) do
        addPlace(shop, 'open_shop', 'target_shop', 'fa-solid fa-store', function() Nui.openShop(i) end)
    end
    for i, market in ipairs(Config.Markets) do
        addPlace(market, 'open_market', 'target_market', 'fa-solid fa-fish', function() Nui.openMarket(i) end)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then return end
    for _, p in ipairs(peds) do if DoesEntityExist(p) then DeletePed(p) end end
    for _, b in ipairs(blips) do RemoveBlip(b) end
    for _, p in ipairs(points) do p:remove() end
    hideText()
end)

RegisterNetEvent(RES .. ':notify', function(message, type)
    Notify(message, type)
end)

-- ---------------------------------------------------------------- debug overlay (admins: /fishing debug)

local debugOn = false

local function drawText(x, y, text)
    SetTextFont(4)
    SetTextScale(0.38, 0.38)
    SetTextColour(242, 242, 243, 230)
    SetTextOutline()
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(x, y)
end

RegisterNetEvent(RES .. ':debug', function()
    debugOn = not debugOn
    Notify(L(debugOn and 'debug_on' or 'debug_off'), 'info')
    if not debugOn then return end
    CreateThread(function()
        while debugOn do
            local pos = GetEntityCoords(cache.ped)
            local ahead = pos + GetEntityForwardVector(cache.ped) * 10.0
            local water, waterZ = Fishing.waterAt(ahead)
            local zone, label = ZoneAt(ahead, waterZ)
            local hour = GetClockHours()
            local night, rain = IsNight(hour), GetRainLevel() > 0.1
            local names = {}
            for _, f in ipairs(Fish) do
                local ok = false
                for _, z in ipairs(f.zones) do if z == zone then ok = true end end
                if ok and not (f.time == 'day' and night) and not (f.time == 'night' and not night) and not (f.rain and not rain) then
                    names[#names + 1] = f.id
                end
            end
            drawText(0.015, 0.30, ('pos %.1f, %.1f, %.1f  heading %.0f'):format(pos.x, pos.y, pos.z, GetEntityHeading(cache.ped)))
            drawText(0.015, 0.33, ('water ahead: %s  z=%s'):format(tostring(water), waterZ and ('%.2f'):format(waterZ) or '-'))
            drawText(0.015, 0.36, ('zone: %s%s  hour %d  night %s  rain %s'):format(zone, label and (' (' .. label .. ')') or '', hour, tostring(night), tostring(rain)))
            drawText(0.015, 0.39, 'fish: ' .. table.concat(names, ', '))
            Wait(0)
        end
    end)
end)
