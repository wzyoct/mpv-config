-- Loaded only by Syncplay, under the same client name as its mpv adapter.
local utils = require 'mp.utils'
local adapter
for _, var in ipairs({'ProgramFiles(x86)', 'ProgramFiles'}) do
    local root = os.getenv(var)
    if root then
        local path = utils.join_path(root, 'Syncplay/resources/syncplayintf.lua')
        if utils.file_info(path) then adapter = path; break end
    end
end
assert(adapter, 'Syncplay adapter missing: check the installation path')
dofile(adapter)
mp.set_property_native('user-data/syncplay-speed/active', true)

-- Speed is sent in hundredths. Only these three messages are interpreted.
local function send(body)
    mp.commandv('print-text', '<chat>!mpvs ' .. body .. '</chat>')
end

local function speed()
    return math.max(10, math.min(200, math.floor(mp.get_property_number('speed', 1) * 100 + 0.5)))
end

local current = speed()
local pending, query, reply, startup, retry, answering
local echoed = false
math.randomseed(os.time() + mp.get_property_number('pid'))
local last_query, last_reply = -10, -10

local function cancel(timer)
    if timer then timer:kill() end
end

local function apply(value)
    current = value
    mp.set_property_number('speed', value / 100)
    mp.commandv('script-message-to', 'uosc', 'flash-elements', 'speed')
end

local function request(attempt)
    local now = mp.get_time()
    if pending or now - last_query < 2 then return false end
    last_query = now
    cancel(retry)
    query = tostring(math.random(10000000, 99999999))
    echoed = false
    send('? ' .. query)
    if attempt < 2 then
        retry = mp.add_timeout(3, function()
            if query and not echoed then request(attempt + 1) end
        end)
    end
    return true
end

local function receive(body)
    local token = body:match('^%? (%d+)$')
    if token and #token ~= 8 then return false end
    if token then
        if token == query then
            echoed = true
        elseif not pending and mp.get_time() - last_reply > 0.5 and
                (not query or mp.get_time() - last_query > 1) then
            cancel(reply)
            answering = token
            reply = mp.add_timeout(0.08 + math.random() * 0.35, function()
                if pending then return end
                last_reply = mp.get_time()
                send('= ' .. token .. ' ' .. current)
            end)
        end
        return true
    end
    local target, value = body:match('^= (%d+) (%d%d%d?)$')
    value = tonumber(value or body:match('^(%d%d%d?)$') or '')
    if not value or value < 10 or value > 200 then return false end
    if target and target == answering then cancel(reply) end
    if target and (target ~= query or mp.get_time() - last_query > 5) then return true end
    query = nil
    if not pending and value ~= current then apply(value) end
    return true
end

local original_chat = add_chat
function add_chat(text, mood)
    if not mood then
        local body = text:match('^<[^>]+> !mpvs ([%d%?= ]+)$')
        if body and #body <= 40 and receive(body) then return end
    end
    return original_chat(text, mood)
end

mp.observe_property('speed', 'number', function(_, raw)
    if not raw then return end
    local value = speed()
    if math.abs(raw - value / 100) > 0.00001 then
        mp.set_property_number('speed', value / 100)
    end
    if value == current then return end
    current = value
    query = nil
    cancel(pending)
    cancel(reply)
    cancel(startup)
    pending = mp.add_timeout(0.12, function()
        pending = nil
        send(tostring(current))
    end)
end)

-- Ask once per session, not once per playlist entry.
local function schedule()
    cancel(startup)
    startup = mp.add_timeout(1.5, function() request(0) end)
end

mp.add_forced_key_binding('F2', 'refresh-speed', function()
    if request(0) then mp.osd_message('正在查询房间倍速') end
end)
local function first_file()
    mp.unregister_event(first_file)
    schedule()
end
mp.register_event('file-loaded', first_file)
-- Syncplay can also be started without a file.
mp.add_timeout(4, function()
    if last_query < 0 and not pending and not startup then request(0) end
end)

local ok = pcall(function()
    local watch = dofile(mp.command_native({'expand-path', '~~/syncplay/reconnect.lua'}))
    watch(schedule)
end)
if not ok then mp.msg.warn('Automatic reconnect unavailable. Press F2 to refresh speed.') end
