-- Ascendance Beta Read-Only SDK Probe
-- Place in <GameDir>\reframework\autorun\ ONLY during Phase 3 Step 9.
-- Strictly read-only: queries TDB version, singletons, type definitions, and writes optional diagnostic summary to reframework/data/beta_sdk_probe.txt.

local probe = {
    last_run = "Not run yet",
    lines = {},
    summary_text = "",
}

local TARGET_SINGLETONS = {
    "app.PlayerManager",
    "app.SaveDataManager",
    "app.EquipManager",
    "app.ItemManager",
    "app.ArmorManager",
    "app.WeaponManager",
    "app.SkillManager",
    "app.GuiManager",
    "app.NetworkManager",
}

local TARGET_NATIVE_SINGLETONS = {
    "via.SceneManager",
    "via.Application",
}

local TARGET_TYPES = {
    "app.PlayerManager",
    "app.SaveDataManager",
    "app.EquipManager",
    "app.ItemManager",
    "app.ArmorDef",
    "app.WeaponDef",
    "app.SkillDef",
    "app.user_data.ArmorData",
    "app.user_data.WeaponData",
    "app.user_data.SkillData",
    "via.SceneManager",
    "via.GameObject",
}

local function safe_call(fn, ...)
    local ok, res = pcall(fn, ...)
    if ok then
        return true, res
    end
    return false, tostring(res)
end

local function run_probe()
    local out = {}
    local function add(s)
        table.insert(out, s)
    end

    add("=== MHWilds Ascendance Beta Read-Only SDK Probe ===")

    -- 1. TDB Version
    local ok_tdb, tdb_ver = safe_call(sdk.get_tdb_version)
    add(string.format("TDB Version: %s", ok_tdb and tostring(tdb_ver) or ("ERROR: " .. tdb_ver)))

    -- 2. Native singletons (read-only lookup)
    add("")
    add("-- Native Singletons --")
    for _, name in ipairs(TARGET_NATIVE_SINGLETONS) do
        local ok, ptr = safe_call(sdk.get_native_singleton, name)
        if ok and ptr ~= nil then
            add(string.format("  [OK] %s -> %s", name, tostring(ptr)))
        else
            add(string.format("  [--] %s -> nil/unavailable", name))
        end
    end

    -- 3. Managed singletons (read-only lookup)
    add("")
    add("-- Managed Singletons --")
    local found_singletons = 0
    for _, name in ipairs(TARGET_SINGLETONS) do
        local ok, obj = safe_call(sdk.get_managed_singleton, name)
        if ok and obj ~= nil then
            found_singletons = found_singletons + 1
            local ok_td, td = safe_call(function() return obj:get_type_definition() end)
            local td_name = (ok_td and td) and td:get_full_name() or "?"
            add(string.format("  [OK] %s (type=%s)", name, tostring(td_name)))
        elseif ok then
            add(string.format("  [--] %s -> nil (may not be initialized on current screen)", name))
        else
            add(string.format("  [ERR] %s -> %s", name, tostring(obj)))
        end
    end
    add(string.format("Managed singletons non-nil: %d / %d", found_singletons, #TARGET_SINGLETONS))

    -- 4. Type definitions & field/method counts (read-only metadata)
    add("")
    add("-- Type Definitions (Metadata Only) --")
    local found_types = 0
    for _, name in ipairs(TARGET_TYPES) do
        local ok, td = safe_call(sdk.find_type_definition, name)
        if ok and td ~= nil then
            found_types = found_types + 1
            local ok_f, fields = safe_call(function() return td:get_fields() end)
            local ok_m, methods = safe_call(function() return td:get_methods() end)
            local ok_s, size = safe_call(function() return td:get_size() end)
            local nf = (ok_f and fields) and #fields or -1
            local nm = (ok_m and methods) and #methods or -1
            local sz = (ok_s and size) and size or -1
            add(string.format("  [OK] %s | size=%d | fields=%d | methods=%d", name, sz, nf, nm))
        elseif ok then
            add(string.format("  [--] %s -> not found in TDB", name))
        else
            add(string.format("  [ERR] %s -> %s", name, tostring(td)))
        end
    end
    add(string.format("Type definitions found: %d / %d", found_types, #TARGET_TYPES))

    probe.lines = out
    probe.summary_text = table.concat(out, "\n")
    probe.last_run = os.date("%Y-%m-%d %H:%M:%S")
end

re.on_draw_ui(function()
    if imgui.tree_node("Ascendance Beta Read-Only SDK Probe") then
        imgui.text("Last run: " .. probe.last_run)

        if imgui.button("Run Read-Only Probe") then
            run_probe()
        end

        imgui.same_line()

        if imgui.button("Save to reframework/data/beta_sdk_probe.txt") then
            if #probe.lines == 0 then
                run_probe()
            end
            local ok, err = safe_call(function()
                if fs and fs.write then
                    fs.write("beta_sdk_probe.txt", probe.summary_text .. "\n")
                else
                    local f = assert(io.open("beta_sdk_probe.txt", "w"))
                    f:write(probe.summary_text .. "\n")
                    f:close()
                end
            end)
            if ok then
                probe.last_run = probe.last_run .. " (saved)"
            else
                probe.last_run = probe.last_run .. " (save error: " .. tostring(err) .. ")"
            end
        end

        for _, line in ipairs(probe.lines) do
            imgui.text(line)
        end

        imgui.tree_pop()
    end
end)
