-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- CLIENT ONLY. Menus/prompts are stubs (gameplay lands in later slices).
-- Credits panel = static text below; this is credit location #6 (in-game).
-- The options tab "LHSF — Credits" will be registered client-side only in a
-- later slice; never via PZAPI.ModOptions on the server (null there).
LHSF = LHSF or {}
LHSF.UI = {}

LHSF.UI.CREDITS_TEXT = [[
Let's have some fun (LHSF) — original mod & assets:

Original B41: LLZomboLewd — https://github.com/G-Vodan/LLZomboLewd
Commit 96976e9 (2022-02-22). Wiki: https://github.com/G-Vodan/LLZomboLewd/wiki/Project-Zombolewd-Framework

Programmers: Jaivodents, Lizzy the LizardQueen, QueuedResonance
Models: Flipdark95, Herr Jordel
Textures: Stan
SFX: Bullfye
Translations: Jaivodents, AsmodeusBarro
Upstream git contributors: QueuedResonance, G-Vodan, flamingono

B42 port (RU): slava-1a, 4.0.0 — https://www.playground.ru/project_zomboid/file/project_zomboid_seks_s_zombi_i_nps_na_russkom_dlya_versii_b42-1793288
Based on ZomboLewd (b41) and ZomboWin (b41).

LHSF logic rewrite: QuasarHeartofOmega (own Lua code only, MIT — see LICENSE).
Assets belong to the authors above and are NOT covered by the LHSF license.
No permission claim is made for third-party assets. Takedown: contact the repo
owner; disputed assets are removed within 72 hours of a rights holder request.
]]

function LHSF.UI.showCredits()
    return LHSF.UI.CREDITS_TEXT
end

-- Stub: context menu lands in S1.
function LHSF.UI.openMenu()
    return nil
end

-- Stub: prompt rendering lands in S1.
function LHSF.UI.showPrompt(text)
    return text
end

return LHSF.UI