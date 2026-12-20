-- Windows only. A surviving mpv does not get a new file-loaded event when
-- Syncplay reconnects. Watch its parent connection locally, without heartbeats
-- in the room. No endpoint or process information is transmitted.
local ffi = require 'ffi'
assert(ffi.os == 'Windows')
ffi.cdef[[
long __stdcall NtQueryInformationProcess(void*, int, void*, unsigned long, unsigned long*);
unsigned long __stdcall GetExtendedTcpTable(void*, unsigned long*, int, unsigned long, int, unsigned long);
]]
local nt = ffi.load('ntdll')
local ip = ffi.load('iphlpapi')
local basic = ffi.new('uintptr_t[6]')
assert(nt.NtQueryInformationProcess(ffi.cast('void*', -1), 0, basic, ffi.sizeof(basic), nil) == 0)
local parent = tonumber(basic[5])

-- TCP_TABLE_OWNER_PID_CONNECTIONS, rows of MIB_TCP{,6}ROW_OWNER_PID.
local function connections(family, stride, state, port, result)
    local size = ffi.new('unsigned long[1]')
    if ip.GetExtendedTcpTable(nil, size, 0, family, 4, 0) ~= 122 then return end
    local data = ffi.new('uint32_t[?]', math.ceil(size[0] / 4))
    if ip.GetExtendedTcpTable(data, size, 0, family, 4, 0) ~= 0 then return end
    if (1 + data[0] * stride) * 4 > size[0] then return end
    for i = 1, data[0] * stride, stride do
        if data[i + stride - 1] == parent and data[i + state] == 5 then
            result[family .. ':' .. data[i + port]] = true
        end
    end
end

local function snapshot()
    local ports = {}
    connections(2, 6, 0, 2, ports)
    connections(23, 14, 12, 5, ports)
    return ports
end

return function(refresh)
    local previous = snapshot()
    local lost = false
    mp.add_periodic_timer(2, function()
        local now = snapshot()
        for key in pairs(previous) do
            if not now[key] then lost = true end
        end
        for key in pairs(now) do
            if lost and not previous[key] then
                lost = false
                refresh()
                break
            end
        end
        previous = now
    end)
end
