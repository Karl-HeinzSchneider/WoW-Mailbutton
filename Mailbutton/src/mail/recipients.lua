local _, app = ...
local recipients = {}
app.recipients = recipients

-- One session-only snapshot; never add undo state to saved variables.
function recipients:Remember()
    self.undoNames = {}
    self.undoOwnership = {}
    for name, enabled in pairs(app.db.factionrealm.nameTable) do
        self.undoNames[name] = enabled
        self.undoOwnership[name] = app.db.factionrealm.ownCharacters[name]
    end
end

function recipients:Undo()
    if not self.undoNames then
        return false
    end
    local saved = app.db.factionrealm.nameTable
    local ownership = app.db.factionrealm.ownCharacters
    for name in pairs(ownership) do
        ownership[name] = nil
    end
    for name in pairs(saved) do
        saved[name] = nil
    end
    for name, enabled in pairs(self.undoNames) do
        saved[name] = enabled
        ownership[name] = self.undoOwnership[name]
    end
    self.undoNames = nil
    self.undoOwnership = nil
    app.mail:Refresh()
    return true
end

function recipients:IsDoubleNameClient()
    -- Current Forever clients have their own project ID; Retail is also mainline.
    if WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT then
        return true
    end
    -- Earlier Forever builds reported mainline. Accept patches in the 1.60.x series.
    if type(GetBuildInfo) ~= "function" then
        return false
    end
    local _, _, _, interface = GetBuildInfo()
    interface = tonumber(interface)
    return interface ~= nil and interface >= 16000 and interface < 16100
end

function recipients:Example()
    return self:IsDoubleNameClient() and "Sylvanas Windrunner" or "Sylvanas"
end

-- Count UTF-8 characters rather than bytes; preserve the user's spelling.
-- These are input guardrails, not a replacement for the server's name rules.
local function usablePart(part, limit)
    if not part or not part:find("[%w\128-\255]") then
        return false
    end
    local _, length = part:gsub("[^\128-\191]", "")
    return length <= limit
end

function recipients:Validate(name)
    local valid = type(name) == "string" and not name:find("[|%c]")
    if valid then
        if self:IsDoubleNameClient() then
            local first, last = name:match("^(%S+) (%S+)$")
            -- Forever supports longer first/last names than standard clients.
            valid = usablePart(first, 32) and usablePart(last, 32)
        else
            local character, realm = name:match("^([^%s%-]+)%-(%S+)$")
            if character then
                valid = usablePart(character, 12) and usablePart(realm, 64)
            else
                valid = name:match("^%S+$") ~= nil and not name:find("-", 1, true) and usablePart(name, 12)
            end
        end
    end
    if not valid then
        return false,
            "Enter "
                .. (self:IsDoubleNameClient() and "a first and last name" or "a single name (optionally Name-Realm)")
                .. ", e.g. "
                .. self:Example()
                .. (
                    self:IsDoubleNameClient() and " (up to 32 characters each)."
                    or " (name up to 12, realm up to 64 characters)."
                )
    end
    return true
end

function recipients:Export()
    return table.concat(self:List(), "\n")
end

-- Validate the whole paste before changing saved data. Spaces belong to names.
function recipients:Import(text, replace)
    if type(text) ~= "string" then
        return false, "Paste a list of recipients first."
    end
    local names, seen = {}, {}
    for line in (text .. "\n"):gmatch("([^\n]*)\n") do
        local name = line:match("^%s*(.-)%s*$")
        if name ~= "" then
            local valid, message = self:Validate(name)
            if not valid then
                return false, message
            end
            if not seen[name:lower()] then
                names[#names + 1] = name
                seen[name:lower()] = true
            end
        end
    end
    if #names == 0 and not replace then
        return false, "Paste at least one recipient to import."
    end
    local saved = app.db.factionrealm.nameTable
    if replace then
        self:Remember()
        for name in pairs(saved) do
            saved[name] = nil
        end
    end
    -- Retained names keep their flags, including case-only edits in the editor.
    local ownership = app.db.factionrealm.ownCharacters
    local previousOwnership = {}
    for name, own in pairs(ownership) do
        previousOwnership[name:lower()] = own
    end
    for _, name in ipairs(names) do
        if not self:Find(name) then
            if not replace then
                self.undoNames = nil
            end
            saved[name] = true
            ownership[name] = previousOwnership[name:lower()]
        end
    end
    for name in pairs(ownership) do
        if not saved[name] then
            ownership[name] = nil
        end
    end
    app.mail:Refresh()
    return true
end

function recipients:List(grouped)
    local names = {}
    for name, enabled in pairs(app.db.factionrealm.nameTable) do
        if enabled then
            names[#names + 1] = name
        end
    end
    local ownership = app.db.factionrealm.ownCharacters
    local function group(name)
        if ownership[name] == true then
            return 1
        elseif ownership[name] == false then
            return 3
        end
        return 2
    end
    table.sort(names, function(a, b)
        if grouped and group(a) ~= group(b) then
            return group(a) < group(b)
        end
        local lowerA, lowerB = a:lower(), b:lower()
        return lowerA == lowerB and a < b or lowerA < lowerB
    end)
    return names
end

function recipients:Find(name)
    -- Lua lower() only folds ASCII reliably. Do not transliterate or merge
    -- accented case variants without a consistent cross-client Unicode API.
    for saved in pairs(app.db.factionrealm.nameTable) do
        if saved:lower() == name:lower() then
            return saved
        end
    end
end

function recipients:Add(name, own)
    name = type(name) == "string" and name:match("^%s*(.-)%s*$") or ""
    local valid, message = self:Validate(name)
    if not valid then
        app.logger:chat(message)
        return false
    end
    -- Preserve UTF-8 spelling and realm capitalization instead of byte-wise title casing.
    local saved = self:Find(name)
    if not saved then
        self.undoNames = nil
        app.db.factionrealm.nameTable[name] = true
    end
    if type(own) == "boolean" then
        self.undoNames = nil
        app.db.factionrealm.ownCharacters[saved or name] = own
    end
    app.mail:Refresh()
    return true
end

function recipients:IdentifyPlayer()
    local name = UnitName("player")
    if not name or name == "" then
        return
    end
    -- Also recognize an existing Name-Realm entry for this character.
    local realm = GetRealmName()
    if realm then
        local qualified = self:Find(name .. "-" .. realm:gsub("%s", ""))
        if qualified then
            app.db.factionrealm.ownCharacters[qualified] = true
        end
    end
    self:Add(name, true)
end

function recipients:Remove(name)
    name = type(name) == "string" and name:match("^%s*(.-)%s*$") or ""
    local saved = self:Find(name)
    if saved then
        self:Remember()
        app.db.factionrealm.nameTable[saved] = nil
        app.db.factionrealm.ownCharacters[saved] = nil
    end
    app.mail:Refresh()
    return saved ~= nil
end
