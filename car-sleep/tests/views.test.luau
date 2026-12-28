local T = require("vise_test")
local Views = require("car-sleep/views")
local PROBE, RESULT = "SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "SHAPETEST::GET_SHAPE_TEST_RESULT"
local MAKE, AWAY = "CAMERA::CREATE_CAMERA_WITH_PARAMS", "CAMERA::DESTROY_CAM"

local function place(hit: number)
    T.reset()
    T.fake("ENTITY::GET_ENTITY_COORDS", "v3", { 100, 200, 30 })
    T.fake("ENTITY::GET_ENTITY_HEADING", "f32", 1)
    T.fake(PROBE, "i32", 5)
    T.fake(RESULT, "u32", 2)
    T.fake_out_buf(RESULT, 2, "i32", hit)
    T.fake(MAKE, "i32", 9)
end
local car = T.handle(2)
local function xyz(v: any): (number, number, number)
    return v.x or v[1], v.y or v[2], v.z or v[3]
end

T.test("in the open there are three rides, smooth and above the ground", function()
    place(0)
    T.equal(Views.start(car, 13.5), true)
    local cuts, jumps, last = 0, 0, nil
    for i = 0, 134 do
        local dark = Views.show(i / 10)
        if dark > 0.9 then cuts += 1 end
        if i % 40 == 0 then T.wait(1) end
    end
    T.truthy(cuts >= 2, "cuts are dark")
    for _, c in T.calls("CAMERA::SET_CAM_COORD", "i32,v3,b") do
        local x, _, z = xyz(c[2])
        T.truthy(z > 30.5, "under the ground")
        if last and math.abs(x - last) > 0.5 then jumps += 1 end
        last = x
    end
    T.equal(jumps, 1, "the list holds the first ride and half of the second")
    Views.stop()
    Views.stop()
    T.equal(T.call_count(AWAY), 1)
end)
T.test("between walls you see what you always see", function()
    place(1)
    T.equal(Views.start(car, 13.5), false)
    T.assert_not_called(MAKE)
    T.equal(Views.show(1), 0)
end)
T.test("an answer that can't be read is a wall", function()
    place(0)
    T.fake(PROBE, "i32", 0)
    T.equal(Views.start(car, 13.5), false)
end)
T.test("the camera looks at the vehicle", function()
    place(0)
    Views.start(car, 4)
    Views.show(2)
    local calls = T.calls("CAMERA::SET_CAM_COORD", "i32,v3,b")
    local turns = T.calls("CAMERA::SET_CAM_ROT", "i32,v3,i32,b")
    local c, r = calls[#calls], turns[#turns]
    -- forward of a camera turned by r: (-sin z, cos z)
    local x, y = xyz(c[2])
    local _, _, way = xyz(r[2])
    local dx, dy = 100 - x, 200 - y
    local len = math.sqrt(dx * dx + dy * dy)
    T.near(-math.sin(way), dx / len, 0.01)
    T.near(math.cos(way), dy / len, 0.01)
    Views.stop()
end)

-- A made-up place: ground 0.5 below the vehicle's middle; what: "sea" east of x = 120, "town" with houses 15 m high around
-- two streets, "field".
local really = Views.blocked
local function made(what: string)
    place(0)
    T.fake("WATER::GET_WATER_HEIGHT", "b", what == "sea")
    T.fake_out_buf("WATER::GET_WATER_HEIGHT", 3, "f32", 27)
    local function solid(x: number, y: number, z: number): boolean
        if what == "sea" then return x < 120 and z < 29.5 end
        if what == "town" and z < 44 and math.abs(x - 100) > 9 and math.abs(y - 200) > 9 then return true end
        return z < 29.5
    end
    Views.blocked = function(_, x, y, z, tx, ty, tz)
        for i = 0, 12 do
            local k = i / 12
            if solid(x + (tx - x) * k, y + (ty - y) * k, z + (tz - z) * k) then return true end
        end
        return false
    end
end
for what, log in { sea = "water, rides out, back, past", town = "city, rides street, roofs, past", field = "land, rides sky, far, up" } do
    T.test("the rides fit the place: " .. what, function()
        made(what)
        T.equal(Views.start(car, 13.5), true)
        T.logged(log)
        for i = 0, 26 do
            Views.show(i / 2)
        end
        for _, c in T.calls("CAMERA::SET_CAM_COORD", "i32,v3,b") do
            local x, _, z = xyz(c[2])
            T.truthy(z > (if x > 120 and what == "sea" then 28.5 else 29.9), "in the ground or in the water")
        end
        Views.stop()
        Views.blocked = really
    end)
end
T.test("no rides under a roof", function()
    made("field")
    Views.covered = function() return true end
    T.equal(Views.start(car, 13.5), false)
    Views.blocked = really
end)
