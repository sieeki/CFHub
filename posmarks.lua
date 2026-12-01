script_name('PosMarks')
script_author('Claude')
script_version('1.0')

-- Сохранение меток позиции. Команда: /marks
-- Файл скрипта должен быть в UTF-8.

local imgui    = require 'mimgui'
local encoding = require 'encoding'
local ffi      = require 'ffi'

encoding.default = 'CP1251'
local u8 = encoding.UTF8

local V2, V4 = imgui.ImVec2, imgui.ImVec4

local show     = imgui.new.bool(false)
local nameBuf  = imgui.new.char[48]()
local marks    = {}
local confirmClear = false
local dataDir  = getWorkingDirectory() .. '/config'
local dataPath = dataDir .. '/posmarks.txt'

-- ===== chat =====
local function say(text)
    sampAddChatMessage(u8:decode('{B388FF}[Метки]{FFFFFF} ' .. text), -1)
end

-- ===== сохранение / загрузка =====
local function saveMarks()
    pcall(createDirectory, dataDir)
    local f = io.open(dataPath, 'w')
    if not f then return end
    for _, m in ipairs(marks) do
        f:write(string.format('%.3f|%.3f|%.3f|%d|%d|%s\n', m.x, m.y, m.z, m.int, m.ts, m.name))
    end
    f:close()
end

local function loadMarks()
    marks = {}
    local f = io.open(dataPath, 'r')
    if not f then return end
    for line in f:lines() do
        local x, y, z, int, ts, name = line:match('^(.-)|(.-)|(.-)|(.-)|(.-)|(.*)$')
        if x then
            marks[#marks + 1] = {
                x = tonumber(x), y = tonumber(y), z = tonumber(z),
                int = tonumber(int) or 0, ts = tonumber(ts) or os.time(),
                name = name,
            }
        end
    end
    f:close()
end

-- ===== действия =====
local function addMark()
    local x, y, z = getCharCoordinates(PLAYER_PED)
    local name = ffi.string(nameBuf):gsub('|', ' ')
    name = name:match('^%s*(.-)%s*$')
    if name == '' then name = 'Метка #' .. (#marks + 1) end
    table.insert(marks, 1, {
        x = x, y = y, z = z,
        int = getActiveInterior() or 0,
        ts = os.time(), name = name,
    })
    ffi.fill(nameBuf, ffi.sizeof(nameBuf), 0)
    saveMarks()
    say('Позиция сохранена: {B388FF}' .. name)
end

local lastBlip
local cpActive = false

local function has(name)
    return type(_G[name]) == 'function'
end

-- локальная эмуляция серверного RPC (ничего не отправляется на сервер)
local function emulRpc(id, writer)
    local bs = raknetNewBitStream()
    if writer then writer(bs) end
    raknetEmulRpcReceiveBitStream(id, bs)
    raknetDeleteBitStream(bs)
end

local function setWaypoint(m)
    local tag = '{B388FF}' .. m.name

    -- 1) обычная метка на карте
    if has('placeWaypoint') and pcall(placeWaypoint, m.x, m.y, m.z) then
        say('Метка поставлена на карте: ' .. tag)
        return
    end

    -- 2) блип на радаре
    if has('addBlipForCoord') then
        local ok, res = pcall(function()
            if lastBlip then pcall(removeBlip, lastBlip) lastBlip = nil end
            return addBlipForCoord(m.x, m.y, m.z)
        end)
        if ok then
            lastBlip = res
            say('Метка поставлена на радаре: ' .. tag)
            return
        end
    end

    -- 3) красный чекпоинт (SetCheckpoint RPC): виден в мире и на радаре
    if has('raknetEmulRpcReceiveBitStream') and has('raknetNewBitStream') then
        local ok, err = pcall(function()
            if cpActive then emulRpc(37) end -- DisableCheckpoint
            emulRpc(107, function(bs)        -- SetCheckpoint
                raknetBitStreamWriteFloat(bs, m.x)
                raknetBitStreamWriteFloat(bs, m.y)
                raknetBitStreamWriteFloat(bs, m.z)
                raknetBitStreamWriteFloat(bs, 4.0)
            end)
        end)
        if ok then
            cpActive = true
            say('Чекпоинт поставлен: ' .. tag)
            return
        end
        sampAddChatMessage('PosMarks: ' .. tostring(err), -1)
    end

    say(string.format('Метку поставить не вышло. Координаты: %.1f, %.1f, %.1f', m.x, m.y, m.z))
end

local function dist(m)
    local px, py, pz = getCharCoordinates(PLAYER_PED)
    local dx, dy, dz = m.x - px, m.y - py, m.z - pz
    return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- ===== оформление =====
local function applyTheme()
    local s = imgui.GetStyle()
    local c = s.Colors
    local col = imgui.Col

    s.WindowRounding   = 18
    s.ChildRounding    = 14
    s.FrameRounding    = 12
    s.ScrollbarRounding = 12
    s.GrabRounding     = 12
    s.WindowBorderSize = 0
    s.ChildBorderSize  = 0
    s.ScrollbarSize    = 16
    s.WindowPadding    = V2(18, 16)
    s.FramePadding     = V2(12, 10)
    s.ItemSpacing      = V2(10, 12)

    local accent  = V4(0.62, 0.35, 1.00, 1.00)
    local accentH = V4(0.72, 0.48, 1.00, 1.00)
    local accentA = V4(0.50, 0.25, 0.90, 1.00)

    c[col.WindowBg]       = V4(0.075, 0.065, 0.115, 0.97)
    c[col.ChildBg]        = V4(0.11, 0.10, 0.17, 1.00)
    c[col.Text]           = V4(0.95, 0.94, 0.98, 1.00)
    c[col.TextDisabled]   = V4(0.55, 0.53, 0.66, 1.00)
    c[col.Button]         = accent
    c[col.ButtonHovered]  = accentH
    c[col.ButtonActive]   = accentA
    c[col.FrameBg]        = V4(0.16, 0.14, 0.24, 1.00)
    c[col.FrameBgHovered] = V4(0.20, 0.18, 0.30, 1.00)
    c[col.FrameBgActive]  = V4(0.22, 0.19, 0.33, 1.00)
    c[col.Separator]      = V4(0.25, 0.22, 0.36, 1.00)
    c[col.ScrollbarBg]    = V4(0, 0, 0, 0)
    c[col.ScrollbarGrab]  = V4(0.35, 0.28, 0.55, 1.00)
end

imgui.OnInitialize(function()
    imgui.GetIO().IniFilename = nil
    applyTheme()

    -- шрифт с кириллицей
    local io = imgui.GetIO()
    local ranges = io.Fonts:GetGlyphRangesCyrillic()
    local fonts = {
        getWorkingDirectory() .. '/resource/fonts/EagleSans-Regular.ttf',
        getWorkingDirectory() .. '/resource/fonts/arial.ttf',
    }
    for _, p in ipairs(fonts) do
        if doesFileExist(p) then
            io.Fonts:AddFontFromFileTTF(p, 22, nil, ranges)
            break
        end
    end
end)

-- ===== меню =====
imgui.OnFrame(function() return show[0] end, function()
    local sw, sh = getScreenResolution()
    imgui.SetNextWindowPos(V2(sw / 2, sh / 2), imgui.Cond.FirstUseEver, V2(0.5, 0.5))
    imgui.SetNextWindowSize(V2(math.min(sw * 0.8, 760), sh * 0.75), imgui.Cond.FirstUseEver)

    imgui.Begin('##posmarks', show, imgui.WindowFlags.NoTitleBar + imgui.WindowFlags.NoCollapse)

    -- шапка
    imgui.TextColored(V4(0.72, 0.53, 1.0, 1.0), 'МЕТКИ ПОЗИЦИИ')
    imgui.SameLine()
    imgui.TextDisabled('  сохранено: ' .. #marks)
    local closeW = imgui.CalcTextSize('Закрыть').x + 40
    imgui.SameLine(imgui.GetWindowWidth() - closeW - 20)
    if imgui.Button('Закрыть', V2(closeW, 0)) then show[0] = false end
    imgui.Separator()

    -- сохранение
    imgui.PushItemWidth(-1)
    imgui.InputTextWithHint('##name', 'Название (необязательно)', nameBuf, ffi.sizeof(nameBuf))
    imgui.PopItemWidth()
    if imgui.Button('Запомнить позицию', V2(-1, 56)) then addMark() end

    -- список
    imgui.Spacing()
    local footer = (#marks > 0) and 72 or 0
    imgui.BeginChild('##list', V2(0, -footer), true)

    if #marks == 0 then
        imgui.Spacing()
        imgui.TextDisabled('Пока пусто. Встань куда нужно и нажми')
        imgui.TextDisabled('«Запомнить позицию».')
    end

    local remove
    local avail = imgui.GetContentRegionAvail().x
    for i, m in ipairs(marks) do
        imgui.PushIDInt(i)

        imgui.Text(m.name)
        local info = os.date('%d.%m  %H:%M', m.ts)
        if m.int ~= 0 then
            info = info .. '   интерьер ' .. m.int
        else
            info = info .. string.format('   %d м от тебя', dist(m))
        end
        imgui.TextDisabled(info)

        local bw = (avail - 10) / 2
        if imgui.Button('Поставить метку', V2(bw * 1.4, 0)) then setWaypoint(m) end
        imgui.SameLine()
        imgui.PushStyleColor(imgui.Col.Button, V4(0.85, 0.25, 0.35, 1))
        imgui.PushStyleColor(imgui.Col.ButtonHovered, V4(0.95, 0.35, 0.45, 1))
        if imgui.Button('Удалить', V2(-1, 0)) then remove = i end
        imgui.PopStyleColor(2)

        imgui.Separator()
        imgui.PopID()
    end

    if remove then
        table.remove(marks, remove)
        saveMarks()
    end
    imgui.EndChild()

    -- очистка всех
    if #marks > 0 then
        if not confirmClear then
            if imgui.Button('Удалить все', V2(-1, 0)) then confirmClear = true end
        else
            if imgui.Button('Точно удалить все?', V2(-1, 0)) then
                marks = {}
                saveMarks()
                confirmClear = false
            end
        end
    else
        confirmClear = false
    end

    imgui.End()
end)

-- ===== main =====
function main()
    while not isSampAvailable() do wait(100) end
    loadMarks()
    sampRegisterChatCommand('marks', function() show[0] = not show[0] end)
    sampRegisterChatCommand('marksoff', function()
        if cpActive and has('raknetEmulRpcReceiveBitStream') then
            pcall(emulRpc, 37)
            cpActive = false
        end
        if lastBlip and has('removeBlip') then
            pcall(removeBlip, lastBlip)
            lastBlip = nil
        end
        say('Метка убрана.')
    end)
    sampRegisterChatCommand('marksdbg', function()
        local names = { 'placeWaypoint', 'addBlipForCoord', 'raknetNewBitStream',
                        'raknetEmulRpcReceiveBitStream', 'raknetBitStreamWriteFloat' }
        for _, n in ipairs(names) do
            sampAddChatMessage(n .. ': ' .. (has(n) and 'есть' or 'нет'), -1)
        end
    end)
    say('Загружен. Меню: {B388FF}/marks')
    wait(-1)
end
