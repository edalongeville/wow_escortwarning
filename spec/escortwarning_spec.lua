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
    local ns = H.load({ quest = ESCORT })
    H.slash("confirm")
    assert.is_false(EscortWarningDB.confirm)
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
  it("alerts without learning anything", function()
    local ns = H.load({ quest = { id = 9, title = "Une évasion", objectives = "Aidez-le." },
      db = { learned = { ["Une évasion"] = true } } })
    assert.is_nil(EscortWarningDB.learned) -- old saved data dropped
    H.fire("QUEST_ACCEPT_CONFIRM", "Laure", "Une évasion")
    assert.are.equal(1, #H.notices)
    assert.truthy(H.notices[1]:find("Laure", 1, true))
    H.fire("QUEST_DETAIL")
    assert.is_false(ns.Warning.BannerShown())
  end)
end)

describe("portrait", function()
  it("puts the whole warning sign over a dark disc in the round portrait", function()
    local ns = H.load()
    local f = H.newFrame("Frame")
    f.PortraitContainer = H.newFrame("Frame")
    f.PortraitContainer.portrait = f.PortraitContainer:CreateTexture()
    local asset
    f.SetPortraitToAsset = function(_, a) asset = a end
    ns.Warning.DressPortrait(f)
    assert.truthy(asset:find("WHITE8X8", 1, true))
    assert.truthy(f.sign._texture:find("AlertNew", 1, true))
    assert.are.equal(34, f.sign._w)
    -- in its own frame, above the template's parts
    assert.are.equal(6, f.signLayer._level)
  end)

  it("does nothing without a portrait", function()
    local ns = H.load()
    local f = H.newFrame("Frame")
    ns.Warning.DressPortrait(f)
    assert.is_nil(f.sign)
  end)
end)

describe("look", function()
  it("copies the bag window's outline layout and background, like ForeverBags", function()
    local ns = H.load()
    local applied
    _G.NineSliceUtil = { ApplyLayoutByName = function(_, name) applied = name end }
    _G.ContainerFrame1 = H.newFrame("Frame")
    _G.ContainerFrame1.NineSlice = { layoutType = "BagLayout" }
    _G.ContainerFrame1.Bg = H.newFrame("Texture")
    _G.ContainerFrame1.Bg._texture = "bag-bg"
    _G.ContainerFrame1.Bg.GetObjectType = function() return "Texture" end
    _G.ContainerFrame1.Bg.GetTexture = function(self) return self._texture end
    local f = H.newFrame("Frame")
    f.NineSlice = {}
    f.Bg = H.newFrame("Texture")
    local look = ns.Warning.CopyDefaultLook(f)
    assert.are.equal("BagLayout", applied)
    assert.are.same({ layout = "BagLayout", background = "Bg" }, look)
    assert.are.equal("bag-bg", f.Bg._texture)
    _G.NineSliceUtil, _G.ContainerFrame1 = nil, nil
  end)

  it("never makes the banner shorter than the portrait corner needs", function()
    H.load()
    H.slash("test")
    assert.is_true(_G.EscortWarningBanner._h >= 120)
    assert.truthy(H.printed[#H.printed]:find("v?", 1, true))
  end)
end)

describe("portrait above the outline", function()
  it("raises the portrait one level above the outline", function()
    local ns = H.load()
    local f = H.newFrame("Frame")
    f.NineSlice = H.newFrame("Frame")
    f.NineSlice:SetFrameLevel(8)
    f.PortraitContainer = H.newFrame("Frame")
    f.PortraitContainer:SetFrameLevel(3)
    ns.Warning.RaisePortrait(f)
    assert.are.equal(9, f.PortraitContainer._level)
  end)
end)

describe("/escort look", function()
  it("saves the banner's and the bag window's geometry", function()
    local ns = H.load()
    _G.ContainerFrame1 = H.newFrame("Frame", "ContainerFrame1")
    H.slash("look")
    assert.is_true(ns.Warning.BannerShown())
    local dump = EscortWarningDB.lookDump
    assert.truthy(dump.banner[1])
    assert.truthy(dump.bag[1])
    assert.truthy(H.printed[#H.printed]:find("SavedVariables", 1, true))
    _G.ContainerFrame1 = nil
  end)
end)

describe("French client", function()
  it("uses the French strings", function()
    local ns = H.load({ locale = "frFR" })
    assert.are.equal("Quête d'escorte", ns.L.BANNER_TITLE)
  end)
end)

describe("/escort test", function()
  it("shows the warning without accepting anything", function()
    local ns = H.load()
    H.slash("test")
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

  it("closes the banner with its close button", function()
    local ns = H.load({ quest = { id = 1, title = "T", objectives = "Escortez X." } })
    H.fire("QUEST_DETAIL")
    local close = _G.EscortWarningBanner.close
    close._scripts.OnClick(close)
    assert.is_false(ns.Warning.BannerShown())
  end)

  it("hides the banner when the popup opens, and keeps it hidden after Not yet", function()
    local ns = H.load({ quest = { id = 1, title = "T", objectives = "Escortez X." } })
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
