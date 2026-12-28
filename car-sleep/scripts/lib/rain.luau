--!strict
-- Rain on the roof, while you lie under it: short pieces of sound that go over into each other, each as loud as it rains.

local EACH = 2 -- seconds until the next piece begins, half of what one lasts
local LOUD = 0.4
local PIECES = 3

return function(Game: any, Sound: any): any
    local Rain = {}
    local on, since, piece = false, 0, 0

    function Rain.start(vehicle: any, covered: boolean)
        on, since = not covered and not Game.is_boat(vehicle), EACH
    end
    function Rain.tick(dt: number)
        if not on then
            return
        end
        since += dt
        if since >= EACH then
            since = 0
            local much = math.clamp(Game.rain(), 0, 1)
            if much > 0.03 then
                piece = piece % PIECES + 1
                Sound.play("rain" .. piece, LOUD * math.sqrt(much))
            end
        end
    end
    -- What is still playing fades out by itself.
    function Rain.stop()
        on = false
    end

    return Rain
end
