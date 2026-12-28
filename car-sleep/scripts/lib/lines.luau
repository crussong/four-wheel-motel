--!strict
-- What is on the screen: the lines the game shows at a bed, at the same place, in its letters and with its key signs. The
-- game does not show its own ones to somebody who sits in a vehicle, so they are drawn here. Measured on pictures of the
-- game, for a screen 1080 high.

local UI = require("ui_kit")
local GameUI = require("game_ui")
local Draw, Input = UI.draw, UI.input

Input.bind("up", { "UP" })
Input.bind("down", { "DOWN" })
Input.bind("accept", { "SPACE", "RETURN" })
Input.bind("back", { "CTRL", "BACK" })

local DAY = 1440
local TIRED = 180 -- minutes; what it offers first is at least that far away
local ALARMS = { { "MORNING", 8 * 60 }, { "MIDDAY", 12 * 60 }, { "EVENING", 18 * 60 }, { "NIGHT", 0 } }

-- From the right and the lower edge of the screen.
local KEY_X, WORD_X = 54, 80 -- the middle of the keys, the end of the words
local KEY, KEY_ROUND = 28, 5
local CAP = 18.6 -- how high the letters are
local FIRST, STEP = 43, 52 -- the middle of the lowest line, and the next one above it
local PILL_X, PILL_Y, PILL_H, PILL_PAD, PILL_CAP = 32, 217, 50, 20, 18

local BAR = 204 -- a bit higher than the map in the corner reaches
local WHITE, INK, BLACK = { 249, 249, 249, 1 }, { 6, 6, 8, 1 }, { 0, 0, 0, 1 }
local BOX, MINT = { 38, 38, 46, 0.78 }, { 100, 240, 214, 1 }

return function(Game: any, Night: any): any
    local Lines = {}
    local page: any = { blur = false }
    local ped, vehicle: any = nil, nil
    local alarm = 1

    -- ---------- drawing ----------

    local function words(text: string, right: number, middle: number): number
        local size, top = Draw.cap_size(CAP, "heavy"), middle - CAP / 2
        local o: any = { size = size, face = "heavy", color = BLACK, align = "right", capline = true, tracking = 1.3 }
        for _, d in { { -1.5, -1.5 }, { 1.5, -1.5 }, { -1.5, 1.5 }, { 1.5, 1.5 } } do
            Draw.text(text, right + d[1], top + d[2], o)
        end
        o.color = WHITE
        Draw.text(text, right, top, o)
        return right - Draw.measure(text, size, "heavy", 1.3)
    end
    local function triangle(x: number, tip: number, way: number)
        for i = 0, 5 do
            Draw.rect(x - 1 - i, if way > 0 then tip + i else tip - i - 1, 2 + i * 2, 1.2, INK)
        end
    end
    -- key: what is written on it; "updown" for the two arrows. button: the same on a controller.
    local function sign(key: string, button: string, middle: number)
        local x, y = Draw.width() - KEY_X, middle
        if Input.device() == "pad" and Draw.has_icon(button) then
            local w, h = Draw.button_size(button, 30)
            Draw.icon(button, x - w / 2, y - h / 2, w, h)
            return
        end
        -- its pieces lie over each other, so that no seams show
        local left, top, r = x - KEY / 2, y - KEY / 2, KEY_ROUND
        for _, at in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
            Draw.shape("circle", left + at[1] * (KEY - r * 2), top + at[2] * (KEY - r * 2), r * 2, r * 2, WHITE)
        end
        Draw.rect(left + r, top, KEY - r * 2, KEY, WHITE)
        Draw.rect(left, top + r, KEY, KEY - r * 2, WHITE)
        if key == "updown" then
            triangle(x, y - 9, 1)
            triangle(x, y + 9, -1)
            return
        end
        local cap = if #key == 1 then 15 elseif #key < 5 then 8.4 else 5.4
        Draw.text(key, x, y - cap / 2, { size = Draw.cap_size(cap, "bold"), face = "bold", color = INK, align = "center", capline = true })
    end
    local function line(at: number, text: string, key: string, button: string): (number, number)
        local middle = Draw.height() - FIRST - at * STEP
        sign(key, button, middle)
        return words(text, Draw.width() - WORD_X, middle), middle
    end
    -- The sign for being rested again.
    local function energy(x: number, y: number)
        Draw.shape("circle", x - 15, y - 15, 30, 30, { 10, 12, 16, 0.55 })
        Draw.shape("ring", x - 15, y - 15, 30, 30, MINT)
        -- a flash: two wedges, the upper one leaning to the right
        for i = 0, 8 do
            local k = i / 8
            Draw.rect(x + 2.6 - k * 9.2, y - 9.4 + i * 1.2, 1 + k * 7.6, 1.4, MINT)
            Draw.rect(x - 2 + (1 - k) * 0.6, y - 0.2 + i * 1.2, 8.6 * (1 - k) + 0.8, 1.4, MINT)
        end
    end
    -- middle: how far above the lower edge.
    local function clock(minute: number, middle: number?)
        local h = minute // 60
        local text = string.format("%d:%02d %s", (h + 11) % 12 + 1, minute % 60, if h < 12 then "am" else "pm")
        local size = Draw.cap_size(PILL_CAP, "plain")
        local w = Draw.measure(text, size, "plain") + PILL_PAD * 2
        local x, y = Draw.width() - PILL_X - w, Draw.height() - (middle or PILL_Y) - PILL_H / 2
        Draw.round_rect(x, y, w, PILL_H, PILL_H / 2, BOX)
        Draw.text(text, x + PILL_PAD, y + (PILL_H - PILL_CAP) / 2, { size = size, face = "plain", color = WHITE, capline = true })
    end

    -- ---------- at the bed ----------

    function Lines.say(text: string)
        pcall(GameUI.hint, "Sleep", text, 4)
    end

    function Lines.open(me: any, car: any)
        local now = Game.minute()
        if not now or UI.is_open(page) then
            return
        end
        ped, vehicle = me, car
        local best = DAY * 2
        for i, a in ALARMS do
            local way = Night.length(now, a[2])
            if way >= TIRED and way < best then
                alarm, best = i, way
            end
        end
        UI.focus(page)
    end
    function Lines.is_open(): boolean
        return UI.is_open(page)
    end
    function Lines.close()
        if UI.is_open(page) then
            UI.unfocus(page)
        end
    end

    function page.update(_self: any, _dt: number): boolean
        local me = Game.me()
        if not me or me ~= ped or Game.vehicle(me) ~= vehicle or not Game.stands(vehicle) then
            return false
        end
        local trouble = Game.trouble(me)
        if trouble then
            Lines.say(trouble)
            return false
        end
        if Input.pressed("back") then
            return false
        end
        local way = if Input.pressed("down") then 1 elseif Input.pressed("up") then -1 else 0
        alarm = (alarm - 1 + way) % #ALARMS + 1
        if Input.pressed("accept") then
            Night.start(me, vehicle, ALARMS[alarm][2])
            return false
        end
        return true
    end

    function page.draw(_self: any, _on_top: boolean)
        clock(Game.minute() or 0)
        line(2, "ALARM", "updown", "btn_dpad")
        local left, middle = line(1, "SLEEP UNTIL " .. ALARMS[alarm][1], "Space", "btn_a")
        energy(left - 25, middle)
        line(0, "BACK", "Ctrl", "btn_b")
    end

    -- ---------- before and during the night ----------

    local offered = false
    function Lines.offer(on: boolean)
        offered = on
    end
    UI.hud(function(_dt: number)
        local dark = Night.dark()
        if dark > 0 then
            Draw.rect(-4, -4, Draw.width() + 8, Draw.height() + 8, { 0, 0, 0, dark })
        end
        local bar = Night.bars() * BAR
        if bar > 0 then
            Draw.rect(-4, -4, Draw.width() + 8, bar + 4, BLACK)
            Draw.rect(-4, Draw.height() - bar, Draw.width() + 8, bar + 4, BLACK)
        end
        local minute = Night.passing()
        if minute then
            clock(minute, BAR / 2)
        elseif offered then
            line(0, "SLEEP", "N", "")
        end
    end)

    -- True once for each press: N, and what wakes you before the time. Asked in every tick; the kit reads no buttons without
    -- a page.
    local was: { [string]: boolean } = {}
    local function pressed(name: string, keys: { string }): boolean
        local before, down = was[name], false
        for _, key in keys do
            down = down or vise.input.is_down(key)
        end
        was[name] = down
        return down and before == false
    end
    function Lines.asked(): boolean
        return pressed("nap", { "N" })
    end
    function Lines.enough(): boolean
        return pressed("wake", { "SPACE", "RETURN", "CTRL", "BACK" })
    end
    function Lines.tick(dt: number)
        UI.tick(dt)
    end

    return Lines
end
