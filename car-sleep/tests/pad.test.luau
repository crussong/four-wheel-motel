local T = require("vise_test")
local UI = require("ui_kit")

local started = 0
local Night = {
    length = function(a, b) return (b - a) % 1440 end, dark = function() return 0 end, bars = function() return 0 end,
    passing = function() return nil end, start = function() started += 1 end,
}
local sony = false
local Game = {
    sony = function() return sony end,
    me = function() return "me" end, vehicle = function() return "car" end, stands = function() return true end,
    trouble = function() return nil end, minute = function() return 1035 end,
}
local Lines = require("car-sleep/lines")(Game, Night, require("car-sleep/words"))
local asked, enough, since = 0, 0, 0
vise.on_tick(function(dt)
    since += dt
    if since > 0.25 then
        since = 0
        Lines.look()
    end
    Lines.tick(dt)
    if Lines.asked(dt) then
        asked += 1
        Lines.open("me", "car")
    end
    if Lines.enough() then enough += 1 end
end)

T.test("X held on a controller opens the lines once, a short press does not", function()
    T.pad_hold("X") T.wait(250) T.pad_release("X") T.wait(100)
    T.equal(asked, 0)
    T.pad_hold("X") T.wait(1500)
    T.equal(asked, 1)
    T.truthy(Lines.is_open())
    T.equal(UI.input.device(), "pad")
    T.pad_release("X") T.wait(100)
end)
T.test("the pad's buttons choose and start", function()
    T.pad_press("DPAD_DOWN") T.wait(100)
    T.truthy(Lines.is_open())
    T.pad_press("A") T.wait(100)
    T.equal(started, 1)
    T.equal(Lines.is_open(), false)
end)
T.test("B goes back", function()
    Lines.open("me", "car") T.wait(100)
    T.pad_press("B") T.wait(100)
    T.equal(Lines.is_open(), false)
    T.equal(started, 1)
end)
T.test("A wakes you", function()
    local before = enough
    T.pad_press("A") T.wait(100)
    T.equal(enough, before + 1)
end)
T.test("a key that presses X as well does not open them", function()
    local before = asked
    T.hold("F") T.pad_hold("X") T.wait(1000)
    T.release("F") T.wait(1000)
    T.equal(asked, before)
    T.pad_release("X") T.wait(100)
end)
T.test("N opens them, and then the keys are shown", function()
    local before = asked
    T.press("N") T.wait(100)
    T.equal(asked, before + 1)
    T.equal(UI.input.device(), "keyboard")
    Lines.close()
end)
T.test("a PlayStation controller gets its own signs", function()
    UI.draw.use("record") UI.draw.set_screen(1920, 1080)
    local function signs(): number
        Lines.open("me", "car") UI.input.set_device("pad") T.wait(400)
        local n = #UI.draw.state.record
        Lines.close() T.wait(400)
        return n
    end
    T.pad_press("DPAD_LEFT") Lines.look()
    local xbox = signs()
    sony = true
    local own = signs()
    T.truthy(own > xbox, "the same signs")
    T.truthy(own < 300, "too many pieces")
end)
T.test("another button and another key", function()
    local Words = require("car-sleep/words")
    Words.set("button", "A") Words.set("key", "K")
    local before = asked
    T.pad_hold("X") T.wait(1000) T.pad_release("X") T.press("N") T.wait(200)
    T.equal(asked, before)
    T.pad_hold("A") T.wait(1000)
    T.equal(asked, before + 1) T.truthy(Lines.is_open(), "chosen by the press that opened it") T.equal(started, 1)
    T.pad_release("A") Lines.close() T.wait(100)
    T.press("K") T.wait(100) T.equal(asked, before + 2)
    Lines.close() Words.set("button", "X") Words.set("key", "N")
end)
T.test("the options open from the lines and are kept", function()
    local Words = require("car-sleep/words")
    sony = false
    Lines.open("me", "car") T.wait(100)
    T.press("O") T.wait(300)
    T.truthy(Lines.is_open(), "the page did not open")
    T.press("RIGHT") T.wait(200)
    T.equal(Words.get("hint"), "always")
    T.press("DOWN") T.wait(200) T.press("LEFT") T.wait(200)
    T.equal(Words.get("signs"), "playstation")
    T.press("BACK") T.wait(600)
    T.equal(Lines.is_open(), false)
    T.equal(started, 1)
end)
T.test("the hint comes five times, always or never", function()
    local Words = require("car-sleep/words")
    local function times(): number
        local n = 0
        for _ = 1, 8 do
            if Words.hints() then n += 1 end
            Lines.offer(true) Lines.offer(false)
        end
        return n
    end
    Words.set("hint", "never") T.equal(times(), 0)
    Words.set("hint", "first") T.equal(times(), 5)
    Words.set("hint", "always") T.equal(times(), 8)
    Words.set("hint", "first") T.equal(times(), 0)
end)
T.test("the game's language is taken, or the chosen one", function()
    local Words = require("car-sleep/words")
    Words.set("tongue", "en") T.equal(Words.of("sleep"), "SLEEP")
    Words.set("tongue", "de") T.equal(Words.of("morning"), "SCHLAFEN BIS 8:00")
end)
T.test("every language has every word, in letters that can be drawn", function()
    local Words = require("car-sleep/words")
    local keys = { "sleep", "hold", "alarm", "options", "back", "morning", "midday", "evening", "night", "page", "hint", "hint_more",
        "always", "first", "never", "signs", "signs_more", "tongue", "button", "button_more", "key", "engine", "engine_any", "engine_off" }
    for _, tongue in Words.TONGUES do
        Words.set("tongue", tongue)
        for _, key in { "title", "cops", "mission" } do
            T.equal(type(Words.of(key)), "string")
        end
        for _, key in keys do
            local word = Words.of(key)
            T.equal(type(word), "string", tongue .. " " .. key)
            for _, c in { "é", "è", "à", "ç", "ö", "ü", "ä", "ñ" } do
                word = string.gsub(word, c, "")
            end
            T.equal(string.find(word, "[\128-\255]"), nil, tongue .. " " .. key)
        end
    end
    Words.set("tongue", "auto")
end)
