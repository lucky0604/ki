local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Adapters/Fake/MemoryStore.lua")

local registration = Ki.registerModule(
    "Adapters.Fake.MemoryStore",
    { "Core.Result" },
    function(dependencies)
        local Result = dependencies["Core.Result"]
        local MemoryStore = {}

        local function deepCopy(value, seen)
            if type(value) ~= "table" then
                return value
            end
            seen = seen or {}
            if seen[value] then
                return nil
            end
            seen[value] = true
            local copy = {}
            for key, child in pairs(value) do
                copy[deepCopy(key, seen)] = deepCopy(child, seen)
            end
            seen[value] = nil
            return copy
        end

        function MemoryStore.new(options)
            options = options or {}
            local schemaVersion = options.schemaVersion or 1
            local durable = assert(deepCopy(options.initial or {}))
            local staged = assert(deepCopy(durable))
            local failWrites = options.failWrites == true
            local migration = options.migration
            local store = {}

            function store:get(key)
                if type(key) ~= "string" then
                    return Result.err("invalid_store_key")
                end
                return Result.ok(deepCopy(staged[key]))
            end

            function store:set(key, value)
                if type(key) ~= "string" then
                    return Result.err("invalid_store_key")
                end
                if failWrites then
                    return Result.err("store_write_failed")
                end
                staged[key] = deepCopy(value)
                return Result.ok("staged")
            end

            function store:commit()
                if failWrites then
                    return Result.err("store_write_failed")
                end
                durable = assert(deepCopy(staged))
                return Result.ok("durable")
            end

            function store:setWriteFailure(enabled)
                failWrites = enabled == true
            end

            function store:migrate(fromVersion)
                if fromVersion == schemaVersion then
                    return Result.ok(schemaVersion)
                end
                if type(migration) ~= "function" then
                    return Result.err("store_migration_unavailable")
                end
                local ok, migrated = pcall(migration, deepCopy(staged), fromVersion, schemaVersion)
                if not ok or type(migrated) ~= "table" then
                    return Result.err("store_migration_failed")
                end
                staged = assert(deepCopy(migrated))
                return Result.ok(schemaVersion)
            end

            function store:snapshot()
                return {
                    schemaVersion = schemaVersion,
                    staged = deepCopy(staged),
                    durable = deepCopy(durable),
                }
            end

            function store:reset()
                durable = {}
                staged = {}
                failWrites = false
            end

            return store
        end

        return MemoryStore
    end
)

assert(registration.ok, registration.code)
