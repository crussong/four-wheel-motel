--!strict
-- How one yawns, sinks into the seat and hangs there asleep, with the game's own clips. The one for the body is made for
-- the seats of a vehicle: passing out in one, played slowly. Without the clips you just sit there, the night goes by all
-- the same.

local Pose = {}

local SEAT = "gameplay@vehicles@car@in_seat@standard@default@%s@normal@reactions@crash_reaction@unconscious"
local SINK = "reaction_01" -- 2.5 seconds, its last picture is held
local RATE = 0.45 -- slowly, as if you made yourself comfortable
local FACE = "face@face_human@gen_male@oneshots" -- the only one in the game with a yawn, for her as well
local FIRST = 2.6 -- seconds kept for the yawn before
local LATER = 1.1 -- seconds each of the others yawns after the one before; it is catching
local COMES = 6 -- seconds the clips may take to be there

local all: { any } = {}

local function try(name: string, signature: string, ...: any): any
    local ok, answer = pcall(vise.native.call, name, signature, ...)
    return if ok then answer else nil
end
local function there(dict: string): boolean
    local hash = vise.joaat(dict)
    try("STREAMING::REQUEST_ANIM_DICT", "u32->", hash)
    return try("STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", hash) == true
end

-- seat: front_left, front_right, rear_left or rear_right. Whoever comes first is the player.
function Pose.sleep(ped: any, seat: string)
    if #all > 0 and all[1].awake then
        table.clear(all)
    end
    table.insert(all, { ped = ped, t = -#all * LATER, dict = string.format(SEAT, seat) })
end

-- The mouths open; long: the one before the night.
function Pose.yawn(long: boolean)
    for i, n in all do
        n.yawn = { clip = if long then "gm_os_yawnlong_01" else "gm_os_yawnmedium_01", t = -(i - 1) * LATER }
    end
end

local function step(n: any, dt: number)
    n.t += dt
    local y = n.yawn
    if y then
        y.t += dt
        if y.t >= 0 and there(FACE) then
            n.yawn = nil
            try("PED::PLAY_FACIAL_ANIM", "h,u32,u32->", n.ped, vise.joaat(y.clip), vise.joaat(FACE))
        elseif y.t > 1.5 then
            n.yawn = nil
        end
    end
    if not n.awake and not n.playing and n.t < COMES and there(n.dict) and n.t > FIRST then
        n.playing = true
        pcall(vise.anim.play, n.ped, n.dict, SINK, {
            hold_last_frame = true, rate = RATE, blend_in = 1.2, blend_out = 0.9, upper_body = true, secondary = true,
        })
    end
end
function Pose.tick(dt: number)
    for _, n in all do
        step(n, dt)
    end
    if #all > 0 and all[1].awake and all[1].t > 8 then
        table.clear(all)
    end
end

function Pose.wake()
    for _, n in all do
        if n.playing then
            pcall(vise.anim.stop, n.ped)
        end
        n.playing, n.awake, n.t = false, true, 0
    end
end

return Pose
