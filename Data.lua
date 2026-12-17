local ADDON, ns = ...

-- Definicion de habilidades y reglas PvP por clase para WoW Forever.
-- Cada hechizo se resuelve primero por ID de rango 1 y luego por nombre (EN/ES).

ns.classes = {}

-- ---------------------------------------------------------------------------
-- DRUIDA (Feral PvP)
-- ---------------------------------------------------------------------------
ns.classes.DRUID = {
    label = "Druida feral",
    icon = "Interface\\Icons\\Ability_Druid_CatForm",
    usesCombo = true,
    powerType = 3,
    meleeKeys = { "claw", "rake", "shred", "ferocious", "pounce", "maul", "bash" },
    spellOrder = {
        "cat", "bear", "dire", "prowl", "pounce", "ravage",
        "shred", "claw", "rake", "ferocious", "faerie", "bash", "maul",
    },
    spellDefs = {
        cat       = { label = "Forma felina",           ids = { 768 },   names = { "Cat Form", "Forma felina" } },
        bear      = { label = "Forma de oso",           ids = { 5487 },  names = { "Bear Form", "Forma de oso" } },
        dire      = { label = "Forma de oso nefasto",   ids = { 9634 },  names = { "Dire Bear Form", "Forma de oso nefasto" } },
        prowl     = { label = "Acechar",                ids = { 5215 },  names = { "Prowl", "Acechar" } },
        pounce    = { label = "Abalanzarse",            ids = { 9005 },  names = { "Pounce", "Abalanzarse" } },
        ravage    = { label = "Devastar",               ids = { 6785 },  names = { "Ravage", "Devastar" } },
        shred     = { label = "Triturar",               ids = { 5221 },  names = { "Shred", "Triturar" } },
        claw      = { label = "Zarpa",                  ids = { 1082 },  names = { "Claw", "Zarpa" } },
        rake      = { label = "Arañazo / Rake",         ids = { 1822 },  names = { "Rake", "Arañazo" } },
        faerie    = { label = "Fuego feérico (Feral)",  ids = { 16857 }, names = { "Faerie Fire (Feral)", "Fuego feérico (Feral)" } },
        ferocious = { label = "Mordedura feroz",        ids = { 22568 }, names = { "Ferocious Bite", "Mordedura feroz" } },
        bash      = { label = "Machada",                ids = { 5211 },  names = { "Bash", "Machada" } },
        maul      = { label = "Magullar",               ids = { 6807 },  names = { "Maul", "Magullar" } },
    },
    dotDuration = { rake = 9, faerie = 40 },
    rules = {
        none = {
            { key = "cat", note = "Cambiar a forma felina", test = function() return true end },
        },
        other = {
            { key = "cat", note = "Cambiar a forma felina", test = function() return true end },
        },
        bear = {
            { key = "bash",   note = "Aturdir",          test = function(s) return s.melee end },
            { key = "faerie", note = "Reducir armadura", test = function(s) return s.needFaerie end },
            { key = "maul",   note = "Siguiente golpe",  test = function(s) return s.melee end },
        },
        cat = {
            { key = "prowl",     note = "Entrar en sigilo",     test = function(s) return not s.stealth and not s.combat end },
            { key = "ravage",    note = "Abrir: por la espalda",test = function(s) return s.stealth and s.hasTarget and not s.notBehind end },
            { key = "pounce",    note = "Abrir: aturdir",       test = function(s) return s.stealth and s.hasTarget end },
            { key = "faerie",    note = "Reducir armadura",     test = function(s) return s.needFaerie and not s.stealth end },
            { key = "ferocious", note = "Finalizador",          test = function(s) return s.hasTarget and s.cp >= ns.db.finisherCP end },
            { key = "rake",      note = "Sangrado",             test = function(s) return s.hasTarget and not s.stealth and s.cp < ns.db.finisherCP and not ns.TimerActive("rake") end },
            { key = "shred",     note = "Por la espalda",       test = function(s) return s.hasTarget and s.behind end },
            { key = "claw",      note = "Generador",            test = function(s) return s.hasTarget end },
        },
    },
}

-- ---------------------------------------------------------------------------
-- PICARO (PvP)
-- ---------------------------------------------------------------------------
ns.classes.ROGUE = {
    label = "Pícaro",
    icon = "Interface\\Icons\\Ability_Rogue_SliceDice",
    usesCombo = true,
    powerType = 3,
    meleeKeys = { "sinister", "backstab", "eviscerate", "cheapshot", "kidney" },
    spellOrder = {
        "stealth", "cheapshot", "ambush", "garrote", "slice",
        "kidney", "rupture", "eviscerate", "backstab", "sinister", "gouge",
    },
    spellDefs = {
        stealth    = { label = "Sigilo",               ids = { 1784 }, names = { "Stealth", "Sigilo" } },
        cheapshot  = { label = "Golpe bajo",           ids = { 1833 }, names = { "Cheap Shot", "Golpe bajo" } },
        ambush     = { label = "Emboscada",            ids = { 8676 }, names = { "Ambush", "Emboscada" } },
        garrote    = { label = "Garrote",              ids = { 703 },  names = { "Garrote" } },
        slice      = { label = "Hacer picadillo",      ids = { 5171 }, names = { "Slice and Dice", "Hacer picadillo" } },
        kidney     = { label = "Golpe en los riñones", ids = { 408 },  names = { "Kidney Shot", "Golpe en los riñones" } },
        rupture    = { label = "Ruptura",              ids = { 1943 }, names = { "Rupture", "Ruptura" } },
        eviscerate = { label = "Eviscerar",            ids = { 2098 }, names = { "Eviscerate", "Eviscerar" } },
        backstab   = { label = "Puñalada",             ids = { 53 },   names = { "Backstab", "Puñalada" } },
        sinister   = { label = "Golpe siniestro",      ids = { 1752 }, names = { "Sinister Strike", "Golpe siniestro" } },
        gouge      = { label = "Gubia",                ids = { 1776 }, names = { "Gouge", "Gubia" } },
    },
    dotDuration = { garrote = 18, rupture = 16 },
    rules = {
        default = {
            { key = "stealth",    note = "Entrar en sigilo",   test = function(s) return not s.stealth and not s.combat end },
            { key = "cheapshot",  note = "Abrir: aturdir",     test = function(s) return s.stealth and s.hasTarget end },
            { key = "ambush",     note = "Abrir: por espalda", test = function(s) return s.stealth and s.hasTarget and not s.notBehind end },
            { key = "garrote",    note = "Abrir: sangrado",    test = function(s) return s.stealth and s.hasTarget and not ns.TimerActive("garrote") end },
            { key = "kidney",     note = "Aturdir (combo)",    test = function(s) return s.hasTarget and s.cp >= ns.db.finisherCP and s.melee end },
            { key = "eviscerate", note = "Finalizador",        test = function(s) return s.hasTarget and s.cp >= ns.db.finisherCP end },
            { key = "slice",      note = "Velocidad ataque",   test = function(s) return s.hasTarget and s.cp >= 1 and not s.hasBuff("slice") end },
            { key = "rupture",    note = "Sangrado",           test = function(s) return s.hasTarget and s.cp >= 3 and not ns.TimerActive("rupture") end },
            { key = "backstab",   note = "Por la espalda",     test = function(s) return s.hasTarget and s.behind end },
            { key = "sinister",   note = "Generador",          test = function(s) return s.hasTarget end },
        },
    },
}

-- ---------------------------------------------------------------------------
-- GUERRERO (PvP)
-- ---------------------------------------------------------------------------
ns.classes.WARRIOR = {
    label = "Guerrero",
    icon = "Interface\\Icons\\Ability_Warrior_SavageBlow",
    usesCombo = false,
    powerType = 1,
    meleeKeys = { "hamstring", "mortal", "bloodthirst", "heroic", "execute", "overpower" },
    rangedKeys = { "charge", "intercept" },
    spellOrder = {
        "charge", "intercept", "hamstring", "execute", "overpower",
        "mortal", "bloodthirst", "whirlwind", "rend", "revenge", "heroic",
    },
    spellDefs = {
        charge      = { label = "Cargar",           ids = { 100 },   names = { "Charge", "Cargar" } },
        intercept   = { label = "Interceptar",      ids = { 20252 }, names = { "Intercept", "Interceptar" } },
        hamstring   = { label = "Seccionar",        ids = { 1715 },  names = { "Hamstring", "Seccionar" } },
        execute     = { label = "Ejecutar",         ids = { 5308 },  names = { "Execute", "Ejecutar" } },
        overpower   = { label = "Abrumar",          ids = { 7384 },  names = { "Overpower", "Abrumar" } },
        mortal      = { label = "Golpe mortal",     ids = { 12294 }, names = { "Mortal Strike", "Golpe mortal" } },
        bloodthirst = { label = "Sed de sangre",    ids = { 23881 }, names = { "Bloodthirst", "Sed de sangre" } },
        whirlwind   = { label = "Torbellino",       ids = { 1680 },  names = { "Whirlwind", "Torbellino" } },
        rend        = { label = "Desgarrar",        ids = { 772 },   names = { "Rend", "Desgarrar" } },
        revenge     = { label = "Revancha",         ids = { 6572 },  names = { "Revenge", "Revancha" } },
        heroic      = { label = "Golpe heroico",    ids = { 78 },    names = { "Heroic Strike", "Golpe heroico" } },
    },
    dotDuration = { hamstring = 12, rend = 15 },
    rules = {
        default = {
            { key = "charge",      note = "Cerrar distancia",  test = function(s) return s.hasTarget and not s.combat and not s.melee end },
            { key = "intercept",   note = "Cerrar distancia",  test = function(s) return s.hasTarget and s.combat and not s.melee end },
            { key = "execute",     note = "Rematar (<20%)",    test = function(s) return s.hasTarget and s.melee and s.isUsable("execute") end },
            { key = "overpower",   note = "Tras esquivar",     test = function(s) return s.hasTarget and s.melee and s.isUsable("overpower") end },
            { key = "revenge",     note = "Reactivo",          test = function(s) return s.hasTarget and s.melee and s.isUsable("revenge") end },
            { key = "hamstring",   note = "Ralentizar",        test = function(s) return s.hasTarget and s.melee and not ns.TimerActive("hamstring") end },
            { key = "mortal",      note = "Golpe principal",   test = function(s) return s.hasTarget and s.melee end },
            { key = "bloodthirst", note = "Golpe principal",   test = function(s) return s.hasTarget and s.melee end },
            { key = "whirlwind",   note = "Daño en área",      test = function(s) return s.hasTarget and s.melee end },
            { key = "rend",        note = "Sangrado",          test = function(s) return s.hasTarget and s.melee and not ns.TimerActive("rend") end },
            { key = "heroic",      note = "Gastar ira",        test = function(s) return s.hasTarget and s.melee end },
        },
    },
}

-- ---------------------------------------------------------------------------
-- CAZADOR (PvP)
-- ---------------------------------------------------------------------------
ns.classes.HUNTER = {
    label = "Cazador",
    icon = "Interface\\Icons\\Ability_Hunter_AimedShot",
    usesCombo = false,
    powerType = 0,
    meleeKeys = { "wingclip", "raptor", "mongoose" },
    rangedKeys = { "arcane", "concussive", "serpent" },
    spellOrder = {
        "mark", "concussive", "serpent", "aimed", "multi",
        "arcane", "wingclip", "mongoose", "raptor",
    },
    spellDefs = {
        mark       = { label = "Marca del cazador",     ids = { 1130 },  names = { "Hunter's Mark", "Marca del cazador" } },
        concussive = { label = "Disparo de conmoción",  ids = { 5116 },  names = { "Concussive Shot", "Disparo de conmoción" } },
        serpent    = { label = "Picadura de serpiente", ids = { 1978 },  names = { "Serpent Sting", "Picadura de serpiente" } },
        aimed      = { label = "Disparo de puntería",   ids = { 19434 }, names = { "Aimed Shot", "Disparo de puntería" } },
        multi      = { label = "Multidisparo",          ids = { 2643 },  names = { "Multi-Shot", "Multidisparo" } },
        arcane     = { label = "Disparo Arcano",        ids = { 3044 },  names = { "Arcane Shot", "Disparo Arcano" } },
        wingclip   = { label = "Cortar alas",           ids = { 2974 },  names = { "Wing Clip", "Cortar alas" } },
        mongoose   = { label = "Mordedura de mangosta", ids = { 1495 },  names = { "Mongoose Bite", "Mordedura de mangosta" } },
        raptor     = { label = "Golpe de raptor",       ids = { 2973 },  names = { "Raptor Strike", "Golpe de raptor" } },
    },
    dotDuration = { mark = 120, serpent = 15, wingclip = 10 },
    rules = {
        default = {
            { key = "wingclip",   note = "Ralentizar en melee", test = function(s) return s.hasTarget and s.melee and not ns.TimerActive("wingclip") end },
            { key = "mongoose",   note = "Reactivo en melee",   test = function(s) return s.hasTarget and s.melee and s.isUsable("mongoose") end },
            { key = "raptor",     note = "Cuerpo a cuerpo",     test = function(s) return s.hasTarget and s.melee end },
            { key = "concussive", note = "Ralentizar",          test = function(s) return s.hasTarget and s.ranged end },
            { key = "mark",       note = "Marcar objetivo",     test = function(s) return s.hasTarget and not ns.TimerActive("mark") end },
            { key = "serpent",    note = "Veneno",              test = function(s) return s.hasTarget and s.ranged and not ns.TimerActive("serpent") end },
            { key = "aimed",      note = "Disparo fuerte",      test = function(s) return s.hasTarget and s.ranged end },
            { key = "multi",      note = "Daño rápido",         test = function(s) return s.hasTarget and s.ranged end },
            { key = "arcane",     note = "Instantáneo",         test = function(s) return s.hasTarget and s.ranged end },
        },
    },
}

-- ---------------------------------------------------------------------------
-- MAGO (PvP)
-- ---------------------------------------------------------------------------
ns.classes.MAGE = {
    label = "Mago",
    icon = "Interface\\Icons\\Spell_Frost_FrostBolt02",
    usesCombo = false,
    powerType = 0,
    meleeKeys = { "frostnova" },
    rangedKeys = { "frostbolt", "fireball", "fireblast", "scorch" },
    spellOrder = {
        "icebarrier", "frostnova", "fireblast", "cone",
        "scorch", "frostbolt", "fireball",
    },
    spellDefs = {
        icebarrier = { label = "Barrera de hielo",    ids = { 11426 }, names = { "Ice Barrier", "Barrera de hielo" } },
        frostnova  = { label = "Nova de escarcha",    ids = { 122 },   names = { "Frost Nova", "Nova de escarcha" } },
        fireblast  = { label = "Explosión de fuego",  ids = { 2136 },  names = { "Fire Blast", "Explosión de fuego" } },
        cone       = { label = "Cono de frío",        ids = { 120 },   names = { "Cone of Cold", "Cono de frío" } },
        scorch     = { label = "Agostar",             ids = { 2948 },  names = { "Scorch", "Agostar" } },
        frostbolt  = { label = "Descarga de escarcha",ids = { 116 },   names = { "Frostbolt", "Descarga de escarcha" } },
        fireball   = { label = "Bola de fuego",       ids = { 133 },   names = { "Fireball", "Bola de fuego" } },
    },
    dotDuration = {},
    rules = {
        default = {
            { key = "icebarrier", note = "Escudo",             test = function(s) return (s.combat or s.hasTarget) and not s.hasBuff("icebarrier") end },
            { key = "frostnova",  note = "Inmovilizar melee",  test = function(s) return s.hasTarget and s.melee end },
            { key = "cone",       note = "Ralentizar cerca",   test = function(s) return s.hasTarget and s.melee end },
            { key = "fireblast",  note = "Instantáneo",        test = function(s) return s.hasTarget and s.ranged end },
            { key = "frostbolt",  note = "Control y daño",     test = function(s) return s.hasTarget end },
            { key = "scorch",     note = "Casteo rápido",      test = function(s) return s.hasTarget end },
            { key = "fireball",   note = "Daño principal",     test = function(s) return s.hasTarget end },
        },
    },
}

-- ---------------------------------------------------------------------------
-- BRUJO (PvP)
-- ---------------------------------------------------------------------------
ns.classes.WARLOCK = {
    label = "Brujo",
    icon = "Interface\\Icons\\Spell_Shadow_ShadowBolt",
    usesCombo = false,
    powerType = 0,
    meleeKeys = {},
    rangedKeys = { "shadowbolt", "corruption", "agony", "immolate" },
    spellOrder = {
        "deathcoil", "agony", "corruption", "immolate",
        "siphon", "conflagrate", "shadowburn", "shadowbolt",
    },
    spellDefs = {
        deathcoil   = { label = "Espiral de la muerte",      ids = { 6789 },  names = { "Death Coil", "Espiral de la muerte" } },
        agony       = { label = "Maldición de agonía",       ids = { 980 },   names = { "Curse of Agony", "Maldición de agonía" } },
        corruption  = { label = "Corrupción",                ids = { 172 },   names = { "Corruption", "Corrupción" } },
        immolate    = { label = "Inmolar",                   ids = { 348 },   names = { "Immolate", "Inmolar" } },
        siphon      = { label = "Succionar vida",            ids = { 18265 }, names = { "Siphon Life", "Succionar vida" } },
        conflagrate = { label = "Conflagrar",                ids = { 17962 }, names = { "Conflagrate", "Conflagrar" } },
        shadowburn  = { label = "Quemadura de las sombras",  ids = { 17877 }, names = { "Shadowburn", "Quemadura de las sombras" } },
        shadowbolt  = { label = "Descarga de las sombras",   ids = { 686 },   names = { "Shadow Bolt", "Descarga de las sombras" } },
    },
    dotDuration = { agony = 24, corruption = 18, immolate = 15, siphon = 30 },
    rules = {
        default = {
            { key = "deathcoil",   note = "Miedo instantáneo", test = function(s) return s.hasTarget and s.combat and s.ranged end },
            { key = "corruption",  note = "DoT instantáneo",   test = function(s) return s.hasTarget and not ns.TimerActive("corruption") end },
            { key = "agony",       note = "Maldición",         test = function(s) return s.hasTarget and not ns.TimerActive("agony") end },
            { key = "siphon",      note = "Drenar vida",       test = function(s) return s.hasTarget and not ns.TimerActive("siphon") end },
            { key = "immolate",    note = "DoT de fuego",      test = function(s) return s.hasTarget and not ns.TimerActive("immolate") end },
            { key = "conflagrate", note = "Burst de fuego",    test = function(s) return s.hasTarget and ns.TimerActive("immolate") end },
            { key = "shadowburn",  note = "Remate instantáneo",test = function(s) return s.hasTarget end },
            { key = "shadowbolt",  note = "Daño principal",    test = function(s) return s.hasTarget end },
        },
    },
}

-- ---------------------------------------------------------------------------
-- SACERDOTE (PvP)
-- ---------------------------------------------------------------------------
ns.classes.PRIEST = {
    label = "Sacerdote",
    icon = "Interface\\Icons\\Spell_Holy_PowerWordShield",
    usesCombo = false,
    powerType = 0,
    meleeKeys = { "scream" },
    rangedKeys = { "swp", "mindblast", "smite" },
    spellOrder = {
        "shield", "scream", "swp", "plague", "mindblast", "mindflay", "smite",
    },
    spellDefs = {
        shield    = { label = "Palabra de poder: escudo",      ids = { 17 },    names = { "Power Word: Shield", "Palabra de poder: escudo" } },
        scream    = { label = "Alarido psíquico",              ids = { 8122 },  names = { "Psychic Scream", "Alarido psíquico" } },
        swp       = { label = "Palabra de las sombras: dolor", ids = { 589 },   names = { "Shadow Word: Pain", "Palabra de las sombras: dolor" } },
        plague    = { label = "Peste devoradora",              ids = { 2944 },  names = { "Devouring Plague", "Peste devoradora" } },
        mindblast = { label = "Explosión mental",              ids = { 8092 },  names = { "Mind Blast", "Explosión mental" } },
        mindflay  = { label = "Tortura mental",                ids = { 15407 }, names = { "Mind Flay", "Tortura mental" } },
        smite     = { label = "Punición",                      ids = { 585 },   names = { "Smite", "Punición" } },
    },
    dotDuration = { swp = 18, plague = 24 },
    rules = {
        default = {
            { key = "shield",    note = "Escudo",           test = function(s) return (s.combat or s.hasTarget) and not s.hasBuff("shield") end },
            { key = "scream",    note = "Miedo en melee",   test = function(s) return s.hasTarget and s.melee end },
            { key = "swp",       note = "DoT",              test = function(s) return s.hasTarget and not ns.TimerActive("swp") end },
            { key = "plague",    note = "DoT racial",       test = function(s) return s.hasTarget and not ns.TimerActive("plague") end },
            { key = "mindblast", note = "Burst sombras",    test = function(s) return s.hasTarget end },
            { key = "mindflay",  note = "Ralentizar/daño",  test = function(s) return s.hasTarget end },
            { key = "smite",     note = "Daño sagrado",     test = function(s) return s.hasTarget end },
        },
    },
}

-- ---------------------------------------------------------------------------
-- CHAMAN (PvP)
-- ---------------------------------------------------------------------------
ns.classes.SHAMAN = {
    label = "Chamán",
    icon = "Interface\\Icons\\Spell_Nature_Lightning",
    usesCombo = false,
    powerType = 0,
    meleeKeys = { "stormstrike" },
    rangedKeys = { "lightning", "frostshock", "earthshock" },
    spellOrder = {
        "lshield", "stormstrike", "frostshock", "flameshock",
        "earthshock", "chain", "lightning",
    },
    spellDefs = {
        lshield     = { label = "Escudo de relámpagos",    ids = { 324 },   names = { "Lightning Shield", "Escudo de relámpagos" } },
        stormstrike = { label = "Golpe de tormenta",       ids = { 17364 }, names = { "Stormstrike", "Golpe de tormenta" } },
        frostshock  = { label = "Choque de escarcha",      ids = { 8056 },  names = { "Frost Shock", "Choque de escarcha" } },
        flameshock  = { label = "Choque de llamas",        ids = { 8050 },  names = { "Flame Shock", "Choque de llamas" } },
        earthshock  = { label = "Choque de tierra",        ids = { 8042 },  names = { "Earth Shock", "Choque de tierra" } },
        chain       = { label = "Cadena de relámpagos",    ids = { 421 },   names = { "Chain Lightning", "Cadena de relámpagos" } },
        lightning   = { label = "Descarga de relámpagos",  ids = { 403 },   names = { "Lightning Bolt", "Descarga de relámpagos" } },
    },
    dotDuration = { flameshock = 12 },
    rules = {
        default = {
            { key = "lshield",     note = "Escudo propio",     test = function(s) return (s.combat or s.hasTarget) and not s.hasBuff("lshield") end },
            { key = "stormstrike", note = "Golpe melee",       test = function(s) return s.hasTarget and s.melee end },
            { key = "frostshock",  note = "Ralentizar",        test = function(s) return s.hasTarget and s.ranged end },
            { key = "flameshock",  note = "DoT de fuego",      test = function(s) return s.hasTarget and not ns.TimerActive("flameshock") end },
            { key = "earthshock",  note = "Interrumpir/burst", test = function(s) return s.hasTarget end },
            { key = "chain",       note = "Burst",             test = function(s) return s.hasTarget end },
            { key = "lightning",   note = "Daño principal",    test = function(s) return s.hasTarget end },
        },
    },
}

-- ---------------------------------------------------------------------------
-- PALADIN (PvP)
-- ---------------------------------------------------------------------------
ns.classes.PALADIN = {
    label = "Paladín",
    icon = "Interface\\Icons\\Spell_Holy_SealOfMight",
    usesCombo = false,
    powerType = 0,
    meleeKeys = { "hoj", "judgement" },
    rangedKeys = { "how", "exorcism" },
    spellOrder = {
        "sealcmd", "sealright", "hoj", "how", "judgement", "consecration", "exorcism",
    },
    spellDefs = {
        sealcmd      = { label = "Sello de orden",      ids = { 20375 }, names = { "Seal of Command", "Sello de orden" } },
        sealright    = { label = "Sello de rectitud",   ids = { 21084 }, names = { "Seal of Righteousness", "Sello de rectitud" } },
        hoj          = { label = "Martillo de justicia",ids = { 853 },   names = { "Hammer of Justice", "Martillo de justicia" } },
        how          = { label = "Martillo de cólera",  ids = { 24275 }, names = { "Hammer of Wrath", "Martillo de cólera" } },
        judgement    = { label = "Sentencia",           ids = { 20271 }, names = { "Judgement", "Sentencia" } },
        consecration = { label = "Consagración",        ids = { 26573 }, names = { "Consecration", "Consagración" } },
        exorcism     = { label = "Exorcismo",           ids = { 879 },   names = { "Exorcism", "Exorcismo" } },
    },
    dotDuration = {},
    rules = {
        default = {
            { key = "sealcmd",      note = "Activar sello",  test = function(s) return (s.combat or s.hasTarget) and not s.hasBuff("sealcmd") and not s.hasBuff("sealright") end },
            { key = "sealright",    note = "Activar sello",  test = function(s) return (s.combat or s.hasTarget) and not s.hasBuff("sealcmd") and not s.hasBuff("sealright") end },
            { key = "hoj",          note = "Aturdir",        test = function(s) return s.hasTarget and s.melee end },
            { key = "how",          note = "Rematar (<20%)", test = function(s) return s.hasTarget and s.isUsable("how") end },
            { key = "judgement",    note = "Sentenciar",     test = function(s) return s.hasTarget and (s.hasBuff("sealcmd") or s.hasBuff("sealright")) end },
            { key = "consecration", note = "Área en melee",  test = function(s) return s.hasTarget and s.melee end },
            { key = "exorcism",     note = "Daño a distancia", test = function(s) return s.hasTarget and s.isUsable("exorcism") end },
        },
    },
}
