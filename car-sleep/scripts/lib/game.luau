--!strict
-- What the mod asks the game and tells it. Nothing here throws: a call the game does not take answers nil.

local Game = {}

local NOBODY = string.rep("\0", 16)
-- What would drive off, get out, shoot, switch the radio or take out the phone.
local BUTTONS: { number } = {}
for _, name in {
    "VEH_ACCELERATE", "VEH_CAR_ACCELERATE", "VEH_BOAT_ACCELERATE", "VEH_UNDOCK_FROM_ACCELERATE", "VEH_BRAKE", "VEH_CAR_BRAKE",
    "VEH_BOAT_BRAKE", "VEH_UNDOCK_FROM_REVERSE", "VEH_HANDBRAKE", "VEH_FLY_THROTTLE_UP", "VEH_PLANE_THROTTLE_UP",
    "VEH_MOVE_LR", "VEH_MOVE_LEFT_ONLY", "VEH_MOVE_RIGHT_ONLY", "VEH_EXIT", "ENTER", "VEH_HORN", "VEH_HEADLIGHT",
    "VEH_HEADLIGHT_NEXT", "VEH_NEXT_RADIO", "VEH_PREV_RADIO", "VEH_ATTACK", "VEH_ATTACK2", "VEH_CAR_ATTACK", "VEH_PASSENGER_ATTACK",
    "VEH_AIM", "VEH_CAR_AIM", "VEH_BOAT_AIM", "VEH_PASSENGER_AIM", "ATTACK", "AIM", "SELECT_WEAPON", "CHARACTER_WHEEL",
    "SPECIAL_ABILITY", "HUD_SPECIAL", "PHONE", "CELLPHONE_CANCEL", "CONTEXT", "CONTEXT_Y", "CONTEXT_SECONDARY",
    "FRONTEND_UP", "FRONTEND_DOWN", "FRONTEND_LEFT", "FRONTEND_RIGHT", "FRONTEND_ACCEPT", "FRONTEND_CANCEL",
    "GAME_MENU_UP", "GAME_MENU_DOWN", "GAME_MENU_LEFT", "GAME_MENU_RIGHT", "GAME_MENU_ACCEPT", "GAME_MENU_CANCEL",
} do
    table.insert(BUTTONS, vise.joaat("INPUT_" .. name))
end
local SLOW = 0.4 -- metres a second, below that a vehicle stands

local function try(name: string, signature: string, ...: any): any
    local ok, answer = pcall(vise.native.call, name, signature, ...)
    return if ok then answer else nil
end

local function there(handle: any): boolean
    return handle ~= nil and vise.native.handle_valid(handle) and try("ENTITY::DOES_ENTITY_EXIST", "h->b", handle) == true
end

function Game.me(): any
    local ped = try("PLAYER::PLAYER_PED_ID", "->h")
    return if there(ped) then ped else nil
end

-- The vehicle you sit in, nothing for bikes: nobody sleeps on those.
function Game.vehicle(ped: any): any
    if try("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false) ~= true then
        return nil
    end
    local vehicle = try("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
    if not there(vehicle) then
        return nil
    end
    local model = try("ENTITY::GET_ENTITY_MODEL", "h->u64", vehicle)
    if model and (try("VEHICLE::IS_THIS_MODEL_A_BIKE", "u64->b", model) == true or try("VEHICLE::IS_THIS_MODEL_A_BICYCLE", "u64->b", model) == true) then
        return nil
    end
    return vehicle
end

function Game.stands(vehicle: any): boolean
    local speed = try("ENTITY::GET_ENTITY_SPEED", "h->f32", vehicle)
    return type(speed) == "number" and speed < SLOW and try("ENTITY::IS_ENTITY_IN_AIR", "h->b", vehicle) ~= true
end

function Game.drives(ped: any, vehicle: any): boolean
    return try("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", vehicle, -1) == ped
end

-- Why it is no time to sleep, nothing when it is.
function Game.trouble(ped: any): string?
    if (try("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped) or 0) > 0 then
        return "Lose the cops first"
    end
    if try("VISE::_IS_MISSION_ACTIVE", "->b") == true or try("ANIMSCENE::_IS_CUTSCENE_PLAYING", "->b") == true then
        return "Not during a mission"
    end
    return nil
end

function Game.health(ped: any): number?
    local n = try("ENTITY::GET_ENTITY_HEALTH", "h->i32", ped)
    return if type(n) == "number" then n else nil
end

-- Health, stamina and focus, as after a night in a bed.
function Game.refresh(ped: any)
    local now, full = Game.health(ped), try("ENTITY::GET_ENTITY_MAX_HEALTH", "h,b->i32", ped, false)
    if now and type(full) == "number" and now > 0 and full > now then
        try("ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", ped, full, NOBODY, false, false)
    end
    try("PED::_RESTORE_PED_STAMINA", "h,f32->", ped, 100.0)
    try("PLAYER::_CHANGE_PED_SPECIAL_ABILITY_METER", "h,i32,f32,b,b->", ped, 0, 100.0, true, false)
end

function Game.engine(vehicle: any): boolean
    return try("VEHICLE::GET_IS_VEHICLE_ENGINE_RUNNING", "h->b", vehicle) == true
end

function Game.set_engine(vehicle: any, on: boolean)
    if there(vehicle) then
        try("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", vehicle, on, false, false)
    end
end

function Game.set_dark(vehicle: any, dark: boolean)
    if there(vehicle) then
        try("VEHICLE::_SET_VEHICLE_LIGHTS_FORCED_OFF", "h,b->", vehicle, dark)
    end
end

-- Who else sits in there, with the name the game's clips have for the seat. Not whoever drives: that one stays awake.
function Game.others(vehicle: any): { any }
    local out = {}
    for i, seat in { "front_right", "rear_left", "rear_right" } do
        local ped = try("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", vehicle, i - 1)
        if there(ped) and try("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped, true) ~= true then
            table.insert(out, { ped = ped, seat = seat })
        end
    end
    return out
end

-- Of a convertible: 0 closed, 1 opening, 2 open, 3 closing; nothing for all others.
function Game.roof(vehicle: any): number?
    if try("VEHICLE::IS_VEHICLE_A_CONVERTIBLE", "h,b->b", vehicle, false) ~= true then
        return nil
    end
    local state = try("VEHICLE::GET_CONVERTIBLE_ROOF_STATE", "h->i32", vehicle)
    return if type(state) == "number" then state else nil
end
function Game.set_roof(vehicle: any, open: boolean)
    if there(vehicle) then
        try(if open then "VEHICLE::LOWER_CONVERTIBLE_ROOF" else "VEHICLE::RAISE_CONVERTIBLE_ROOF", "h,b->", vehicle, false)
    end
end
-- Up, if it is down.
function Game.close_window(vehicle: any, window: number)
    if there(vehicle) and try("VEHICLE::IS_VEHICLE_WINDOW_INTACT", "h,i32->b", vehicle, window) == false then
        try("VEHICLE::ROLL_UP_WINDOW", "h,i32->", vehicle, window)
    end
end
function Game.set_light(vehicle: any, on: boolean)
    if there(vehicle) then
        try("VEHICLE::SET_VEHICLE_INTERIORLIGHT", "h,b->", vehicle, on)
    end
end
function Game.is_boat(vehicle: any): boolean
    local model = try("ENTITY::GET_ENTITY_MODEL", "h->u64", vehicle)
    return model ~= nil and try("VEHICLE::IS_THIS_MODEL_A_BOAT", "u64->b", model) == true
end
-- How much it rains, 0 to 1.
function Game.rain(): number
    local much = try("MISC::GET_RAIN_LEVEL", "->f32")
    return if type(much) == "number" then much else 0
end

-- Whether the controller is a PlayStation one.
function Game.sony(): boolean
    local kind = vise.input.pad_type()
    return kind == "dualsense" or kind == "dualshock"
end

-- For this frame the game does not hear these buttons; looking around stays free.
function Game.hands_off()
    for _, button in BUTTONS do
        try("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, button, false)
    end
end

-- ---------- the clock ----------

-- The minute of the day, nothing while no story is loaded.
function Game.minute(): number?
    local pace = try("CLOCK::GET_MILLISECONDS_PER_GAME_MINUTE", "->i32")
    if type(pace) ~= "number" or pace <= 0 then
        return nil
    end
    local h, m = try("CLOCK::GET_CLOCK_HOURS", "->i32"), try("CLOCK::GET_CLOCK_MINUTES", "->i32")
    return if type(h) == "number" and type(m) == "number" then h * 60 + m else nil
end

-- Whether a mod holds the clock still; Happy Hour takes back steps of up to five minutes then.
function Game.clock_held(): boolean
    return (try("CLOCK::GET_MILLISECONDS_PER_GAME_MINUTE", "->i32") or 0) >= 600000
end

function Game.day(): number?
    return try("CLOCK::GET_CLOCK_DAY_OF_MONTH", "->i32")
end

-- On by so many minutes, over midnight into the next day.
function Game.pass(minutes: number)
    try("CLOCK::ADD_TO_CLOCK_TIME", "i32,i32,i32->", minutes // 60, minutes % 60, 0)
end

-- The time it is when you wake. The game is told that time was skipped, as after its own nights. tomorrow: the day still
-- has to change, setting the time alone keeps it.
function Game.wake_at(minute: number, tomorrow: boolean)
    if tomorrow then
        try("CLOCK::ADVANCE_CLOCK_TIME_TO", "i32,i32,i32->", 0, 0, 0)
    end
    try("CLOCK::SET_CLOCK_TIME", "i32,i32,i32,b->", minute // 60, minute % 60, 0, true)
end

-- When the sun comes up and goes down, as minutes of the day.
function Game.sun(): (number, number)
    local up, down = try("CLOCK::_GET_SUNRISE_TIME", "->f32"), try("CLOCK::_GET_SUNSET_TIME", "->f32")
    if type(up) == "number" and type(down) == "number" and up > 2 and up < 11 and down > 14 and down < 23 then
        return math.floor(up * 60), math.floor(down * 60)
    end
    return 6 * 60, 20 * 60
end

return Game
