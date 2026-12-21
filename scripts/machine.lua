-- Explicit --profile has already been parsed before autoloaded scripts run.
local selected = mp.get_property_native('options/script-opts', {})['machine-selected']
if not selected then
    local path = mp.command_native({'expand-path', '~~/machine.conf'})
    local file = io.open(path, 'r')
    selected = 'lite'
    if file then
        local line = file:read('*a'):gsub('^\239\187\191', '')
        file:close()
        local name = line:match('^%s*profile%s*=%s*(%w+)%s*$')
        if name == 'powerful' or name == 'lite' then
            selected = name
        else
            mp.msg.warn('Invalid machine.conf, using lite')
        end
    end
    mp.commandv('apply-profile', selected)
end
mp.set_property('user-data/machine/profile', selected)
