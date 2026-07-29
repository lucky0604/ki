std = "lua51"
codes = true
max_line_length = 120
ignore = {
    "212",
}
exclude_files = {
    "tests/fixtures/compliance/**",
    "dist/**",
    "build/**",
}
globals = {
    "Ki",
    "C_AssistedCombat",
    "C_Spell",
    "Enum",
    "GetBindingKey",
    "GetLocale",
    "GetRuneCooldown",
    "GetTime",
    "UnitPower",
    "UnitPowerMax",
}
