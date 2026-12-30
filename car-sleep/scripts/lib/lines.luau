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
Input.bind("extra", { "O" })

local DAY = 1440
local TIRED = 180 -- minutes; what it offers first is at least that far away
local ALARMS = { { "morning", 8 * 60 }, { "midday", 12 * 60 }, { "evening", 18 * 60 }, { "night", 0 } }

-- From the right and the lower edge of the screen.
local KEY_X, WORD_X = 54, 80 -- the middle of the keys, the end of the words
local KEY, KEY_ROUND = 28, 5
local CAP = 18.6 -- how high the letters are
local FIRST, STEP = 43, 52 -- the middle of the lowest line, and the next one above it
local PILL_X, PILL_Y, PILL_H, PILL_PAD, PILL_CAP = 32, 269, 50, 20, 18

-- On a controller a button is held for so long, X (on a PlayStation one the square) unless you chose another. A short press stays the game's own.
local HOLD = 0.5
-- A launcher or a helper may press the buttons of a controller for these keys: then it is no controller.
local KEYS = { "F", "SPACE", "X", "W", "A", "S", "D", "E", "Q", "R", "N", "B", "J", "K", "L", "SHIFT", "CTRL", "RETURN", "BACK", "UP", "DOWN", "LEFT", "RIGHT" }
local PADS = { "X", "A", "B", "Y", "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT" }

local SHAPES = { btn_a = true, btn_b = true, btn_x = true, btn_y = true }

local BAR = 204 -- a bit higher than the map in the corner reaches
local WHITE, INK, BLACK = { 249, 249, 249, 1 }, { 6, 6, 8, 1 }, { 0, 0, 0, 1 }
local BOX, MINT = { 38, 38, 46, 0.78 }, { 100, 240, 214, 1 }

return function(Game: any, Night: any, Words: any): any
    local Lines = {}
    local page: any = { blur = false }
    local ped, vehicle: any = nil, nil
    local alarm = 1
    local on_pad = false -- what was used last
    local options: any = nil -- the page of options, while it is open
    local want_options = false
    local told = false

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
    -- The signs of a PlayStation controller; the kit only has those of the Xbox.
    local function shape(button: string, x: number, y: number)
        Draw.shape("circle", x - 13.5, y - 13.5, 27, 27, WHITE)
        if button == "btn_b" then
            Draw.shape("circle", x - 8.5, y - 8.5, 17, 17, INK)
            Draw.shape("circle", x - 6, y - 6, 12, 12, WHITE)
        elseif button == "btn_x" then
            Draw.rect(x - 7.5, y - 7.5, 15, 15, INK)
            Draw.rect(x - 5, y - 5, 10, 10, WHITE)
        elseif button == "btn_y" then
            for i = 0, 8 do
                Draw.rect(x - i * 0.95 - 1.2, y - 8.5 + i * 1.5, 2.4, 2, INK)
                Draw.rect(x + i * 0.95 - 1.2, y - 8.5 + i * 1.5, 2.4, 2, INK)
            end
            Draw.rect(x - 8.8, y + 3.5, 17.6, 2, INK)
        else
            for i = -6, 6 do
                Draw.rect(x + i * 1.1 - 1.7, y + i * 1.1 - 0.7, 3.4, 1.4, INK)
                Draw.rect(x - i * 1.1 - 1.7, y + i * 1.1 - 0.7, 3.4, 1.4, INK)
            end
        end
    end
    local function sony(): boolean
        local signs = Words.get("signs")
        return signs == "playstation" or signs == "auto" and Game.sony()
    end
    -- key: what is written on it; "updown" for the two arrows. button: the same on a controller.
    local function sign(key: string, button: string, middle: number)
        local x, y = Draw.width() - KEY_X, middle
        if Input.device() == "pad" and SHAPES[button] and sony() then
            shape(button, x, y)
            return
        end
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
        local text = if Words.tongue() ~= "en" then string.format("%d:%02d", h, minute % 60)
            else string.format("%d:%02d %s", (h + 11) % 12 + 1, minute % 60, if h < 12 then "am" else "pm")
        local size = Draw.cap_size(PILL_CAP, "plain")
        local w = Draw.measure(text, size, "plain") + PILL_PAD * 2
        local x, y = Draw.width() - PILL_X - w, Draw.height() - (middle or PILL_Y) - PILL_H / 2
        Draw.round_rect(x, y, w, PILL_H, PILL_H / 2, BOX)
        Draw.text(text, x + PILL_PAD, y + (PILL_H - PILL_CAP) / 2, { size = size, face = "plain", color = WHITE, capline = true })
    end

    -- ---------- at the bed ----------

    function Lines.say(text: string) -- a word of words.luau
        pcall(GameUI.hint, Words.of("title"), Words.of(text), 4)
    end

    function Lines.open(me: any, car: any)
        local now = Game.minute()
        if not now or UI.is_open(page) then
            return
        end
        ped, vehicle = me, car
        Input.set_device(if on_pad then "pad" else "keyboard")
        if on_pad and not told then
            told = true
            vise.log(string.format("Four Wheel Motel: a controller, taken as %s through %s", vise.input.pad_type(), vise.input.pad_backend()))
        end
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
        return UI.is_open(page) or options ~= nil and UI.is_open(options)
    end
    function Lines.close()
        if UI.is_open(page) then
            UI.unfocus(page)
        end
        if options and UI.is_open(options) then
            options:close()
        end
        options, want_options = nil, false
    end

    local function show_options()
        local function row(key: string, label: string, names: { string }, values: { string }, more: string?): any
            return UI.choice(Words.of(label), names, table.find(values, Words.get(key)), function(_name: string, i: number)
                Words.set(key, values[i])
            end, { desc = more })
        end
        local auto = "Auto"
        options = UI.page({ title = "Four Wheel Motel", tabs = { { name = Words.of("page"), rows = {
            row("hint", "hint", { Words.of("first"), Words.of("always"), Words.of("never") }, Words.HINTS, Words.of("hint_more")),
            row("signs", "signs", { auto, "Xbox", "PlayStation" }, Words.SIGNS, Words.of("signs_more")),
            row("button", "button", { "X / Square", "A / Cross", "B / Circle", "Y / Triangle" }, Words.BUTTONS, Words.of("button_more")),
            row("key", "key", Words.KEYS, Words.KEYS),
            row("engine", "engine", { Words.of("engine_any"), Words.of("engine_off") }, Words.ENGINES),
            row("tongue", "tongue", { auto, "English", "Español", "Deutsch", "Français", "Italiano", "PT-BR", "Polski" }, Words.TONGUES),
        } } } })
        options:open()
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
        if Input.pressed("extra") then
            want_options = true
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
        line(3, Words.of("alarm"), "updown", "btn_dpad")
        local left, middle = line(2, Words.of(ALARMS[alarm][1]), "Space", "btn_a")
        energy(left - 25, middle)
        line(1, Words.of("options"), "O", "btn_y")
        line(0, Words.of("back"), "Ctrl", "btn_b")
    end

    -- ---------- before and during the night ----------

    local offered = false
    local allowed = false
    function Lines.offer(on: boolean)
        if on and not offered then
            allowed = Words.hints()
            if allowed then
                Words.hinted()
            end
        end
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
        elseif offered and allowed then
            Input.set_device(if on_pad then "pad" else "keyboard")
            line(0, Words.of(if on_pad then "hold" else "sleep"), Words.get("key"), "btn_" .. string.lower(Words.get("button")))
        end
    end)

    -- True once for each press of the key or the button for it, and what wakes you before the time. Asked in every tick; the kit reads no buttons
    -- without a page.
    local function any_key(): boolean
        for _, key in KEYS do
            if vise.input.is_down(key) then
                return true
            end
        end
        return false
    end
    local was: { [string]: boolean } = {}
    local function pressed(name: string, keys: { string }, buttons: { string }): boolean
        local before, down = was[name], false
        for _, key in keys do
            down = down or vise.input.is_down(key)
        end
        for _, button in buttons do
            down = down or vise.input.pad_is_down(button)
        end
        was[name] = down
        return down and before == false
    end
    local held: number? = nil -- since when it is down, nothing after it has done its work or a key was in it
    function Lines.asked(dt: number): boolean
        if pressed("nap", { Words.get("key") }, {}) then
            on_pad = false
            return true
        end
        if not vise.input.pad_is_down(Words.get("button")) then
            held = 0
        elseif held then
            held += dt
            if any_key() then
                held = nil
            elseif held >= HOLD then
                held, on_pad = nil, true
                return true
            end
        end
        return false
    end
    function Lines.enough(): boolean
        return pressed("wake", { "SPACE", "RETURN", "CTRL", "BACK" }, { "A", "B" })
    end
    -- Now and then: whether a controller is used or the keys. Twice in a row, as a button may be let go later than its key.
    local alone = 0
    function Lines.look()
        if any_key() then
            on_pad, alone = false, 0
            return
        end
        local used = math.abs(vise.input.pad_axis("LX")) > 0.4
        for _, button in PADS do
            used = used or vise.input.pad_is_down(button)
        end
        alone = if used then alone + 1 else 0
        on_pad = on_pad or alone > 1
    end
    function Lines.tick(dt: number)
        UI.tick(dt)
        if want_options then
            want_options = false
            show_options()
        end
    end

    return Lines
end
