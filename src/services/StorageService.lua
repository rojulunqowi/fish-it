--!nonstrict
local Storage = {}
Storage.__index = Storage
function Storage.new(runtime, config, logger)
    return setmetatable({ runtime = runtime, config = config, logger = logger, path = "AZVA_Fish_It.json", memory = nil }, Storage)
end
function Storage:Export() return self.config:Encode(true) end
function Storage:Import(raw) return self.config:Decode(raw) end
function Storage:Save()
    local raw, err = self:Export()
    if not raw then return false, err end
    self.memory = raw
    if self.runtime.capabilities.File ~= "Available" then
        self.logger:Write("WARNING", "Storage", "Saved in memory for this session")
        return true, "Session only"
    end
    local ok, failure = pcall(self.runtime.write, self.path, raw)
    if not ok then self.logger:Write("ERROR", "Storage", "File write failed"); return false, "File write failed" end
    self.logger:Write("SUCCESS", "Storage", "Configuration saved")
    return true, "Saved"
end
function Storage:Load()
    local raw = self.memory
    if self.runtime.capabilities.File == "Available" then
        local ok, result = pcall(self.runtime.read, self.path)
        if ok then raw = result end
    end
    if not raw then return false, "No saved configuration" end
    local ok, err = self:Import(raw)
    self.logger:Write(ok and "SUCCESS" or "WARNING", "Storage", ok and "Configuration loaded" or "Invalid configuration ignored")
    return ok, err
end
return Storage
