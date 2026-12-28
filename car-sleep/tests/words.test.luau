local T = require("vise_test")
local Words = require("car-sleep/words")

T.test("the language of the game", function()
    T.fake("LOCALIZATION::GET_CURRENT_LANGUAGE", "u32", vise.joaat("es-mx"))
    T.equal(Words.tongue(), "es")
    T.equal(Words.of("sleep"), "DORMIR")
end)
