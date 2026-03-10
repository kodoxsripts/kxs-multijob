local encode, decode = json.encode, json.decode
local maxJobs = Config.MaxJobs or 3
local maxGrade = Config.MaxGrade or 10
local ignoredJobs = Config.IgnoredJobs or {}
local jobCache = {}

local Bridge = {}
local QBCore

if GetResourceState('qbx_core') == 'started' or GetResourceState('qb-core') == 'started' then
    QBCore = exports['qb-core']:GetCoreObject()
    Bridge.GetIdentifier = function(src)
        local Player = QBCore.Functions.GetPlayer(src)
        return Player and Player.PlayerData.citizenid or nil
    end
    Bridge.SetJob = function(src, jobName, grade)
        local Player = QBCore.Functions.GetPlayer(src)
        if Player then Player.Functions.SetJob(jobName, grade or 0) end
    end
    Bridge.Notify = function(src, msg, nType)
        TriggerClientEvent('QBCore:Notify', src, msg, nType)
    end
elseif GetResourceState('es_extended') == 'started' then
    local ESX = exports['es_extended']:getSharedObject()
    Bridge.GetIdentifier = function(src)
        local xPlayer = ESX.GetPlayerFromId(src)
        return xPlayer and xPlayer.identifier or nil
    end
    Bridge.SetJob = function(src, jobName, grade)
        local xPlayer = ESX.GetPlayerFromId(src)
        if xPlayer then xPlayer.setJob(jobName, grade or 0) end
    end
    Bridge.Notify = function(src, msg, _)
        TriggerClientEvent('esx:showNotification', src, msg)
    end
else
    Bridge.GetIdentifier = function(src)
        for _, id in ipairs(GetPlayerIdentifiers(src)) do
            if string.find(id, 'license:') then return id end
        end
        return nil
    end
    Bridge.SetJob = function(src, jobName, _)
        print('[kxs-multijob] SetJob: ' .. jobName .. ' for player ' .. src)
    end
    Bridge.Notify = function(src, msg, _)
        print('[kxs-multijob] Notify ' .. src .. ': ' .. msg)
    end
end

exports('GetServerBridge', function() return Bridge end)

MySQL.Async.execute([[
    CREATE TABLE IF NOT EXISTS `multijobs` (
        `citizenid` VARCHAR(100) NOT NULL,
        `jobdata` TEXT DEFAULT NULL,
        CONSTRAINT `pk_multijobs` PRIMARY KEY (`citizenid`)
    ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci
]], {})

local function SaveJobs(citizenid, jobs)
    jobCache[citizenid] = jobs
    local data = encode(jobs)
    MySQL.insert('INSERT INTO `multijobs` (`citizenid`, `jobdata`) VALUES (?, ?) ON DUPLICATE KEY UPDATE `jobdata` = VALUES(`jobdata`)', {
        citizenid, data
    })
end

local function GetPlayer(citizenid)
    if not QBCore then return nil end
    return QBCore.Functions.GetPlayerByCitizenId(citizenid) or QBCore.Functions.GetOfflinePlayerByCitizenId(citizenid)
end

local function GetJobs(citizenid)
    if jobCache[citizenid] then return jobCache[citizenid] end

    local result = MySQL.query.await('SELECT `jobdata` FROM `multijobs` WHERE `citizenid` = ? LIMIT 1', { citizenid })
    if result and result[1] and result[1].jobdata and result[1].jobdata ~= '[]' then
        local jobs = decode(result[1].jobdata)
        if jobs then
            jobCache[citizenid] = jobs
            return jobs
        end
    end

    local Player = GetPlayer(citizenid)
    local jobs = {}
    if Player and Player.PlayerData and Player.PlayerData.job then
        local name = Player.PlayerData.job.name
        if not ignoredJobs[name] then
            jobs[name] = Player.PlayerData.job.grade.level
            SaveJobs(citizenid, jobs)
        end
    end
    jobCache[citizenid] = jobs
    return jobs
end
exports('GetJobs', GetJobs)

local function NotifyPlayer(citizenid, msg, nType)
    if not QBCore then return end
    local Player = QBCore.Functions.GetPlayerByCitizenId(citizenid)
    if Player and Player.PlayerData.source then
        Bridge.Notify(Player.PlayerData.source, msg, nType)
    end
end

local function CountJobs(jobs)
    local n = 0
    for _ in pairs(jobs) do n = n + 1 end
    return n
end

local function AddJob(citizenid, job, grade)
    if ignoredJobs[job] then return false end
    local jobs = GetJobs(citizenid)
    for k in pairs(ignoredJobs) do jobs[k] = nil end

    local isNew = jobs[job] == nil
    if isNew and CountJobs(jobs) >= maxJobs then
        NotifyPlayer(citizenid, 'Max jobs reached (' .. maxJobs .. '/' .. maxJobs .. '). Remove a job first.', 'error')
        return false
    end

    jobs[job] = math.min(grade, maxGrade)
    SaveJobs(citizenid, jobs)
    if isNew then NotifyPlayer(citizenid, 'New job added: ' .. job, 'success') end
    return true
end
exports('AddJob', AddJob)

local function UpdatePlayerJob(Player, job, grade)
    if not QBCore then return end
    if Player.PlayerData.source ~= nil then
        local ok, err = pcall(Player.Functions.SetJob, job, grade)
        if not ok then
            print('^1[kxs-multijob]^0 SetJob FAILED: ^3' .. tostring(err) .. '^0 | job: ^3' .. job .. '^0')
        end
    else
        local shared = QBCore.Shared.Jobs[job]
        if not shared then return end
        local gradeData = shared.grades[tostring(grade)]
        if not gradeData then return end
        MySQL.update.await('UPDATE `players` SET `job` = ? WHERE `citizenid` = ?', {
            encode({
                label = shared.label, name = job,
                isboss = gradeData.isboss or false,
                onduty = shared.defaultDuty,
                payment = gradeData.payment,
                grade = { name = gradeData.name, level = grade },
            }),
            Player.PlayerData.citizenid
        })
    end
end

local function UpdateJobRank(citizenid, job, grade)
    if not QBCore then return end
    local Player = QBCore.Functions.GetOfflinePlayerByCitizenId(citizenid)
    if not Player then return end
    local jobs = GetJobs(citizenid)
    if jobs[job] == nil then return end
    jobs[job] = grade
    SaveJobs(citizenid, jobs)
    if Player.PlayerData.job.name == job then
        UpdatePlayerJob(Player, job, grade)
    end
end
exports('UpdateJobRank', UpdateJobRank)

local function RemoveJob(citizenid, job)
    local Player = GetPlayer(citizenid)
    if not Player then return end
    local jobs = GetJobs(citizenid)
    jobs[job] = nil

    if Player.PlayerData.job.name == job then
        local switched = false
        for k, v in pairs(jobs) do
            UpdatePlayerJob(Player, k, v)
            switched = true
            break
        end
        if not switched then UpdatePlayerJob(Player, 'unemployed', 0) end
    end

    SaveJobs(citizenid, jobs)
end
exports('RemoveJob', RemoveJob)

if QBCore then
    QBCore.Commands.Add('removejob', 'Remove Multi Job (Admin Only)', {
        { name = 'id', help = 'ID of player' },
        { name = 'job', help = 'Job Name' }
    }, false, function(source, args)
        if source ~= 0 and args[1] and args[2] then
            local Player = QBCore.Functions.GetPlayer(tonumber(args[1]))
            if Player then
                RemoveJob(Player.PlayerData.citizenid, args[2])
            else
                Bridge.Notify(source, 'Player not found', 'error')
            end
        end
    end, 'admin')

    QBCore.Commands.Add('addjob', 'Add Multi Job (Admin Only)', {
        { name = 'id', help = 'ID of player' },
        { name = 'job', help = 'Job Name' },
        { name = 'grade', help = 'Job Grade' }
    }, false, function(source, args)
        if source ~= 0 and args[1] and args[2] and args[3] then
            local Player = QBCore.Functions.GetPlayer(tonumber(args[1]))
            if Player then
                AddJob(Player.PlayerData.citizenid, args[2], tonumber(args[3]) or 0)
            else
                Bridge.Notify(source, 'Player not found', 'error')
            end
        end
    end, 'admin')

    QBCore.Functions.CreateCallback('kxs-multijob:getJobs', function(source, cb)
        local Player = QBCore.Functions.GetPlayer(source)
        if not Player then cb({}) return end
        cb(GetJobs(Player.PlayerData.citizenid))
    end)
end

RegisterNetEvent('kxs-multijob:server:getJobs', function()
    local src = source
    if not QBCore then return end
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    TriggerClientEvent('kxs-multijob:client:receiveJobs', src, GetJobs(Player.PlayerData.citizenid))
end)

RegisterNetEvent('kxs-multijob:changeJob', function(cjob, cgrade)
    local src = source
    if not QBCore then return end
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    local cid = Player.PlayerData.citizenid

    if cjob == 'unemployed' and cgrade == 0 then
        UpdatePlayerJob(Player, cjob, cgrade)
        return
    end

    local jobs = GetJobs(cid)
    local oldJob = Player.PlayerData.job
    if oldJob and oldJob.name and not ignoredJobs[oldJob.name] then
        jobs[oldJob.name] = oldJob.grade and oldJob.grade.level or 0
    end

    if jobs[cjob] ~= nil then
        UpdatePlayerJob(Player, cjob, jobs[cjob])
        SaveJobs(cid, jobs)
        Bridge.Notify(src, 'Switched to ' .. cjob, 'success')
    else
        Bridge.Notify(src, 'Job not found in your saved jobs', 'error')
    end
end)

RegisterNetEvent('kxs-multijob:removeJob', function(job)
    local src = source
    if not QBCore then return end
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    RemoveJob(Player.PlayerData.citizenid, job)
end)

RegisterNetEvent('kxs-multijob:server:toggleDuty', function()
    local src = source
    if not QBCore then return end
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    Player.Functions.SetJobDuty(not Player.PlayerData.job.onduty)
end)

AddEventHandler('QBCore:Server:OnJobUpdate', function(src, newJob)
    if not newJob or not src or not QBCore then return end
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end
    local jobName = type(newJob) == 'table' and newJob.name or tostring(newJob)
    local jobGrade = type(newJob) == 'table' and (newJob.grade and (type(newJob.grade) == 'table' and newJob.grade.level or newJob.grade) or 0) or 0
    AddJob(Player.PlayerData.citizenid, jobName, jobGrade)
end)

AddEventHandler('playerDropped', function()
    local src = source
    if not QBCore then return end
    local Player = QBCore.Functions.GetPlayer(src)
    if Player then jobCache[Player.PlayerData.citizenid] = nil end
end)
