-- LHSF (Let's have some fun) | original mod & assets: see CREDITS.md
-- CLIENT ONLY. Rendering contract (stub, no engine calls yet):
--  * draw ONLY the own actor; other actors are read-only mirrors of server state;
--  * never write coordinates every frame: placement once, correction on actual drift;
--  * explicit animation slots (slot/offset/facing), never "last gender-matching fit"
--    (that flipped F/F roles between screens in the predecessor).
LHSF = LHSF or {}
LHSF.Renderer = { mirrors = {} }

function LHSF.Renderer.applySceneState(state)
    if type(state) ~= "table" or type(state.sceneKey) ~= "string" then
        return false
    end
    LHSF.Renderer.mirrors[state.sceneKey] = state
    return true
end

function LHSF.Renderer.isOwnActor(handle)
    return LHSF.Net ~= nil and LHSF.Net.handle == handle
end

function LHSF.Renderer.reset()
    LHSF.Renderer.mirrors = {}
end

return LHSF.Renderer