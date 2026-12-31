-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- Alias ONLY. ZombolewdRegistries (42/media/registries.lua) and the zombolewd:*
-- trait namespace are asset-level ids written into characters: renaming them
-- loses traits on old saves. The namespace must NOT change.
-- Value is nil until the B42 registries.lua asset is imported (see ASSETS_MISSING.md).
LHSF = LHSF or {}

local Traits = ZombolewdRegistries
LHSF.Traits = Traits

return LHSF.Traits