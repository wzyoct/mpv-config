local utils = require 'mp.utils'
local menu_type = 'shortcut-reference'
local labels = {
    SPACE = 'Space', ENTER = 'Enter', ESC = 'Esc', BS = 'Backspace',
    LEFT = '←', RIGHT = '→', UP = '↑', DOWN = '↓',
    MBTN_RIGHT = '鼠标右键', MBTN_LEFT_DBL = '双击左键',
}

local function key_label(key)
    return (key:gsub('[^+]+', function(part)
        return labels[part] or (#part == 1 and part:upper() or part)
    end))
end

mp.add_key_binding(nil, 'toggle', function()
    if mp.get_property_native('user-data/uosc/menu/type') == menu_type then
        mp.commandv('script-message-to', 'uosc', 'close-menu', menu_type)
        return
    end

    local path = mp.command_native({'expand-path', '~~/input.conf'})
    local file = io.open(path, 'r')
    if not file then
        mp.osd_message('无法读取 input.conf')
        return
    end

    -- Only expose labels and keys. Never pass the playback command to the menu.
    local items, by_title = {}, {}
    for line in file:lines() do
        if line == '# 速查分隔' and #items > 0 then
            items[#items].separator = true
        end
        local key, title = line:match('^%s*([^#%s]+)%s+[^#]+#%s*速查%s+(.-)%s*$')
        if key then
            local item = by_title[title]
            if item then
                item.hint = item.hint .. ' / ' .. key_label(key)
            else
                item = {title = title, hint = key_label(key), value = 'ignore'}
                by_title[title] = item
                items[#items + 1] = item
            end
        end
    end
    file:close()
    if mp.get_property_native('user-data/syncplay-speed/active') then
        table.insert(items, 2, {title = '查询房间倍速（最高 2×）', hint = 'F2', value = 'ignore'})
    end
    mp.commandv('script-message-to', 'uosc', 'open-menu', utils.format_json({
        type = menu_type, title = '快捷键速查', footnote = 'F1 / Esc 关闭',
        keep_open = true, items = items,
    }))
end)

mp.register_script_message('show-sub-delay', function()
    local delay = mp.get_property_number('sub-delay', 0)
    local ms = math.floor(math.abs(delay) * 1000 + 0.5)
    local direction = ms == 0 and '' or (delay < 0 and '提前 ' or '延后 ')
    local seconds = ('%.3f'):format(ms / 1000):gsub('0+$', ''):gsub('%.$', '')
    mp.osd_message('字幕时间：' .. direction .. seconds .. ' 秒')
end)

mp.register_script_message('show-sub-pos', function()
    local offset = mp.get_property_number('sub-pos') - 100
    local label = '默认'
    if offset ~= 0 then
        local direction = offset < 0 and '上移 ' or '下移 '
        label = direction .. ('%.6g'):format(math.abs(offset))
    end
    mp.osd_message('字幕位置：' .. label)
end)
