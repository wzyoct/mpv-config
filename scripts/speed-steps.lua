local rates = {1, 1.25, 1.5, 1.75, 2, 2.5, 3}

local function step(direction)
    local current = mp.get_property_number('speed', 1)
    local last = #rates
    if mp.get_property_native('user-data/syncplay-speed/active') then
        while rates[last] > 2 do last = last - 1 end
    end
    local first = direction > 0 and 1 or last
    for index = first, direction > 0 and last or 1, direction do
        if (rates[index] - current) * direction > 0.000001 then
            mp.set_property_number('speed', rates[index])
            break
        end
    end
    mp.commandv('script-message-to', 'uosc', 'flash-elements', 'speed')
end

mp.add_key_binding(nil, 'up', function() step(1) end, {repeatable = true})
mp.add_key_binding(nil, 'down', function() step(-1) end, {repeatable = true})
