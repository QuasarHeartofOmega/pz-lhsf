-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- SERVER entry point. Logic was consolidated into shared/LHSF/Commands.lua (S05,
-- lesson u9) so it is visible in SP; this file loads the core + server transport
-- and wires the single OnClientCommand receiver. Kept as the legacy facade entry
-- (handleForPlayer/registerSnapshot/reset) for the Registry transport tests.
LHSF = LHSF or {}
if not LHSF.Commands then
    dofile("42/media/lua/shared/LHSF/Commands.lua")
end
if not LHSF.ServerNet then
    dofile("42/media/lua/server/LHSF/Net.lua")
end

if Events and Events.OnClientCommand then
    Events.OnClientCommand.Add(LHSF.ServerNet.dispatch)
end

return LHSF.Commands
