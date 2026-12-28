--!strict
-- The sounds of the night, made for this mod: the phone buzzing on the dashboard.

local Sound = {}

local playing: { number } = {}

function Sound.play(name: string, volume: number)
    -- played beside the ears, so it is as loud from every camera
    local ok, id = pcall(vise.audio.play_at, "@/assets/" .. name .. ".wav", 0, 0, 0, { volume = volume, near = 1e6, far = 2e6 })
    if ok and type(id) == "number" then
        table.insert(playing, id)
    end
end
function Sound.stop()
    for _, id in playing do
        pcall(vise.audio.stop, id)
    end
    table.clear(playing)
end
-- The controller trembles along.
function Sound.shake(ms: number)
    pcall(vise.native.call, "PAD::SET_CONTROL_SHAKE", "i32,i32,i32->", 0, ms, 120)
end

return Sound
