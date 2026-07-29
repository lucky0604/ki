local Manifest = dofile("scripts/manifest_lib.lua")

return function(channel, context)
    rawset(_G, "Ki", nil)
    local Ki = dofile("Bootstrap.lua")
    local loaded = assert(Manifest.load().value)
    local ordered = assert(Manifest.order(loaded, channel or "i0").value)
    for _, path in ipairs(ordered) do
        if path ~= "Bootstrap.lua" then
            dofile(path)
        end
    end
    local booted = Ki.boot(context or {})
    assert(booted.ok, booted.code)
    return Ki
end
