--!strict
-- Four Wheel Motel: sleeping in a vehicle as in your own bed. Stop, press N (on a controller hold X; both can be changed), set the alarm; a yawn,
-- it gets dark, the hours go by, the phone buzzes and you wake up rested. It does not save the game.

local Game = require("@/game")
local Pose = require("@/pose")
local Sound = require("@/sound")
local Night = require("@/night")(Game, Pose, require("@/views"), Sound, require("@/evening")(Game), require("@/rain")(Game, Sound))
local Words = require("@/words")
local Lines = require("@/lines")(Game, Night, Words)

local LOOK_EVERY = 0.25 -- seconds
local PARKED = 2.5 -- seconds a vehicle stands before the line comes
local SHOWN = 8 -- seconds it stays; the key works as long as you stand there
local REST = 0.35 -- seconds the buttons are held back afterwards, so that the last press does nothing in the game

local since, stood, rest = 0, 0, 0
local me, car: any = nil, nil

local function look()
    me = if Game.minute() then Game.me() else nil
    local now = if me then Game.vehicle(me) else nil
    if now ~= car or not now or not Game.stands(now) or Words.get("engine") == "off" and Game.engine(now) then
        stood = 0
    end
    car = now
end

vise.on_tick(function(dt: number)
    since += dt
    if car then
        stood += dt
    end
    if since >= LOOK_EVERY then
        since = 0
        look()
        Lines.look()
    end
    local parked = car ~= nil and stood > LOOK_EVERY * 2 and not Night.on() and not Lines.is_open()
    Lines.offer(parked and stood > PARKED and stood < PARKED + SHOWN)
    Lines.tick(dt)
    if Lines.asked(dt) and parked and me then
        local trouble = Game.trouble(me)
        if trouble then
            Lines.say(trouble)
        else
            Lines.open(me, car)
        end
    end
    if Lines.enough() then
        Night.skip()
    end
    Pose.tick(dt)
    Night.tick(dt)
    if Night.on() or Lines.is_open() then
        rest = REST
    else
        rest -= dt
    end
    if rest > 0 then
        Game.hands_off()
    end
end)

vise.on_unload(function()
    Lines.close()
    Night.stop("the mod was switched off")
end)
