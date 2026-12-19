-- Target bridge: ox_target or qb-target on the shop and market peds. Without either, client/main.lua uses ox_lib TextUI.
Target = {}

local mode

function Target.available()
    if Config.Interaction == 'textui' then return false end
    if Config.Interaction == 'auto' then
        mode = FirstStarted({ 'ox_target', 'qb-target' })
    else
        mode = Config.Interaction
    end
    return mode ~= nil and GetResourceState(mode) == 'started'
end

-- opts: label, icon, distance, job (string or nil), onSelect()
function Target.addPed(ped, opts)
    if mode == 'ox_target' then
        exports.ox_target:addLocalEntity(ped, {
            {
                name = RES .. ':open',
                label = opts.label,
                icon = opts.icon,
                distance = opts.distance,
                groups = opts.job,
                onSelect = function() opts.onSelect() end,
            },
        })
    elseif mode == 'qb-target' then
        exports['qb-target']:AddTargetEntity(ped, {
            options = {
                { icon = opts.icon, label = opts.label, job = opts.job, action = function() opts.onSelect() end },
            },
            distance = opts.distance,
        })
    end
end
