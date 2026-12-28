--!strict
-- A night in the vehicle, step by step: a yawn, it gets dark, the hours go by, the phone buzzes, it gets light again and one
-- more yawn.

local DAY = 1440
local YAWN, DUSK, CLOSE = 0.5, 6, 8.6 -- seconds until the yawn, until it gets dark, and until it is
local PEEK = 1.1 -- seconds until you see something of the night, and at the end no more
local HOUR = 1.1 -- seconds an hour takes, within
local SHORTEST, LONGEST = 6, 13.5
local RINGS, RINGING = 0.4, 2.6 -- the phone buzzes from then on, and you open your eyes
local BARS = 1.8 -- seconds the black bars take to come and to go
local OPEN, STRETCH = 2.2, 3.6 -- seconds until it is light, and until you have the wheel again
local HURT = 5 -- health lost that wakes you, less is no more than a scratch
local LAST = 3 -- minutes kept for the end, so that the clock, which runs on by itself, is never set back
local LAST_HELD, STEP_HELD = 8, 6 -- the same, and the minutes at once, while the clock is held, see Game.clock_held

local function soft(t: number): number
    t = math.clamp(t, 0, 1)
    return t * t * (3 - 2 * t)
end

-- Pose: how one sits there. Views: the rides of the camera. Sound: what one hears. Evening: the vehicle gets ready. Rain:
-- on the roof.
return function(Game: any, Pose: any, Views: any, Sound: any, Evening: any, Rain: any): any
    local Night = {}
    local n: any = nil

    -- Minutes from one time of day to the next time it is the other.
    function Night.length(from: number, to: number): number
        local way = (to - from) % DAY
        return if way == 0 then DAY else way
    end

    function Night.on(): boolean
        return n ~= nil
    end
    -- How dark it is, 0 to 1.
    function Night.dark(): number
        return if n then n.dark else 0
    end
    -- How far the black bars above and below have come in, 0 to 1. They cover the map in the corner: the game has no call
    -- that is known to take it away.
    function Night.bars(): number
        if not n then
            return 0
        end
        return if n.state == "closing" then soft(n.t / BARS) elseif n.state == "waking" then 1 - soft((n.t - OPEN / 2) / BARS) else 1
    end
    -- The minute of the day while the hours go by.
    function Night.passing(): number?
        if n and n.state == "hours" then
            return (n.from + n.gone) % DAY
        elseif n and n.state == "alarm" then
            return n.to
        end
        return nil
    end

    local function go(state: string)
        n.state, n.t = state, 0
    end

    function Night.start(ped: any, vehicle: any, to: number): boolean
        local from = Game.minute()
        if n or not from then
            return false
        end
        local long = Night.length(from, to)
        n = {
            ped = ped, vehicle = vehicle, from = from, to = to, long = long, day = Game.day(),
            state = "closing", t = 0, dark = 0, gone = 0, health = Game.health(ped),
            engine = Game.engine(vehicle), driver = Game.drives(ped, vehicle),
            lasts = math.clamp(long / 60 * HOUR, SHORTEST, LONGEST),
        }
        Pose.sleep(ped, if n.driver then "front_left" else "front_right")
        if n.driver then
            Evening.start(vehicle, from)
            for _, other in Game.others(vehicle) do
                Pose.sleep(other.ped, other.seat)
            end
        end
        Rain.start(vehicle, Views.covered(vehicle))
        vise.log(string.format("Four Wheel Motel: asleep at %02d:%02d until %02d:%02d", from // 60, from % 60, to // 60, to % 60))
        return true
    end

    -- Everything as it was. ped and vehicle may be gone.
    local function up(over: boolean)
        Views.stop()
        Rain.stop()
        Evening.stop(over)
        Pose.wake()
        if n.driver then
            Game.set_dark(n.vehicle, false)
            if n.engine then
                Game.set_engine(n.vehicle, true)
            end
        end
    end
    function Night.stop(why: string?)
        if n then
            if n.state ~= "waking" then
                up(false)
            end
            Sound.stop()
            n = nil
            vise.log("Four Wheel Motel: woken up" .. (if why then ", " .. why else ""))
        end
    end

    -- The rest of the night at once.
    function Night.skip()
        if n and n.state == "hours" and n.t < n.lasts - PEEK then
            n.skipped = true
        end
    end

    local function slept()
        local now = Game.minute()
        local over = n.from + n.long >= DAY
        Game.wake_at(n.to, over and now ~= n.to and Game.day() == n.day)
        Game.refresh(n.ped)
    end

    local steps: { [string]: (number) -> () } = {
        closing = function(_dt: number)
            local busy = Evening.tick(n.t)
            if n.driver and not busy and not n.off then
                n.off = true
                Game.set_engine(n.vehicle, false)
                Game.set_dark(n.vehicle, true)
            end
            if n.t >= YAWN and not n.yawned then
                n.yawned = true
                Pose.yawn(true)
            end
            n.dark = soft((n.t - DUSK) / (CLOSE - DUSK - 0.4))
            if n.t >= CLOSE then
                n.views = Views.start(n.vehicle, n.lasts)
                go("hours")
            end
        end,
        hours = function(dt: number)
            if n.skipped then
                n.dark = math.min(n.dark + dt / 0.6, 1)
            else
                n.dark = math.max(1 - soft(n.t / PEEK), soft((n.t - n.lasts + PEEK) / (PEEK - 0.1)), if n.views then Views.show(n.t) else 0)
            end
            local k = if n.skipped and n.dark >= 1 then 1 else n.t / n.lasts
            local held = Game.clock_held()
            local all = math.max(n.long - (if held then LAST_HELD else LAST), 0)
            local want = math.floor(all * soft(k) + 0.5) - n.gone
            if want > 0 and (not held or want >= STEP_HELD) then
                n.gone += want
                Game.pass(want)
            end
            if k >= 1 then
                Views.stop()
                slept()
                go("alarm")
            end
        end,
        alarm = function(_dt: number)
            n.dark = 1
            if n.t >= RINGS and not n.rung then
                n.rung = true
                Sound.play("buzz", 0.45)
                Sound.shake(2000)
            end
            if n.t >= RINGING then
                up(true)
                go("waking")
            end
        end,
        waking = function(_dt: number)
            n.dark = 1 - soft(n.t / OPEN)
            if n.t >= 0.9 and not n.stretched then
                n.stretched = true
                Pose.yawn(false)
            end
            if n.t >= STRETCH then
                n = nil
                vise.log("Four Wheel Motel: awake and rested")
            end
        end,
    }

    function Night.tick(dt: number)
        if not n then
            return
        end
        n.t += dt
        local me = Game.me()
        if me == nil or me ~= n.ped or Game.vehicle(me) == nil then
            Night.stop("you are not in there any more")
            return
        end
        local health = Game.health(me)
        if n.state ~= "waking" and health and n.health and health <= n.health - HURT then
            Night.stop(string.format("somebody hurt you, health %d of %d", health, n.health))
            return
        end
        n.health = math.max(health or 0, n.health or 0)
        Rain.tick(dt)
        steps[n.state](dt)
    end

    return Night
end
