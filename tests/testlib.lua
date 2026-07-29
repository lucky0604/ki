local Test = {
    cases = {},
}

function Test.case(name, callback)
    Test.cases[#Test.cases + 1] = {
        name = name,
        callback = callback,
    }
end

function Test.equal(expected, actual, message)
    if expected ~= actual then
        error(message or ("expected " .. tostring(expected) .. ", got " .. tostring(actual)), 2)
    end
end

function Test.truthy(value, message)
    if not value then
        error(message or "expected truthy value", 2)
    end
end

function Test.run()
    local failed = 0
    for _, testCase in ipairs(Test.cases) do
        local ok, reason = pcall(testCase.callback)
        if ok then
            io.write("ok - " .. testCase.name .. "\n")
        else
            failed = failed + 1
            io.stderr:write("not ok - " .. testCase.name .. ": " .. tostring(reason) .. "\n")
        end
    end

    if failed > 0 then
        io.stderr:write(string.format("%d test(s) failed\n", failed))
        os.exit(1)
    end
    io.write(string.format("%d test(s) passed\n", #Test.cases))
end

return Test
