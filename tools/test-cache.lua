-- Isolated clock and player properties for test-playback.py.
local props, events, now, tick = {}, {}, 0
local function get(k, d)
 if props[k] == nil then return d end
 return props[k]
end
local fake = {
 get_property = get, get_property_bool = get, get_property_number = get, get_property_native = get,
 get_time = function() return now end,
 register_event = function(n, f) events[n] = f end,
 add_periodic_timer = function(_, f) tick = f end,
 set_property = function(k,v) props[k] = v end
}
local script = assert(loadfile(mp.command_native({'expand-path','~~/scripts/cache-display.lua'})))
setfenv(script,setmetatable({mp=fake},{__index=_G}))
script()
local function check(s)
 tick()
 local text = props['user-data/cache-display/info']
 assert(text:sub(6)==s, text..' != '..s)
end
local function load(path)
 events['start-file']()
 props.path=path
 events['file-loaded']()
 events['playback-restart']()
end
props['demuxer-cache-duration']=12
props['speed']=2
load('//host/share/file')
check(' / 缓存 6.0s')
load('C:/sample')
check('')
props['demuxer-via-network']=true
load('http://localhost/sample')
props['cache-speed']=1048576
check(' / 缓存 6.0s / 1.00 MiB/s')
props['cache-speed']=nil
props['demuxer-cache-duration']=8
check(' / 缓存 4.0s')
now=1.99
check(' / 缓存 4.0s')
now=2
check(' / 缓存不足 4.0s')
props['demuxer-cache-duration']=12
check(' / 缓存不足 6.0s')
props['demuxer-cache-duration']=20
check(' / 缓存 10.0s')
props['demuxer-cache-duration']=6
for _,k in ipairs({'pause','core-idle','seeking','demuxer-cache-state'}) do
 props[k]=k=='demuxer-cache-state' and {eof=true} or true
 check(' / 缓存 3.0s')
 now=now+3
 check(' / 缓存 3.0s')
 props[k]=nil
end
events.seek()
check('')
events['playback-restart']()
check(' / 缓存 3.0s')
props['demuxer-cache-duration']=nil
check('')
mp.msg.info('PASS cache')
