local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Locales/zhCN.lua")

local messages = {
    ADDON_NAME = "ki",
    ERROR_MISSING_TRANSLATION = "缺少翻译：{key}",
    ERROR_NOT_IMPLEMENTED = "此构建尚未实现该功能。",
    UI_REVIEW_TITLE = "练习复盘",
    UI_REVIEW_POSSIBLE_MEANING = "这可能表示存在让资源继续流动的机会。",
}

local registration = Ki.registerModule(
    "Locales.zhCN",
    { "Locales.Registry" },
    function(dependencies)
        local result = dependencies["Locales.Registry"].register("zhCN", messages)
        assert(result.ok, result.code)
        return messages
    end
)

assert(registration.ok, registration.code)
