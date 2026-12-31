-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- Alias ONLY. ZombolewdRegistries (42/media/registries.lua) and the zombolewd:*
-- trait namespace are asset-level ids written into characters: renaming them
-- loses traits on old saves. The namespace must NOT change.
-- registries.lua is an original B42 asset kept byte-for-byte; it registers
-- traits/body-locations/tags via B42 engine APIs at load time.
LHSF = LHSF or {}

local Traits = ZombolewdRegistries
LHSF.Traits = Traits

return LHSF.Traits