-- Tests for EscortWarning (run from the repo root: busted --lua=lua5.1 spec).
local H = dofile("spec/helpers.lua")

describe("detection", function()
  local D
  before_each(function() D = H.load().Detect end)

  it("recognises English and French escort wording", function()
    assert.is_true(D.IsEscort("Rescue OOX-17/TN!", "Escort OOX-17/TN to safety."))
    -- as shown on Forever (quest 1222)
    assert.is_true(D.IsEscort("Sauvetage du Puant", "Escorter Ignatz \"Puant\" puis discuter avec Morgan Stern à Theramore."))
    assert.is_true(D.IsEscort(nil, "Accompagnez le prisonnier jusqu'à la sortie."))
    assert.is_true(D.IsEscort(nil, "Accompany Gizelton's caravan."))
  end)

  it("recognises protect / protéger, whatever the case", function()
    assert.is_true(D.IsEscort(nil, "Protect Kanati Greycloud from the centaur attack."))
    assert.is_true(D.IsEscort(nil, "Protégez Kinelory jusqu'à ce qu'elle retourne voir Quae."))
    assert.is_true(D.IsEscort("PROTÉGER LE CONVOI", nil))
  end)

  it("uses the words saved in the options, and every language's", function()
    local saved = { frFR = { "délivrez" } }
    assert.is_true(D.IsEscort(nil, "Délivrez le prisonnier.", saved))
    assert.is_false(D.IsEscort(nil, "Escortez X.", { frFR = { "délivrez" }, enUS = { "rescue" } }))
    assert.is_true(D.IsEscort(nil, "Escort X.", saved)) -- English keeps its defaults
  end)

  it("cleans up the words typed", function()
    assert.are.same({ "escort", "protég", "accompagn" }, D.ParseWords(" Escort, PROTÉG ,,escort, accompagn "))
    assert.are.same({}, D.ParseWords("  , "))
    assert.are.equal("escort, protég", D.FormatWords({ "escort", "protég" }))
  end)

  it("ignores other quests and missing text", function()
    assert.is_false(D.IsEscort("Les loups de la forêt", "Tuez 10 loups."))
    assert.is_false(D.IsEscort(nil, nil))
  end)
end)

describe("group readiness", function()
  local R
  before_each(function() R = H.load().Readiness end)

  it("says when you are alone and ready", function()
    local lines, ready = R.Summarize({ { name = "Garzak", isPlayer = true, health = 1 } })
    assert.is_true(ready)
    assert.are.same({ "You are alone." }, lines)
  end)

  it("lists only the members with a problem", function()
    local lines, ready = R.Summarize({
      { name = "Garzak", isPlayer = true, health = 1, mana = 0.3 },
      { name = "Laure", health = 1, far = true },
      { name = "Bob", dead = true, far = true, health = 0 },
      { name = "Zed", offline = true },
      { name = "Ok", health = 0.9, mana = 0.9 },
    })
    assert.is_false(ready)
    assert.are.same({ "You : 30% mana", "Laure : too far", "Bob : dead", "Zed : offline" }, lines)
  end)

  it("reads the party from the game", function()
    local m = H.load({ units = {
      player = { name = "Garzak", hp = 40, hpMax = 100 },
      party1 = { name = "Laure", inRange = false, powerType = 0, mana = 10, manaMax = 100 },
    } }).Readiness.Collect()
    assert.are.equal(2, #m)
    assert.are.equal(0.4, m[1].health)
    assert.is_true(m[2].far)
    assert.are.equal(0.1, m[2].mana)
  end)
end)

describe("secret values", function()
  it("skips health, mana and range when the client keeps them secret", function()
    local ns = H.load({ secret = true, units = {
      player = { name = "Garzak", powerType = 0 },
      party1 = { name = "Laure", powerType = 0 },
    } })
    local m = ns.Readiness.Collect()
    assert.is_nil(m[1].health)
    assert.is_nil(m[1].mana)
    assert.is_false(m[2].far) -- falls back to the follow distance
    local lines, ready = ns.Readiness.Summarize(m)
    assert.is_true(ready)
    assert.are.same({ "Whole group ready." }, lines)
  end)

  it("shows the banner without errors", function()
    local ns = H.load({ secret = true, quest = { id = 1, title = "T", objectives = "Escortez X." } })
    H.fire("QUEST_DETAIL")
    assert.is_true(ns.Warning.BannerShown())
    ns.Warning.RefreshGroup()
  end)
end)

describe("quest window", function()
  local ESCORT = { id = 1, title = "Le chemin de la liberté", objectives = "Escortez Kinelory." }

  it("shows the banner and asks before accepting an escort", function()
    local ns = H.load({ quest = ESCORT })
    H.fire("QUEST_DETAIL")
    assert.is_true(ns.Warning.BannerShown())
    assert.are.equal(1, #H.sounds)

    H.clickAccept()
    assert.are.equal(0, H.accepted)
    assert.are.equal(1, #H.popups)
    assert.truthy(H.popups[1].text:find("Le chemin de la liberté", 1, true))

    H.popups[1].dialog.OnAccept()
    assert.are.equal(1, H.accepted)
    assert.is_false(ns.Warning.BannerShown())
  end)

  it("accepts any other quest straight away", function()
    local ns = H.load({ quest = { id = 2, title = "Les loups", objectives = "Tuez 10 loups." } })
    H.fire("QUEST_DETAIL")
    assert.is_false(ns.Warning.BannerShown())
    H.clickAccept()
    assert.are.equal(1, H.accepted)
    assert.are.equal(0, #H.popups)
  end)

  it("only shows the banner when the confirmation is off", function()
    local ns = H.load({ quest = ESCORT, db = { confirm = false } })
    H.fire("QUEST_DETAIL")
    assert.is_true(ns.Warning.BannerShown())
    H.clickAccept()
    assert.are.equal(1, H.accepted)
  end)

  it("hides the banner when the quest window closes", function()
    local ns = H.load({ quest = ESCORT })
    H.fire("QUEST_DETAIL")
    H.fire("QUEST_FINISHED")
    assert.is_false(ns.Warning.BannerShown())
    H.clickAccept()
    assert.are.equal(1, H.accepted)
  end)
end)

describe("group member starts an escort", function()
  it("alerts with a raid warning", function()
    local ns = H.load()
    H.fire("QUEST_ACCEPT_CONFIRM", "Laure", "Une évasion")
    assert.are.equal(1, #H.notices)
    assert.truthy(H.notices[1]:find("Laure", 1, true))
    assert.is_false(ns.Warning.BannerShown())
  end)
end)

describe("banner look", function()
  local ESCORT = { title = "T", objectives = "Escortez X." }

  it("is a portrait frame with the warning sign as portrait and the quest in the title bar", function()
    H.load({ quest = ESCORT })
    H.fire("QUEST_DETAIL")
    local f = _G.EscortWarningBanner
    assert.truthy(f._portrait:find("AlertNew", 1, true))
    assert.truthy(f._title:find("Escort quest : T", 1, true))
    assert.is_true(f._h >= 120)
  end)

  it("draws the top corners (the portrait ring) above the bottom ones", function()
    H.load({ quest = ESCORT })
    H.fire("QUEST_DETAIL")
    local outline = _G.EscortWarningBanner.NineSlice
    assert.are.equal("OVERLAY2", outline.TopLeftCorner._layer)
    assert.are.equal("OVERLAY2", outline.TopRightCorner._layer)
    assert.are.equal("OVERLAY1", outline.BottomLeftCorner._layer)
    assert.are.equal("OVERLAY1", outline.BottomRightCorner._layer)
  end)

  it("closes with its close button", function()
    local ns = H.load({ quest = ESCORT })
    H.fire("QUEST_DETAIL")
    local close = _G.EscortWarningBanner.CloseButton
    close._scripts.OnClick(close)
    assert.is_false(ns.Warning.BannerShown())
  end)
end)

describe("options page", function()
  local function page()
    local ns = H.load({ settings = true, quest = { title = "Délivrance", objectives = "Délivrez X." } })
    return ns, ns.Options.panel
  end

  it("is registered in the game's Settings, with the version, and opens with /escort", function()
    local ns, panel = page()
    assert.are.equal("EscortWarning", H.settings.registered.name)
    assert.truthy(panel._labels["EscortWarning ?"])
    assert.truthy(panel._labels[ns.L.OPT_INTRO])
    -- two separators: each two fading lines and a diamond turned a quarter
    local diamonds = 0
    for _, t in ipairs(panel._textures) do
      if t._rotation then diamonds = diamonds + 1 end
    end
    assert.are.equal(2, diamonds)
    H.slash("")
    assert.are.equal(H.settings.registered, H.settings.opened)
    assert.truthy(ns)
  end)

  it("turns the confirmation off and on", function()
    local _, panel = page()
    local cb = panel._checks[1]
    assert.is_true(cb._checked)
    cb._checked = false
    cb._scripts.OnClick(cb)
    assert.is_false(EscortWarningDB.confirm)
  end)

  it("shows each language's words and saves what is typed", function()
    local ns, panel = page()
    local fr, en = panel._boxes[1], panel._boxes[2]
    assert.are.equal("escort, accompagn, protég", fr._text)
    assert.are.equal("escort, accompan, protect", en._text)
    assert.are.equal(0, fr._cursor)
    -- filled again, cursor at the start, each time the box shows
    fr._text, fr._cursor = "", nil
    fr._scripts.OnShow(fr)
    assert.are.equal("escort, accompagn, protég", fr._text)
    assert.are.equal(0, fr._cursor)
    fr._text = "escort, Délivr"
    fr._scripts.OnEditFocusLost(fr)
    assert.are.same({ "escort", "délivr" }, EscortWarningDB.words.frFR)
    assert.are.equal("escort, délivr", fr._text)
    H.fire("QUEST_DETAIL")
    assert.is_true(ns.Warning.BannerShown())
  end)

  it("brings the default words back with the Default button or an empty list", function()
    local _, panel = page()
    local fr = panel._boxes[1]
    fr._text = "délivr"
    fr._scripts.OnEditFocusLost(fr)
    panel._buttons[1]._scripts.OnClick(panel._buttons[1])
    assert.is_nil(EscortWarningDB.words.frFR)
    assert.are.equal("escort, accompagn, protég", fr._text)
    fr._text = "   "
    fr._scripts.OnEditFocusLost(fr)
    assert.is_nil(EscortWarningDB.words.frFR)
    -- Escape puts the words back as they were and saves nothing new
    fr._text = "délivr"
    fr._scripts.OnEscapePressed(fr)
    assert.is_nil(EscortWarningDB.words.frFR)
  end)

  it("says so when the game has no Settings panel", function()
    H.load()
    H.slash("")
    assert.truthy(H.printed[#H.printed]:find("could not be opened", 1, true))
  end)
end)

describe("French client", function()
  it("uses the French strings", function()
    local ns = H.load({ locale = "frFR" })
    assert.are.equal("Quête d'escorte", ns.L.BANNER_TITLE)
    assert.truthy(ns.L.OPT_INTRO:find("^Vous prévient"))
  end)
end)

describe("/escort test", function()
  it("shows the warning without accepting anything", function()
    local ns = H.load()
    H.slash("test")
    assert.truthy(H.printed[1]:find("v?", 1, true))
    assert.is_true(ns.Warning.BannerShown())
    assert.are.equal(0, #H.popups)
    assert.are.equal(3, H.timers[1].delay)
    H.runTimers()
    assert.is_false(ns.Warning.BannerShown())
    assert.are.equal(1, #H.popups)
    H.popups[1].dialog.OnAccept()
    assert.are.equal(0, H.accepted)
    assert.is_false(ns.Warning.BannerShown())
  end)

  it("hides the banner when the test is declined", function()
    local ns = H.load()
    H.slash("test")
    H.runTimers()
    H.popups[1].dialog.OnCancel()
    assert.is_false(ns.Warning.BannerShown())
  end)

  it("hides the banner when the popup opens, and keeps it hidden after Not yet", function()
    local ns = H.load({ quest = { title = "T", objectives = "Escortez X." } })
    H.fire("QUEST_DETAIL")
    H.clickAccept()
    assert.is_false(ns.Warning.BannerShown())
    assert.are.equal(0, H.accepted)
    -- a second click on Accept asks again
    H.clickAccept()
    assert.are.equal(2, #H.popups)
    assert.is_false(ns.Warning.BannerShown())
  end)
end)
