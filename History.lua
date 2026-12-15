local ADDON, ns = ...

-- Cada hechizo se identifica primero por el ID del rango 1 (independiente del idioma)
-- y, si ese ID no existe en Forever, por nombre en ingles o espanol.
ns.spellOrder = {
    "cat", "bear", "dire", "prowl", "pounce", "ravage",
    "shred", "claw", "rake", "ferocious", "bash", "maul",
}

ns.spellDefs = {
    cat       = { label = "Forma felina",     ids = { 768 },  names = { "Cat Form", "Forma felina" } },
    bear      = { label = "Forma de oso",     ids = { 5487 }, names = { "Bear Form", "Forma de oso" } },
    dire      = { label = "Forma de oso nefasto", ids = { 9634 }, names = { "Dire Bear Form", "Forma de oso nefasto" } },
    prowl     = { label = "Acechar",          ids = { 5215 }, names = { "Prowl", "Acechar" } },
    pounce    = { label = "Abalanzarse",      ids = { 9005 }, names = { "Pounce", "Abalanzarse" } },
    ravage    = { label = "Devastar",         ids = { 6785 }, names = { "Ravage", "Devastar" } },
    shred     = { label = "Triturar",         ids = { 5221 }, names = { "Shred", "Triturar" } },
    claw      = { label = "Zarpa",            ids = { 1082 }, names = { "Claw", "Zarpa" } },
    rake      = { label = "Arañazo / Rake",   ids = { 1822 }, names = { "Rake", "Arañazo" } },
    ferocious = { label = "Mordedura feroz",  ids = { 22568 }, names = { "Ferocious Bite", "Mordedura feroz" } },
    bash      = { label = "Machada",          ids = { 5211 }, names = { "Bash", "Machada" } },
    maul      = { label = "Magullar",         ids = { 6807 }, names = { "Maul", "Magullar" } },
}

-- Duracion aproximada (segundos) de los sangrados que seguimos por nuestra cuenta
ns.dotDuration = { rake = 9 }
