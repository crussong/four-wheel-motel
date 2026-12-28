--!strict
-- Getting the vehicle ready for the night: the light inside, windows and roof closed, and in the morning the roof open again.

local LIGHT_ON, LIGHT_OFF = 0.3, 4.6 -- seconds
local WINDOWS, NEXT = 0.9, 0.45 -- the first one goes up, and the others after it
local SHUT = 1.6 -- before that nobody asks whether the roof is up
local MOST = 5.6 -- seconds the engine stays on for the roof at most
local CLOSED, OPENED = 0, 2
local DAWN, DUSK = 6 * 60 + 30, 19 * 60

return function(Game: any): any
    local Evening = {}
    local n: any = nil

    function Evening.start(vehicle: any, minute: number)
        local roof = Game.roof(vehicle)
        n = { vehicle = vehicle, dark = minute < DAWN or minute >= DUSK, window = 0, open = roof ~= nil and roof ~= CLOSED, was_open = roof == OPENED }
        if n.open then
            Game.set_roof(vehicle, false)
        end
    end

    -- t: seconds since then. True as long as the engine is still needed.
    function Evening.tick(t: number): boolean
        if not n then
            return false
        end
        if n.dark and not n.lit and t >= LIGHT_ON then
            n.lit = true
            Game.set_light(n.vehicle, true)
        end
        if n.lit and not n.out and t >= LIGHT_OFF then
            n.out = true
            Game.set_light(n.vehicle, false)
        end
        if n.window < 4 and t >= WINDOWS + n.window * NEXT then
            Game.close_window(n.vehicle, n.window)
            n.window += 1
        end
        return t < SHUT or (n.open and t < MOST and Game.roof(n.vehicle) ~= CLOSED)
    end

    -- over: the night went by as it should; else only what must not stay is put back.
    function Evening.stop(over: boolean)
        if not n then
            return
        end
        if n.lit and not n.out then
            Game.set_light(n.vehicle, false)
        end
        if over and n.was_open and Game.rain() < 0.05 then
            Game.set_roof(n.vehicle, true)
        end
        n = nil
    end

    return Evening
end
