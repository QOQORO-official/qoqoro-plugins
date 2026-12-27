local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
local function fieldVal(name, fallback)
  local v = ActiveDocument.Fields(name).Value
  if v == nil or trim(v) == "" then return fallback or "" end
  return trim(v)
end
local path = fieldVal("BaseSheetPath", "bases/database.xlsx")
local storage = fieldVal("BaseStorage", "auto")
local name = fieldVal("BaseName", "Base")
Sheet.Open({
  path = path,
  table = "Base_Data",
  storage = storage,
  sheetName = name,
})
print("Opening embedded QoqoroSheet for " .. path .. " (" .. storage .. ")")
