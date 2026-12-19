-- Client notifications. Config.Notify: 'ox_lib' | 'framework' | 'okokNotify' | 'custom'.
local fwObject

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
