---@diagnostic disable: undefined-global, lowercase-global

script_author("elyrin")
script_name("Auto-Taxi-Order")
script_properties("work-in-pause")

local json = require("dkjson")
local sampev = require("samp.events")
local imgui = require("mimgui")
local encoding = require("encoding")
encoding.default = "CP1251"
local u8 = encoding.UTF8

local state = false
local work = false

local settingsWindow = imgui.new.bool(false)
local timerCEF = {imgui.new.int(0), imgui.new.int(0)}
local timerDialog = {imgui.new.int(0), imgui.new.int(0)}

local configPath = getWorkingDirectory() .. "\\config\\Auto-Taxi-Order.json"

local saveConfig = function ()
    local data = {
        timerCEF = {timerCEF[1][0], timerCEF[2][0]},
        timerDialog = {timerDialog[1][0], timerDialog[2][0]},
        work = work
    }

    local file = io.open(configPath, "w")

    if file then
        file:write(json.encode(data, { indent = true }))
        file:close()
    end
end

local loadConfig = function ()
    local file = io.open(configPath, "r")

    if file then
        local content = file:read("*a")
        file:close()

        local ok, parsed = pcall(json.decode, content)

        if ok and parsed then
            timerCEF = {imgui.new.int(parsed.timerCEF[1]), imgui.new.int(parsed.timerCEF[2])}
            timerDialog = {imgui.new.int(parsed.timerDialog[1]), imgui.new.int(parsed.timerDialog[2])}
            work = parsed.work
        end
    end
end

local sendATOMessage = function (text)
    return sampAddChatMessage(string.format("[%s]: {FFFFFF}%s", thisScript().name, text), 0x880808)
end

local DarkTheme = function ()
    imgui.SwitchContext()
    local style = imgui.GetStyle()
    local colors = style.Colors

    style.WindowPadding                      = imgui.ImVec2(12, 12)
    style.FramePadding                       = imgui.ImVec2(8, 6)
    style.ItemSpacing                        = imgui.ImVec2(8, 8)
    style.WindowRounding                     = 8.0
    style.ChildRounding                      = 4.0
    style.FrameRounding                      = 4.0
    style.PopupRounding                      = 6.0
    style.ScrollbarRounding                  = 6.0
    style.GrabRounding                       = 4.0
    style.TabRounding                        = 4.0
    style.WindowBorderSize                   = 1.0
    style.ChildBorderSize                    = 2.0
    style.PopupBorderSize                    = 1.0
    style.FrameBorderSize                    = 0.0

    colors[imgui.Col.Text]                   = imgui.ImVec4(0.95, 0.95, 0.95, 1.00)
    colors[imgui.Col.TextDisabled]           = imgui.ImVec4(0.60, 0.60, 0.60, 1.00)
    colors[imgui.Col.WindowBg]               = imgui.ImVec4(0.04, 0.04, 0.04, 1.00)
    colors[imgui.Col.ChildBg]                = imgui.ImVec4(0.03, 0.03, 0.03, 1.00)
    colors[imgui.Col.PopupBg]                = imgui.ImVec4(0.04, 0.04, 0.04, 0.98)
    colors[imgui.Col.Border]                 = imgui.ImVec4(0.12, 0.12, 0.12, 1.00)
    colors[imgui.Col.BorderShadow]           = imgui.ImVec4(0.00, 0.00, 0.00, 0.00)
    colors[imgui.Col.FrameBg]                = imgui.ImVec4(0.08, 0.08, 0.08, 1.00)
    colors[imgui.Col.FrameBgHovered]         = imgui.ImVec4(0.12, 0.12, 0.12, 1.00)
    colors[imgui.Col.FrameBgActive]          = imgui.ImVec4(0.25, 0.25, 0.25, 1.00)
    colors[imgui.Col.TitleBg]                = imgui.ImVec4(0.04, 0.04, 0.04, 1.00)
    colors[imgui.Col.TitleBgActive]          = imgui.ImVec4(0.04, 0.04, 0.04, 1.00)
    colors[imgui.Col.TitleBgCollapsed]       = imgui.ImVec4(0.04, 0.04, 0.04, 1.00)
    colors[imgui.Col.MenuBarBg]              = imgui.ImVec4(0.03, 0.03, 0.03, 1.00)
    colors[imgui.Col.ScrollbarBg]            = imgui.ImVec4(0.02, 0.02, 0.02, 1.00)
    colors[imgui.Col.ScrollbarGrab]          = imgui.ImVec4(0.15, 0.15, 0.15, 1.00)
    colors[imgui.Col.ScrollbarGrabHovered]   = imgui.ImVec4(0.25, 0.25, 0.25, 1.00)
    colors[imgui.Col.ScrollbarGrabActive]    = imgui.ImVec4(0.35, 0.35, 0.35, 1.00)
    colors[imgui.Col.CheckMark]              = imgui.ImVec4(0.95, 0.95, 0.95, 1.00)
    colors[imgui.Col.SliderGrab]             = imgui.ImVec4(0.20, 0.20, 0.20, 1.00)
    colors[imgui.Col.SliderGrabActive]       = imgui.ImVec4(0.35, 0.35, 0.35, 1.00)
    colors[imgui.Col.Button]                 = imgui.ImVec4(0.08, 0.08, 0.08, 1.00)
    colors[imgui.Col.ButtonHovered]          = imgui.ImVec4(0.15, 0.15, 0.15, 1.00)
    colors[imgui.Col.ButtonActive]           = imgui.ImVec4(0.25, 0.25, 0.25, 1.00)
    colors[imgui.Col.Header]                 = imgui.ImVec4(0.08, 0.08, 0.08, 1.00)
    colors[imgui.Col.HeaderHovered]          = imgui.ImVec4(0.15, 0.15, 0.15, 1.00)
    colors[imgui.Col.HeaderActive]           = imgui.ImVec4(0.25, 0.25, 0.25, 1.00)
    colors[imgui.Col.Separator]              = imgui.ImVec4(0.15, 0.15, 0.15, 1.00)
    colors[imgui.Col.SeparatorHovered]       = imgui.ImVec4(0.25, 0.25, 0.25, 1.00)
    colors[imgui.Col.SeparatorActive]        = imgui.ImVec4(0.35, 0.35, 0.35, 1.00)
    colors[imgui.Col.ResizeGrip]             = imgui.ImVec4(0.15, 0.15, 0.15, 0.50)
    colors[imgui.Col.ResizeGripHovered]      = imgui.ImVec4(0.25, 0.25, 0.25, 0.80)
    colors[imgui.Col.ResizeGripActive]       = imgui.ImVec4(0.35, 0.35, 0.35, 1.00)
    colors[imgui.Col.Tab]                    = imgui.ImVec4(0.05, 0.05, 0.05, 1.00)
    colors[imgui.Col.TabHovered]             = imgui.ImVec4(0.15, 0.15, 0.15, 1.00)
    colors[imgui.Col.TabActive]              = imgui.ImVec4(0.20, 0.20, 0.20, 1.00)
    colors[imgui.Col.TabUnfocused]           = imgui.ImVec4(0.02, 0.02, 0.02, 1.00)
    colors[imgui.Col.TabUnfocusedActive]     = imgui.ImVec4(0.05, 0.05, 0.05, 1.00)
    colors[imgui.Col.TextSelectedBg]         = imgui.ImVec4(0.30, 0.30, 0.30, 0.50)
    colors[imgui.Col.NavHighlight]           = imgui.ImVec4(0.40, 0.40, 0.40, 1.00)
    colors[imgui.Col.ModalWindowDimBg]       = imgui.ImVec4(0.00, 0.00, 0.00, 0.70)
end

imgui.OnInitialize(function ()
    DarkTheme()

    imgui.GetIO().IniFilename = nil
end)

imgui.OnFrame(
    function() return settingsWindow[0] end,
    function()
        local resX, resY = getScreenResolution()
        local sizeX, sizeY = 300, 340
        imgui.SetNextWindowPos(imgui.ImVec2(resX / 2, resY / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
        imgui.SetNextWindowSize(imgui.ImVec2(sizeX, sizeY), imgui.Cond.FirstUseEver)
        if imgui.Begin(thisScript().name, settingsWindow, imgui.WindowFlags.NoCollapse + imgui.WindowFlags.NoResize + imgui.WindowFlags.NoScrollbar) then
            imgui.Text(u8("Принятие заказа в телефоне:"))

            imgui.Separator()

            imgui.Text(u8("От:"))

            imgui.PushItemWidth(-1)
            if imgui.InputInt("##ATOCEF_Input_From", timerCEF[1]) then
                saveConfig()
            end
            imgui.PopItemWidth()

            imgui.Text(u8("До:"))

            imgui.PushItemWidth(-1)
            if imgui.InputInt("##ATOCEF_Input_To", timerCEF[2]) then
                saveConfig()
            end
            imgui.PopItemWidth()

            imgui.Separator()

            imgui.Text(u8("Принятие заказа в диалоге:"))

            imgui.Separator()

            imgui.Text(u8("От:"))

            imgui.PushItemWidth(-1)
            if imgui.InputInt("##ATODialog_Input_From", timerDialog[1]) then
                saveConfig()
            end
            imgui.PopItemWidth()

            imgui.Text(u8("До:"))

            imgui.PushItemWidth(-1)
            if imgui.InputInt("##ATODialog_Input_To", timerDialog[2]) then
                saveConfig()
            end
            imgui.PopItemWidth()

            imgui.End()
        end
    end
)

local sendcef = function (code)
    local bs = raknetNewBitStream()
    raknetBitStreamWriteInt8(bs, 220)
    raknetBitStreamWriteInt8(bs, 18)
    raknetBitStreamWriteInt8(bs, #code)
    raknetBitStreamWriteInt8(bs, 0)

    for i = 1, #code do
        raknetBitStreamWriteInt8(bs, code:byte(i))
    end

    for _ = 1, 4 do
        raknetBitStreamWriteInt8(bs, 0)
    end

    raknetSendBitStream(bs)
    raknetDeleteBitStream(bs)
end

onReceivePacket = function (id, bs)
    if id == 220 then
        raknetBitStreamReadInt8(bs)
        if raknetBitStreamReadInt8(bs) == 17 then
            raknetBitStreamReadInt32(bs)
            local length = raknetBitStreamReadInt16(bs)
            local encoded = raknetBitStreamReadInt8(bs)
            if length > 0 then
                local text = (encoded ~= 0) and raknetBitStreamDecodeString(bs, length + encoded) or raknetBitStreamReadString(bs, length)
                local event, data = text:match("window%.executeEvent%(\'(.+)\',%s*`%[(.+)%]`%);")

                if work and not state and event == "event.arizonaDriver.initializeOrders" then
                    lua_thread.create(function ()
                        state = true

                        local orders = json.decode(data)
                        local random_order = math.random(1, #orders)

                        wait(math.random(timerCEF[1][0], timerCEF[2][0]))

                        sendcef("pickOrderWorker|" .. orders[random_order]["id"])
                    end)
                end
            end
        end
    end
end

sampev.onShowDialog = function (dialogId, style, title, button1, button2, text)
    if work and state and title:find("Подтверждение") then
        lua_thread.create(function ()
            wait(math.random(timerDialog[1][0], timerDialog[2][0]))
            sampSendDialogResponse(dialogId, 1, 0, "")
            state = false
        end)

        return false
    end
end

function main()
    while not isSampAvailable() do wait(0) end

    loadConfig()
    saveConfig()

    sendATOMessage("Скрипт на авто-ловлю заказов на такси инициализирован!")
    sendATOMessage(string.format("Работоспособность скрипта на данный момент: %s{FFFFFF}!", work and "{32CD32}включена" or "{880808}отключена"))

    sampRegisterChatCommand("aot", function()
        work = not work
        saveConfig()

        sendATOMessage(string.format("Скрипт %s{FFFFFF}!", work and "{32CD32}включён" or "{880808}отключён"))

        if work then
            sendATOMessage("Чтобы скрипт правильно заработал - телефон с заказами нужно держать открытым!")
            sendATOMessage("Если телефон закрыт - скрипт не сможет автоматически принимать заказы.")
        end
    end)

    sampRegisterChatCommand("aot_menu", function()
        settingsWindow[0] = not settingsWindow[0]
    end)

    while true do wait(0) end
end