local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
local function fieldVal(name, fallback)
  local v = ActiveDocument.Fields(name).Value
  if v == nil or trim(v) == "" then return fallback or "" end
  return trim(v)
end
local path = fieldVal("BaseSheetPath", "bases/database.csv")
local rec = Sheet.Read(path) or Sheet.Active
if not rec or not rec.Rows or #rec.Rows == 0 then
  error("No rows found for '" .. path .. "'. Open QoqoroSheet or save the sheet first.", 2)
end
local tbl = Sheet.SyncToTable(rec.Path ~= "" and rec.Path or path, "Base_Data")
tbl:SetRowFill(1, "#f7f6f3")
ActiveDocument.Fields("BaseLastSync").Value = ActiveDocument.Now:sub(1, 19) .. " <- " .. (rec.Path or path) .. " (" .. (rec.Storage or Sheet.Storage) .. ")"
print("Pulled " .. tostring(#rec.Rows) .. " row(s) from " .. (rec.Path or path) .. " into Base_Data")
