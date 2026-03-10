local QBCore, ESX
local isQB, isESX = false, false
local isMenuOpen = false
local lastKnownJob, lastKnownGrade = nil, 0
local encode = json.encode

local Bridge = {}

CreateThread(function()
    if GetResourceState('qbx_core') == 'started' or GetResourceState('qb-core') == 'started' then
        isQB = true
        QBCore = exports['qb-core']:GetCoreObject()
        Bridge.Notify = function(msg, nType) QBCore.Functions.Notify(msg, nType) end
        Bridge.GetPlayerData = function() return QBCore.Functions.GetPlayerData() end
        Bridge.GetJobName = function() return QBCore.Functions.GetPlayerData().job.name end
        Bridge.IsOnDuty = function() return QBCore.Functions.GetPlayerData().job.onduty end
    elseif GetResourceState('es_extended') == 'started' then
        isESX = true
        ESX = exports['es_extended']:getSharedObject()
        Bridge.Notify = function(msg, _) ESX.ShowNotification(msg) end
        Bridge.GetPlayerData = function() return ESX.GetPlayerData() end
        Bridge.GetJobName = function() return ESX.GetPlayerData().job.name end
        Bridge.IsOnDuty = function() return false end
    else
        Bridge.Notify = function(msg, _) print('[kxs-multijob] ' .. tostring(msg)) end
        Bridge.GetPlayerData = function() return {} end
        Bridge.GetJobName = function() return 'unemployed' end
        Bridge.IsOnDuty = function() return false end
    end
    print('^2[kxs-multijob]^0 Client loaded | Framework: ^3' .. (isQB and 'qbcore' or isESX and 'esx' or 'standalone') .. '^0')
end)

exports('GetBridge', function() return Bridge end)

local function GetPlayerData()
    if isQB then return QBCore.Functions.GetPlayerData() end
    if isESX then return ESX.GetPlayerData() end
    return nil
end

local function GetCurrentJob()
    local pd = GetPlayerData()
    if not pd or not pd.job then return 'unemployed', false end
    local name = pd.job.name or 'unemployed'
    local duty = pd.job.onduty or false
    if not lastKnownJob then
        lastKnownJob = name
        lastKnownGrade = 0
    end
    return name, duty
end

local function OnJobChanged(newName, newGrade, newOnDuty)
    if not newName then return end
    lastKnownJob = newName
    lastKnownGrade = newGrade or 0
    SendNUIMessage({ action = 'updatejob', activeJob = newName, onDuty = newOnDuty or false })
end

local function FetchJobsAsync(callback)
    if isQB then
        QBCore.Functions.TriggerCallback('kxs-multijob:getJobs', function(result)
            callback(result or {})
        end)
    else
        local received = false
        local jobs = {}
        local handler = RegisterNetEvent('kxs-multijob:client:receiveJobs', function(result)
            jobs = result or {}
            received = true
        end)
        TriggerServerEvent('kxs-multijob:server:getJobs')
        local timeout = GetGameTimer() + 5000
        while not received and GetGameTimer() < timeout do Wait(50) end
        RemoveEventHandler(handler)
        callback(jobs)
    end
end

local function OpenUI()
    if isMenuOpen then return end
    isMenuOpen = true

    local jobName, onDuty = GetCurrentJob()
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'sendjobs',
        activeJob = jobName,
        onDuty = onDuty,
        jobs = {},
        side = Config.Side or 'right',
        maxJobs = Config.MaxJobs or 3,
    })

    CreateThread(function()
        FetchJobsAsync(function(jobs)
            if isMenuOpen then
                SendNUIMessage({ action = 'updatejobs', jobs = jobs })
            end
        end)
    end)
end

local function CloseUI()
    if not isMenuOpen then return end
    isMenuOpen = false
    SetNuiFocus(false, false)
end

RegisterNUICallback('selectjob', function(data, cb)
    TriggerServerEvent('kxs-multijob:changeJob', data.name, data.grade)
    local onDuty = false
    if isQB and QBCore.Shared.Jobs[data.name] then
        onDuty = not Config.DenyDuty[data.name]
    end
    cb({ onDuty = onDuty })
end)

RegisterNUICallback('closemenu', function(_, cb)
    cb('ok')
    CloseUI()
end)

RegisterNUICallback('removejob', function(data, cb)
    TriggerServerEvent('kxs-multijob:removeJob', data.name)
    cb('ok')
end)

RegisterNUICallback('toggleduty', function(_, cb)
    if not isQB then
        cb({ success = false, onDuty = false })
        return
    end
    local pd = GetPlayerData()
    if pd and pd.job and Config.DenyDuty[pd.job.name] then
        Bridge.Notify('Not allowed to toggle duty for this job.', 'error')
        cb({ success = false, onDuty = pd.job.onduty })
        return
    end
    TriggerServerEvent('kxs-multijob:server:toggleDuty')
    Wait(200)
    local newPd = GetPlayerData()
    local newDuty = newPd and newPd.job and newPd.job.onduty or false
    Bridge.Notify(newDuty and 'You are now on duty' or 'You are now off duty', newDuty and 'success' or 'error')
    cb({ success = true, onDuty = newDuty })
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function(JobInfo)
    if not JobInfo then return end
    OnJobChanged(JobInfo.name, JobInfo.grade and JobInfo.grade.level or 0, JobInfo.onduty)
end)

RegisterNetEvent('esx:setJob', function(job)
    if not job then return end
    OnJobChanged(job.name, job.grade or 0, false)
end)

if GetResourceState('qbx_core') == 'started' then
    RegisterNetEvent('qbx_core:client:onJobUpdate', function(JobInfo)
        if not JobInfo then return end
        OnJobChanged(JobInfo.name, JobInfo.grade and JobInfo.grade.level or 0, JobInfo.onduty)
    end)
end

CreateThread(function()
    while not isQB and not isESX do Wait(100) end
    local pd = GetPlayerData()
    if pd and pd.job then
        lastKnownJob = pd.job.name
        lastKnownGrade = isQB and (pd.job.grade and pd.job.grade.level or 0) or (pd.job.grade or 0)
    end

    while true do
        Wait(2000)
        local currentJob, currentOnDuty = GetCurrentJob()
        if currentJob ~= 'unemployed' and currentJob ~= lastKnownJob then
            local grade = 0
            if isQB then
                local data = GetPlayerData()
                if data and data.job and data.job.grade then grade = data.job.grade.level or 0 end
            end
            OnJobChanged(currentJob, grade, currentOnDuty)
        end
    end
end)

RegisterCommand('jobmenu', function() OpenUI() end, false)
RegisterKeyMapping('jobmenu', 'Open Job Menu', 'keyboard', 'J')
TriggerEvent('chat:removeSuggestion', '/jobmenu')

exports('GetPlayerJobs', function() return {} end)
exports('HasJob', function(_) return false end)
