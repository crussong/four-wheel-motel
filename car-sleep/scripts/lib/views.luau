--!strict
-- What one sees while the hours go by: slow rides of the camera, others at the water, in the city and
-- out in the country. A ride
-- that would go through a wall or the ground is left out; is there no good one, you see what you always see.

local TAU = math.pi * 2
local EYE = vise.joaat("DEFAULT_SCRIPTED_CAMERA")
local CUT = 0.45 -- seconds it takes to get dark before a cut, and light after it
local EACH = 4.5 -- seconds one ride lasts, about
local CHECKS = 5 -- points of a ride that are looked at for walls

-- turns: how many sides it may be tried from; 0: only the one the place gives. from: how high above the vehicle the way to
-- it is looked along. sees: metres that must be free in front of it at the end.
type Ride = { turns: number, from: number?, sees: number?, at: (k: number, a: number, w: any) -> (number, number, number, number, number, number), fov: number }

-- at: where the camera is and where it looks to, in metres from the vehicle; k: how much of the ride is over; a: the side
-- it is at; w: the water, how far away and how high it is.
local RIDES: { [string]: Ride } = {
    past = { -- past the vehicle, close to the ground
        turns = 8, fov = 42,
        at = function(k, a)
            local b = a + (k - 0.5) * 0.6
            return math.cos(b) * 6.2, math.sin(b) * 6.2, 0.75 + k * 0.35, 0, 0, 0.75
        end,
    },
    far = { -- over it, along the horizon
        turns = 6, fov = 55,
        at = function(k, a)
            local b = a + (k - 0.5) * 0.7
            return -math.cos(a) * 2, -math.sin(a) * 2, 5 + k * 1.5, math.cos(b) * 60, math.sin(b) * 60, 9
        end,
    },
    up = { -- up and away
        turns = 8, fov = 48,
        at = function(k, a)
            local b, r = a + k * 0.35, 6.5 + k * 6
            return math.cos(b) * r, math.sin(b) * r, 1.8 + k * 6.5, 0, 0, 0.9
        end,
    },
    out = { -- low over the water, out to the horizon
        turns = 0, from = 7, sees = 40, fov = 52,
        at = function(k, a, w)
            local r, b = w.far + 2 + k * 14, a + (k - 0.5) * 0.12
            return math.cos(a) * r, math.sin(a) * r, w.high + 2.6 + k * 0.8, math.cos(b) * (r + 90), math.sin(b) * (r + 90), w.high + 6
        end,
    },
    back = { -- from the water to where the vehicle stands
        turns = 0, from = 1.6, fov = 34,
        at = function(k, a, w)
            local r, b = w.far + 14 - k * 5, a + (k - 0.5) * 0.35
            return math.cos(b) * r, math.sin(b) * r, w.high + 2.2 + k, 0, 0, 1
        end,
    },
    street = { -- out of the parking space and down the street
        turns = 24, sees = 45, fov = 50,
        at = function(k, a)
            local r = 4 + k * 7
            return math.cos(a) * r, math.sin(a) * r, 1.7 + k * 0.7, math.cos(a) * 80, math.sin(a) * 80, 6
        end,
    },
    roofs = { -- up along the houses, until you see over the roofs
        turns = 6, fov = 55,
        at = function(k, a)
            local b = a + (k - 0.5) * 0.5
            return -math.cos(a) * 3, -math.sin(a) * 3, 7 + k * 14, math.cos(b) * 60, math.sin(b) * 60, 12 + k * 6
        end,
    },
    sky = { -- from the grass past the vehicle and up to the sky
        turns = 8, fov = 58,
        at = function(k, a)
            local b = a + (k - 0.5) * 0.4
            return math.cos(b) * 6.5, math.sin(b) * 6.5, 0.7 + k * 0.2, -math.cos(b) * 14, -math.sin(b) * 14, 3 + k * 13
        end,
    },
}
-- What is tried for a place, the best first.
local PLACES = {
    water = { "out", "back", "past", "far", "up" },
    city = { "street", "roofs", "past", "up" },
    land = { "sky", "far", "up", "past" },
}
local WATER_FAR, WATER_TURNS = { 14, 28, 50 }, 12 -- metres away and directions water is looked for in
local HOUSES, HOUSES_FAR, HOUSES_HIGH = 5, 45, 9 -- of 12 directions so many blocked, so far away and so high: that is a city

local Views = {}

local function try(name: string, signature: string, ...: any): any
    local ok, answer = pcall(vise.native.call, name, signature, ...)
    return if ok then answer else nil
end

-- Whether something stands between two points; what can't be told counts as something.
local hit, void = buffer.create(16), { buffer.create(16), buffer.create(16), buffer.create(16) }
function Views.blocked(vehicle: any, x: number, y: number, z: number, tx: number, ty: number, tz: number): boolean
    local probe = try("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x, y, z, tx, ty, tz, -1, vehicle, 4)
    if type(probe) ~= "number" or probe == 0 then
        return true
    end
    buffer.writei32(hit, 0, 0)
    local state = try("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", probe, hit, void[1], void[2], void[3], false)
    return state ~= 2 or buffer.readi32(hit, 0) % 256 ~= 0
end

-- Whether there is something over the vehicle, a garage or a bridge.
function Views.covered(vehicle: any): boolean
    local ok, x, y, z = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", vehicle, false)
    return not ok or type(x) ~= "number" or Views.blocked(vehicle, x, y, z + 1.6, x, y, z + 30)
end

-- The water nearest to it, if there is some below the open sky: the direction, how far away and how much higher.
local height = buffer.create(16)
local function water(vehicle: any, x: number, y: number, z: number): any
    for _, far in WATER_FAR do
        local wet: { [number]: number } = {}
        for i = 0, WATER_TURNS - 1 do
            local a = i / WATER_TURNS * TAU
            local px, py = x + math.cos(a) * far, y + math.sin(a) * far
            if try("WATER::GET_WATER_HEIGHT", "v3,buf->b", px, py, z + 2, height) == true then
                local h = buffer.readf32(height, 0)
                -- the sea goes on under the land, so look down from above whether something lies on it
                if h < z + 0.5 and h > z - 20 and not Views.blocked(vehicle, px, py, z + 14, px, py, h + 0.7) then
                    wet[i] = h - z
                end
            end
        end
        local best, most = nil, 0
        for i in wet do
            local many = 1
            for d = 1, 3 do
                many += (if wet[(i + d) % WATER_TURNS] then 1 else 0) + (if wet[(i - d) % WATER_TURNS] then 1 else 0)
            end
            if many > most or many == most and i < best then
                best, most = i, many
            end
        end
        if best then
            return { a = best / WATER_TURNS * TAU, far = far, high = wet[best] }
        end
    end
    return nil
end
local function city(vehicle: any, x: number, y: number, z: number): boolean
    local many = 0
    for i = 0, 11 do
        local a = i / 12 * TAU
        if Views.blocked(vehicle, x, y, z + HOUSES_HIGH, x + math.cos(a) * HOUSES_FAR, y + math.sin(a) * HOUSES_FAR, z + HOUSES_HIGH) then
            many += 1
        end
    end
    return many >= HOUSES
end

-- Whether the camera gets there and through without a wall.
local function free(vehicle: any, ride: Ride, a: number, w: any, x: number, y: number, z: number): boolean
    local lx, ly, lz
    for c = 0, CHECKS - 1 do
        local px, py, pz, tx, ty, tz = ride.at(c / (CHECKS - 1), a, w)
        if Views.blocked(vehicle, x, y, z + (ride.from or 1.6), x + px, y + py, z + pz) then
            return false
        end
        if lx and Views.blocked(vehicle, x + lx, y + ly, z + lz, x + px, y + py, z + pz) then
            return false
        end
        lx, ly, lz = px, py, pz
        if ride.sees and c == CHECKS - 1 then
            local dx, dy, dz = tx - px, ty - py, tz - pz
            local k = ride.sees / math.sqrt(dx * dx + dy * dy + dz * dz)
            return not Views.blocked(vehicle, x + px, y + py, z + pz, x + px + dx * k, y + py + dy * k, z + pz + dz * k)
        end
    end
    return true
end

local now: { rides: { any }, each: number, x: number, y: number, z: number, cam: number, w: any }? = nil

-- The rides for a night that lasts so many seconds.
function Views.start(vehicle: any, lasts: number): boolean
    Views.stop()
    local ok, x, y, z = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", vehicle, false)
    if not ok or type(x) ~= "number" then
        return false
    end
    local turn = try("ENTITY::GET_ENTITY_HEADING", "h->f32", vehicle) or 0
    local rides: { any } = {}
    if Views.covered(vehicle) then
        return false
    end
    local w = water(vehicle, x, y, z)
    local place = if w then "water" elseif city(vehicle, x, y, z) then "city" else "land"
    local many = math.max(math.floor(lasts / EACH + 0.5), 1)
    for _, name in PLACES[place] do
        local ride = RIDES[name]
        for i = 0, math.max(ride.turns, 1) - 1 do
            -- from the front corner on, then to and fro
            local a = if ride.turns == 0 then w.a else turn + 0.9 + (if i % 2 == 0 then i // 2 else -(i // 2) - 1) / ride.turns * TAU
            if free(vehicle, ride, a, w, x, y, z) then
                table.insert(rides, { ride = ride, a = a, name = name })
                break
            end
        end
        if #rides == many then
            break
        end
    end
    if #rides == 0 then
        return false
    end
    local cam = try("CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32", EYE, x, y, z + 3, 0, 0, 0, 48, true, 2)
    if type(cam) ~= "number" or cam <= 0 then
        return false
    end
    now = { rides = rides, each = lasts / #rides, w = w, x = x, y = y, z = z, cam = cam }
    local names = {}
    for _, one in rides do
        table.insert(names, one.name)
    end
    vise.log("Four Wheel Motel: " .. place .. ", rides " .. table.concat(names, ", "))
    Views.show(0)
    try("CAMERA::SET_CAM_ACTIVE", "i32,b->", cam, true)
    try("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, false, 0, true, false, 0)
    return true
end

-- The picture after t seconds. Gives back how dark it should be: at a cut.
function Views.show(t: number): number
    local n = now
    if not n then
        return 0
    end
    local i = math.clamp(t // n.each + 1, 1, #n.rides)
    local at = t - (i - 1) * n.each
    local one = n.rides[i]
    local px, py, pz, tx, ty, tz = one.ride.at(math.clamp(at / n.each, 0, 1), one.a, n.w)
    local dx, dy, dz = tx - px, ty - py, tz - pz
    try("CAMERA::SET_CAM_COORD", "i32,v3,b->", n.cam, n.x + px, n.y + py, n.z + pz, true)
    try("CAMERA::SET_CAM_ROT", "i32,v3,i32,b->", n.cam, math.atan2(dz, math.sqrt(dx * dx + dy * dy)), 0, math.atan2(-dx, dy), 2, true)
    try("CAMERA::SET_CAM_FOV", "i32,f32->", n.cam, one.ride.fov)
    local dark = 0
    if i > 1 then
        dark = 1 - at / CUT
    end
    if i < #n.rides then
        dark = math.max(dark, 1 - (n.each - at) / CUT)
    end
    return math.clamp(dark, 0, 1)
end

function Views.stop()
    local n = now
    if not n then
        return
    end
    now = nil
    try("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, false, 0, true, false, 0)
    try("CAMERA::SET_CAM_ACTIVE", "i32,b->", n.cam, false)
    try("CAMERA::DESTROY_CAM", "i32,b->", n.cam, false)
end

return Views
