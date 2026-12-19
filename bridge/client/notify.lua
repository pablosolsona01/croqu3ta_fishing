-- Client notifications and key prompts.
-- Config.Notify: 'auto' | 'croqu3ta' | 'ox_lib' | 'framework' | 'okokNotify' | 'custom'.
-- 'auto' picks the first one running: Croqu3ta Notify, okokNotify, the framework's (ESX / QBCore), then ox_lib.
-- Config.TextHelp: 'auto' | 'croqu3ta' | 'ox_lib'. 'auto' uses Croqu3ta Notify when it is started, ox_lib otherwise.
local fwObject
local NOTIFY_RES = 'croqu3ta_notify'

local function croqu3ta(mode)
    if mode == 'croqu3ta' then return true end
    return (mode == nil or mode == 'auto') and GetResourceState(NOTIFY_RES) == 'started'
end

local function framework()
    if fwObject ~= nil then return fwObject end
    local name = DetectFramework()
    if name == 'esx' then
        fwObject = { name = 'esx', obj = exports.es_extended:getSharedObject() }
    elseif name == 'qb' then
        fwObject = { name = 'qb', obj = exports['qb-core']:GetCoreObject() }
    else
        fwObject = false
    end
    return fwObject
end

-- type: 'success' | 'error' | 'info'
function Notify(message, type)
    type = type or 'info'
    local mode = Config.Notify
    if croqu3ta(mode) then return exports[NOTIFY_RES]:notify(message, type) end
    if mode == nil or mode == 'auto' then
        if GetResourceState('okokNotify') == 'started' then
            mode = 'okokNotify'
        elseif framework() then
            mode = 'framework'
        else
            mode = 'ox_lib'
        end
    end
    if mode == 'custom' then return Config.CustomNotify(message, type) end
    if mode == 'okokNotify' then
        return exports.okokNotify:Alert('', message, 4000, type, false)
    end
    if mode == 'framework' then
        local fw = framework()
        if fw and fw.name == 'esx' then return fw.obj.ShowNotification(message, type) end
        if fw and fw.name == 'qb' then return fw.obj.Functions.Notify(message, type == 'info' and 'primary' or type) end
        -- Qbox notifications are ox_lib notifications.
    end
    lib.notify({ description = message, type = type })
end

-- Key prompt ('[E] Open shop' style strings). One prompt per resource at a time.
TextHelp = {}
local helpVia

function TextHelp.show(text)
    if croqu3ta(Config.TextHelp) then
        helpVia = 'croqu3ta'
        return exports[NOTIFY_RES]:showHelp(GetCurrentResourceName(), text)
    end
    helpVia = 'ox_lib'
    lib.showTextUI(text)
end

function TextHelp.hide()
    if helpVia == 'croqu3ta' then
        if GetResourceState(NOTIFY_RES) == 'started' then exports[NOTIFY_RES]:hideHelp(GetCurrentResourceName()) end
    elseif helpVia == 'ox_lib' then
        lib.hideTextUI()
    end
    helpVia = nil
end

AddEventHandler('onResourceStop', function(name)
    if name == GetCurrentResourceName() then TextHelp.hide() end
end)
