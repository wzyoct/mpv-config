-- Only use the network rate label when mpv itself identifies network I/O.
local ok, ffi = pcall(require, 'ffi')
if ok and ffi.os == 'Windows' then
    ffi.cdef('unsigned int __stdcall GetDriveTypeA(const char* root);')
else
    ffi = nil
end

local remote_path, ready, low_since, warning, last

local function remote(path)
    path = path:gsub('/', '\\')
    if path:sub(1, 2) == '\\\\' then return true end
    local root = path:match('^%a:\\')
    return root and ffi and ffi.C.GetDriveTypeA(root) == 4
end

local function duration(s)
    if s < 60 then return string.format('%.1fs', s) end
    return string.format('%dm%02ds', math.floor(s / 60), math.floor(s % 60))
end

local function rate(b)
    if b >= 1048576 then return string.format('%.2f MiB/s', b / 1048576) end
    if b >= 1024 then return string.format('%.1f KiB/s', b / 1024) end
    return string.format('%d B/s', b)
end

local function reset()
    low_since, warning = nil, false
end

local function update()
    local parts = {os.date('%H:%M')}
    local network = mp.get_property_bool('demuxer-via-network')
    if ready and (network or remote_path) then
        local seconds = mp.get_property_number('demuxer-cache-duration')
        local speed = mp.get_property_number('speed', 1)
        local left = mp.get_property_number('time-remaining')
        local state = mp.get_property_native('demuxer-cache-state', {})
        local eof = state.eof
        local watch = seconds and seconds / speed
        if not watch or watch < 0 or eof or (left and left <= seconds + 0.5)
            or mp.get_property_bool('pause') or mp.get_property_bool('seeking')
            or mp.get_property_bool('core-idle') then
            reset()
        elseif watch < 5 then
            low_since = low_since or mp.get_time()
            warning = warning or mp.get_time() - low_since >= 2
        else
            low_since = nil
            if watch >= 10 then warning = false end
        end
        if watch and watch >= 0 then
            table.insert(parts, (warning and '缓存不足 ' or '缓存 ') .. duration(watch))
        end
        local b = network and mp.get_property_number('cache-speed')
        if b and b >= 0 then table.insert(parts, rate(b)) end
    else
        reset()
    end
    local text = table.concat(parts, ' / ')
    if text ~= last then
        mp.set_property('user-data/cache-display/info', text)
        last = text
    end
end

local function clear()
    ready, remote_path = false, false
    update()
end
mp.register_event('start-file', clear)
mp.register_event('end-file', clear)
mp.register_event('file-loaded', function()
    remote_path = remote(mp.get_property('path', ''))
end)
mp.register_event('seek', function() ready = false; update() end)
mp.register_event('playback-restart', function() ready = true; update() end)
mp.add_periodic_timer(0.5, update)
