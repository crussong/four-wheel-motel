local T = require("vise_test")
local make = require("car-sleep/night")

-- One night with a made-up game: what the clock was told.
local function night(from: number, to: number, held: boolean, skip_at: number?): (any, number)
    local g: any = { now = from, days = 0, steps = {}, seen = {} }
    local Game: any = {
        me = function() return "me" end,
        vehicle = function() return "car" end,
        minute = function() return g.now % 1440 end,
        day = function() return (g.now // 1440) end,
        health = function() return 100 end,
        engine = function() return false end,
        drives = function() return true end,
        others = function() return {} end,
        set_engine = function() end,
        set_dark = function() end,
        refresh = function() end,
        clock_held = function() return held end,
        pass = function(m: number) table.insert(g.steps, m) g.now += m end,
        wake_at = function(m: number, tomorrow: boolean)
            if tomorrow then g.now = (g.now // 1440 + 1) * 1440 end
            local set = g.now // 1440 * 1440 + m
            g.back = g.now - set
            g.now = set
        end,
    }
    local Night = make(Game, {
        sleep = function() end, wake = function() end, yawn = function(long) table.insert(g.seen, if long then "yawn" else "small yawn") end,
    }, {
        covered = function() return false end, start = function() table.insert(g.seen, "views") return true end, show = function() return 0 end, stop = function() end,
    }, { play = function(name) table.insert(g.seen, name) end, stop = function() end, shake = function() end }, {
        start = function() end, tick = function() return false end, stop = function(over) g.over = over end,
    }, { start = function() end, tick = function() end, stop = function() end })
    Night.start("me", "car", to)
    local t = 0
    while Night.on() and t < 90 do
        t += 0.03
        if t % 1 < 0.03 then T.wait(1) end -- a script may only do so much at once
        if skip_at and t >= skip_at then Night.skip() end
        Night.tick(0.03)
        local bars = Night.bars()
        if math.abs(bars - (g.bars or 0)) > 0.05 then g.jump = true end
        g.bars = bars
        if bars == 1 then g.covered = (g.covered or 0) + 0.03 end
    end
    return g, t
end

T.test("it ends at the minute that was chosen, on the right day, and never goes back", function()
    for _, c in { { 1320, 360, 1800 }, { 480, 750, 750 }, { 1000, 0, 1440 }, { 1200, 1, 1441 }, { 1000, 1439, 1439 }, { 700, 702, 702 }, { 600, 600, 2040 } } do
        for _, held in { false, true } do
            local g, t = night(c[1], c[2], held)
            T.equal(g.now, c[3], string.format("from %d to %d", c[1], c[2]))
            T.truthy(g.back <= 0, "the clock went back")
            T.truthy(t < 30, "it takes too long")
        end
    end
end)
T.test("beside a clock that is held it takes steps of more than five minutes", function()
    local g = night(1320, 360, true)
    T.truthy(#g.steps > 20)
    for _, s in g.steps do T.truthy(s >= 6) end
end)
T.test("the hours can be passed over", function()
    local g, t = night(1320, 360, false, 11)
    T.equal(g.now, 1800)
    T.truthy(t < 19)
end)
T.test("first the yawn, then the rides, the phone and a small yawn", function()
    T.equal(table.concat(night(1320, 360, false).seen, " "), "yawn views buzz small yawn")
end)
T.test("the bars cover the map from before it gets dark, and come and go softly", function()
    local g = night(1320, 480, false)
    T.equal(g.jump, nil)
    T.equal(g.bars, 0)
    T.truthy(g.covered > 20)
end)
