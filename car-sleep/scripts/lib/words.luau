--!strict
-- What the mod says, in the languages it knows, and what you chose on its page of options.
-- The letters the lines and the page are drawn with only know these accents: é è à ç ö ü ä ñ, and none as capitals. What is
-- drawn with them does without the others; title, cops and mission are shown by the game itself and may have all.

local Words = {}

export type Set = { [string]: string }

local SETS: { [string]: Set } = {
    en = {
        sleep = "SLEEP", hold = "HOLD TO SLEEP", alarm = "ALARM", options = "OPTIONS", back = "BACK",
        morning = "SLEEP UNTIL MORNING", midday = "SLEEP UNTIL MIDDAY", evening = "SLEEP UNTIL EVENING", night = "SLEEP UNTIL NIGHT",
        title = "Sleep", cops = "Lose the cops first", mission = "Not during a mission",
        page = "Options", hint = "Sleep hint", hint_more = "The line at the bottom right when you stop. The key works without it.",
        always = "Always", first = "First few times", never = "Never",
        signs = "Controller buttons", signs_more = "Choose PlayStation if the game takes your controller for an Xbox one.", tongue = "Language",
        button = "Sleep button", button_more = "The button you hold on a controller.", key = "Sleep key", engine = "Offer sleep", engine_any = "Whenever you stop", engine_off = "Engine off only",
    },
    es = {
        sleep = "DORMIR", hold = "MANTENER PARA DORMIR", alarm = "ALARMA", options = "OPCIONES", back = "VOLVER",
        morning = "DORMIR HASTA LAS 8:00", midday = "DORMIR HASTA LAS 12:00", evening = "DORMIR HASTA LAS 18:00", night = "DORMIR HASTA LAS 0:00",
        title = "Dormir", cops = "Primero despista a la policía", mission = "No durante una misión",
        page = "Opciones", hint = "Aviso para dormir", hint_more = "El texto abajo a la derecha al parar. La tecla funciona sin el aviso.",
        always = "Siempre", first = "Solo las primeras veces", never = "Nunca",
        signs = "Botones del mando", signs_more = "Elige PlayStation si el juego toma tu mando por uno de Xbox.", tongue = "Idioma",
        button = "Dormir: mando", button_more = "El que mantienes pulsado en el mando.", key = "Dormir: tecla", engine = "Ofrecer dormir", engine_any = "Siempre al parar", engine_off = "Solo con el motor apagado",
    },
    de = {
        sleep = "SCHLAFEN", hold = "HALTEN ZUM SCHLAFEN", alarm = "WECKER", options = "OPTIONEN", back = "ABBRECHEN",
        morning = "SCHLAFEN BIS 8:00", midday = "SCHLAFEN BIS 12:00", evening = "SCHLAFEN BIS 18:00", night = "SCHLAFEN BIS 0:00",
        title = "Schlafen", cops = "Häng zuerst die Polizei ab", mission = "Nicht während einer Mission",
        page = "Optionen", hint = "Schlaf-Hinweis", hint_more = "Die Zeile unten rechts, wenn du anhältst. Die Taste geht auch ohne sie.",
        always = "Immer", first = "Nur die ersten Male", never = "Nie",
        signs = "Controller-Tasten", signs_more = "Nimm PlayStation, wenn das Spiel deinen Controller für einen von Xbox hält.", tongue = "Sprache",
        button = "Schlaf-Knopf", button_more = "Diesen Knopf hältst du am Controller.", key = "Schlaf-Taste", engine = "Schlafen anbieten", engine_any = "Immer beim Anhalten", engine_off = "Nur bei Motor aus",
    },
    fr = {
        sleep = "DORMIR", hold = "MAINTENIR POUR DORMIR", alarm = "ALARME", options = "OPTIONS", back = "RETOUR",
        morning = "DORMIR JUSQU'A 8:00", midday = "DORMIR JUSQU'A 12:00", evening = "DORMIR JUSQU'A 18:00", night = "DORMIR JUSQU'A 0:00",
        title = "Dormir", cops = "Semez d'abord la police", mission = "Impossible pendant une mission",
        page = "Options", hint = "Rappel pour dormir", hint_more = "Le texte en bas à droite quand vous vous garez. La touche marche aussi sans lui.",
        always = "Toujours", first = "Les premières fois", never = "Jamais",
        signs = "Boutons de la manette", signs_more = "Choisissez PlayStation si le jeu prend votre manette pour une Xbox.", tongue = "Langue",
        button = "Dormir : manette", button_more = "Le bouton à maintenir sur la manette.", key = "Dormir : touche", engine = "Proposer de dormir", engine_any = "Dès que vous vous garez", engine_off = "Moteur coupé seulement",
    },
    it = {
        sleep = "DORMI", hold = "TIENI PREMUTO PER DORMIRE", alarm = "SVEGLIA", options = "OPZIONI", back = "INDIETRO",
        morning = "DORMI FINO ALLE 8:00", midday = "DORMI FINO ALLE 12:00", evening = "DORMI FINO ALLE 18:00", night = "DORMI FINO ALLE 0:00",
        title = "Dormire", cops = "Semina prima la polizia", mission = "Non durante una missione",
        page = "Opzioni", hint = "Avviso per dormire", hint_more = "La scritta in basso a destra quando ti fermi. Il tasto funziona anche senza.",
        always = "Sempre", first = "Solo le prime volte", never = "Mai",
        signs = "Tasti del controller", signs_more = "Scegli PlayStation se il gioco scambia il tuo controller per uno Xbox.", tongue = "Lingua",
        button = "Dormire: controller", button_more = "Il tasto da tenere premuto sul controller.", key = "Dormire: tasto", engine = "Proponi di dormire", engine_any = "A ogni sosta", engine_off = "Solo a motore spento",
    },
    pt = {
        sleep = "DORMIR", hold = "SEGURE PARA DORMIR", alarm = "ALARME", options = "AJUSTES", back = "VOLTAR",
        morning = "DORMIR (8:00)", midday = "DORMIR (12:00)", evening = "DORMIR (18:00)", night = "DORMIR (0:00)",
        title = "Dormir", cops = "Despiste a polícia primeiro", mission = "Não durante uma missão",
        page = "Ajustes", hint = "Aviso para dormir", hint_more = "O texto embaixo, no lado direito, ao parar. A tecla funciona sem ele.",
        always = "Sempre", first = "Nas primeiras vezes", never = "Nunca",
        signs = "Tipo de controle", signs_more = "Escolha PlayStation se o jogo tratar seu controle como um de Xbox.", tongue = "Idioma",
        button = "Dormir: controle", button_more = "O que se segura no controle.", key = "Dormir: tecla", engine = "Oferecer dormir", engine_any = "Sempre que parar", engine_off = "Com o motor desligado",
    },
    pl = {
        sleep = "SEN", hold = "PRZYTRZYMAJ: SEN", alarm = "BUDZIK", options = "OPCJE", back = "WSTECZ",
        morning = "SEN DO 8:00", midday = "SEN DO 12:00", evening = "SEN DO 18:00", night = "SEN DO 0:00",
        title = "Sen", cops = "Najpierw zgub policję", mission = "Nie podczas misji",
        page = "Opcje", hint = "Napis o spaniu", hint_more = "Napis w prawym dolnym rogu po zatrzymaniu. Klawisz otwiera menu i bez niego.",
        always = "Zawsze", first = "Tylko kilka razy", never = "Nigdy",
        signs = "Przyciski pada", signs_more = "Wybierz PlayStation, gdy gra bierze pada za kontroler Xbox.", tongue = "Language",
        button = "Sen: przycisk", button_more = "Ten przycisk trzymasz na padzie.", key = "Sen: klawisz", engine = "Kiedy sen", engine_any = "Po zatrzymaniu", engine_off = "Tylko bez silnika",
    },
}
-- What the game calls its language. Seen in its scripts so far: es-mx. The others are the usual names, and one it does not
-- use harms nobody.
local CODES: { [number]: string } = {}
for tongue, codes in {
    es = { "es-mx", "es-es", "es" }, de = { "de-de", "de" }, fr = { "fr-fr", "fr-ca", "fr" }, it = { "it-it", "it" },
    pt = { "pt-br", "pt-pt", "pt" }, pl = { "pl-pl", "pl" },
} do
    for _, code in codes do
        CODES[vise.joaat(code)] = tongue
    end
end

Words.HINTS = { "first", "always", "never" }
Words.SIGNS = { "auto", "xbox", "playstation" }
Words.BUTTONS = { "X", "A", "B", "Y" }
Words.KEYS = { "N", "B", "J", "K", "L" }
Words.ENGINES = { "any", "off" }
Words.TONGUES = { "auto", "en", "es", "de", "fr", "it", "pt", "pl" }
local FEW = 5 -- how often the hint is shown at first

local function kept(key: string, list: { string }): string
    local v = vise.storage.get(key)
    return if type(v) == "string" and table.find(list, v) then v else list[1]
end
local chosen: { [string]: string } = {
    hint = kept("hint", Words.HINTS), signs = kept("signs", Words.SIGNS), tongue = kept("tongue", Words.TONGUES),
    button = kept("button", Words.BUTTONS), key = kept("key", Words.KEYS), engine = kept("engine", Words.ENGINES),
}
local shown = tonumber(vise.storage.get("hints_shown")) or 0

function Words.get(key: string): string
    return chosen[key]
end
function Words.set(key: string, value: string)
    chosen[key] = value
    vise.storage.set(key, value)
end

-- Whether the hint may come when you stop, and that it was there.
function Words.hints(): boolean
    return chosen.hint == "always" or chosen.hint == "first" and shown < FEW
end
function Words.hinted()
    if shown < FEW then
        shown += 1
        vise.storage.set("hints_shown", shown)
    end
end

-- The game tells its language as the hash of a short name such as es-mx.
local of_game: string? = nil
function Words.tongue(): string
    if chosen.tongue ~= "auto" then
        return chosen.tongue
    end
    if not of_game then
        local ok, code = pcall(vise.native.call, "LOCALIZATION::GET_CURRENT_LANGUAGE", "->u32")
        if ok and type(code) == "number" and code ~= 0 then
            of_game = CODES[bit32.band(code, 0xFFFFFFFF)] or "en"
            vise.log(string.format("Four Wheel Motel: the game's language is 0x%08X, taken as %s", bit32.band(code, 0xFFFFFFFF), of_game :: string))
        end
    end
    return of_game or "en"
end
function Words.of(key: string): string
    return SETS[Words.tongue()][key]
end

return Words
