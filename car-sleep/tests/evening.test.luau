local T = require("vise_test")
local make = require("car-sleep/evening")

local function park(roof: number?, minute: number, rain: number?, frames: number?): ({ string }, any)
    local did: { string } = {}
    local state = roof
    local e = make({
        roof = function() return state end,
        set_roof = function(_, open) table.insert(did, if open then "open" else "shut") end,
        close_window = function(_, w) table.insert(did, "w" .. w) end,
        set_light = function(_, on) table.insert(did, if on then "light" else "dark") end,
        rain = function() return rain or 0 end,
    })
    e.start("car", minute)
    local engine = 0
    for i = 1, frames or 80 do
        if e.tick(i / 10) then engine = i / 10 end
        if i == 40 and state then state = 0 end
    end
    e.stop(frames == nil)
    return did, engine
end

T.test("at night there is light until the windows are up", function()
    local did, engine = park(nil, 1380)
    T.equal(table.concat(did, " "), "light w0 w1 w2 w3 dark")
    T.truthy(engine < 1.7)
end)
T.test("by day without the light", function()
    T.equal(table.concat(park(nil, 720), " "), "w0 w1 w2 w3")
end)
T.test("an open roof closes with the engine on and opens again in the morning", function()
    local did, engine = park(2, 720)
    T.equal(did[1], "shut")
    T.equal(did[#did], "open")
    T.truthy(engine > 3.8 and engine < 4.2)
end)
T.test("not in the rain, and not when you are torn out of your sleep", function()
    T.equal(table.concat(park(2, 720, 0.5), " "), "shut w0 w1 w2 w3")
    T.equal(table.concat(park(2, 1380, 0, 10), " "), "shut light w0 dark")
end)
T.test("a closed roof stays as it is", function()
    T.equal(table.concat(park(0, 720), " "), "w0 w1 w2 w3")
end)

T.test("rain is heard as loud as it falls, and not under a roof", function()
    local level, heard = 0.25, {}
    local rain = require("car-sleep/rain")({ rain = function() return level end, is_boat = function() return false end }, {
        play = function(name, volume) table.insert(heard, name) level = 0 T.near(volume, 0.2, 0.001) end,
    })
    rain.start("car", false)
    for _ = 1, 50 do rain.tick(0.1) end
    T.equal(table.concat(heard, " "), "rain1", "it stopped raining")
    level = 0.25
    rain.start("car", true)
    for _ = 1, 50 do rain.tick(0.1) end
    T.equal(#heard, 1)
end)
