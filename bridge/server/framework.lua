-- Server framework bridge: owner id, money and usable items for ESX, QBCore and Qbox.
-- Signatures verified in docs/BRIDGES.md.
Fw = { name = nil }

local ESX, QBCore

function Fw.init()
    Fw.name = DetectFramework()
    if Fw.name == 'esx' then
        ESX = exports.es_extended:getSharedObject()
    elseif Fw.name == 'qb' then
        QBCore = exports['qb-core']:GetCoreObject()
    elseif not Fw.name then
        print(('^1[%s] no framework found. Start es_extended, qb-core or qbx_core before this resource.^0'):format(RES))
    end
end

function Fw.player(src)
    if Fw.name == 'esx' then return ESX.GetPlayerFromId(src) end
    if Fw.name == 'qbx' then return exports.qbx_core:GetPlayer(src) end
    if Fw.name == 'qb' then return QBCore.Functions.GetPlayer(src) end
end

function Fw.esx() return ESX end
function Fw.qb() return QBCore end

-- ESX: xPlayer.identifier. QBCore / Qbox: citizenid.
function Fw.ownerId(src)
    local p = Fw.player(src)
    if not p then return nil end
    if Fw.name == 'esx' then return p.identifier end
    return p.PlayerData.citizenid
end

-- Account names differ: ESX uses 'money', QBCore uses 'cash'. Accept both in the config.
local ESX_ACCOUNT = { cash = 'money' }
local QB_ACCOUNT = { money = 'cash' }

-- Charges the first account that can cover the full amount. The balance is checked first on
-- every framework: ESX 1.13 does not refuse a negative balance and QBCore lets 'bank' go below zero.
function Fw.pay(src, amount, accounts, reason)
    if amount <= 0 then return true end
    local p = Fw.player(src)
    if not p then return false end
    for _, acc in ipairs(accounts) do
        if Fw.name == 'esx' then
            acc = ESX_ACCOUNT[acc] or acc
            local account = p.getAccount(acc)
            if account and account.money >= amount then
                p.removeAccountMoney(acc, amount, reason)
                return true
            end
        else
            acc = QB_ACCOUNT[acc] or acc
            local balance = p.PlayerData.money[acc]
            if balance and balance >= amount and p.Functions.RemoveMoney(acc, amount, reason) then
                return true
            end
        end
    end
    return false
end

function Fw.addMoney(src, amount, account, reason)
    if amount <= 0 then return true end
    local p = Fw.player(src)
    if not p then return false end
    if Fw.name == 'esx' then
        p.addAccountMoney(ESX_ACCOUNT[account] or account, amount, reason)
        return true
    end
    return p.Functions.AddMoney(QB_ACCOUNT[account] or account, amount, reason) ~= false
end
