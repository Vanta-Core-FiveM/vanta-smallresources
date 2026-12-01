-- Timed jobs: run a function every day at a set time (server time).

local jobs = {} -- [id] = { hour, min, cb }
local nextId = 0

local function now()
    local t = os.date('*t')
    return { day = t.wday, hour = t.hour, min = t.min }
end

local function run(job, time)
    local ok, err = pcall(job.cb, time.day, time.hour, time.min)
    if not ok then print(('^1vanta-smallresources: timed job at %02d:%02d failed: %s^0'):format(job.hour, job.min, err)) end
end

---Creates a timed job that runs every day at hour:min.
---@param hour number
---@param min number
---@param cb function
---@return number|nil id
exports('CreateTimedJob', function(hour, min, cb)
    if type(hour) ~= 'number' or type(min) ~= 'number' or (type(cb) ~= 'function' and type(cb) ~= 'table') then
        print('WARN: Invalid arguments for export CreateTimedJob(hour, min, cb)')
        return nil
    end
    nextId += 1
    jobs[nextId] = { hour = hour, min = min, cb = cb }
    return nextId
end)

---Runs a timed job now.
---@param id number
exports('ForceRunTimedJob', function(id)
    if jobs[id] then run(jobs[id], now()) end
end)

---Stops a timed job.
---@param id number
exports('StopTimedJob', function(id)
    jobs[id] = nil -- ids are keys, so stopping one doesn't skip the jobs after it
end)

-- Checks once a minute, lined up with the start of each minute
CreateThread(function()
    local lastMinute
    while true do
        local time = now()
        local minute = time.hour * 60 + time.min
        if minute ~= lastMinute then
            lastMinute = minute
            for _, job in pairs(jobs) do
                if job.hour == time.hour and job.min == time.min then run(job, time) end
            end
        end
        Wait((60 - tonumber(os.date('%S'))) * 1000 + 50)
    end
end)
