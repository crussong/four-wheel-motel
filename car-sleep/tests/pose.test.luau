local T = require("vise_test")
local Pose = require("car-sleep/pose")
local ASK, FACE = "STREAMING::REQUEST_ANIM_DICT", "PED::PLAY_FACIAL_ANIM"
local SEAT = "gameplay@vehicles@car@in_seat@standard@default@%s@normal@reactions@crash_reaction@unconscious"

for _, seat in { "front_left", "front_right", "rear_left" } do
    T.test("yawns and sinks into the seat, " .. seat, function()
        T.reset()
        T.fake("STREAMING::HAS_ANIM_DICT_LOADED", "b", true)
        Pose.sleep(T.handle(1), seat)
        Pose.yawn(true)
        for _ = 1, 40 do Pose.tick(0.1) end
        local asked = {}
        for _, c in T.calls(ASK, "u32") do asked[c[1]] = true end
        T.truthy(asked[vise.joaat(SEAT:format(seat))])
        T.equal(T.call_count(FACE), 1)
        T.equal(T.calls(FACE, "h,u32,u32")[1][2], vise.joaat("gm_os_yawnlong_01"))
        Pose.wake()
        Pose.yawn(false)
        for _ = 1, 80 do Pose.tick(0.1) end
        T.equal(T.call_count(FACE), 2)
    end)
end
T.test("without the clips the night goes by all the same", function()
    T.reset()
    T.fake("STREAMING::HAS_ANIM_DICT_LOADED", "b", false)
    Pose.sleep(T.handle(1), "front_left")
    Pose.yawn(true)
    for _ = 1, 100 do Pose.tick(0.1) end
    T.assert_not_called(FACE)
    Pose.wake()
end)
T.test("who sits beside you yawns after you and sleeps as well", function()
    T.reset()
    T.fake("STREAMING::HAS_ANIM_DICT_LOADED", "b", true)
    Pose.sleep(T.handle(1), "front_left")
    Pose.sleep(T.handle(2), "front_right")
    Pose.yawn(true)
    for _ = 1, 5 do Pose.tick(0.1) end
    T.equal(T.call_count(FACE), 1)
    for _ = 1, 40 do Pose.tick(0.1) end
    T.equal(T.call_count(FACE), 2)
    Pose.wake()
    for _ = 1, 100 do Pose.tick(0.1) end
end)
