local Ki = assert(rawget(_G, "Ki"), "Bootstrap.lua must load before Frost Locales/zhCN.lua")

local messages = {
    FROST_INSIGHT_RUNE_CAP = "本次练习记录到全部符文就绪共 {seconds} 秒。",
    FROST_LIMITATION_CONTEXT = "ki 无法判断战斗机制移动，也无法判断保留资源是否出于有意。",
    FROST_GOAL_RESOURCE_FLOW = "下一次练习中，留意六枚符文同时保持就绪的时段。",
    FROST_GOAL_PRACTICE_BASICS = "完成一次手动冰霜练习，并查看事实型技能时间线。",
    FROST_COURSE_RESOURCES_TITLE = "冰霜资源基础",
    FROST_COURSE_RUNES = "多个核心技能会消耗符文，符文会随时间恢复。",
    FROST_COURSE_RUNIC_POWER = "消耗符文通常会产生符文能量，供其他技能使用。",
    FROST_COURSE_IDLE_RESOURCES = "资源长期闲置只是一项观察，不代表自动判定。",
    FROST_COURSE_HUD = "HUD 会显示可观察的资源，以及可用时的官方提示。",
    FROST_CARD_OBLITERATE = "湮灭消耗符文；是否可用及优先级仍取决于游戏情境。",
    FROST_CARD_FROST_STRIKE = "冰霜打击消耗符文能量；ki 不计算最优循环。",
    FROST_CARD_REMORSELESS_WINTER = "冷酷严冬是代表性伤害技能；官方提示并不等同于完整增益规划。",
    FROST_CARD_GUIDANCE_DELAY = "延迟模式只改变提示出现时间；ki 不会自动修改此设置。",
}

local registration = Ki.registerModule(
    "Classes.DeathKnight.Frost.Locales.zhCN",
    { "Locales.zhCN", "Locales.Registry", "Classes.DeathKnight.Frost.Locales.enUS" },
    function(dependencies)
        local result = dependencies["Locales.Registry"].extend("zhCN", "FROST", messages)
        assert(result.ok, result.code)
        return messages
    end
)

assert(registration.ok, registration.code)
