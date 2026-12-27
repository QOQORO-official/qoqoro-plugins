local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
local function fieldVal(name, fallback)
  local v = ActiveDocument.Fields(name).Value
  if v == nil or trim(v) == "" then return fallback or "" end
  return trim(v)
end
local function findTable(name)
  for _, t in ActiveDocument.Tables do if t.Name == name then return t end end
  return nil
end
local src = findTable("Base_Data") or (#ActiveDocument.Tables >= 1 and ActiveDocument.Tables(1) or nil)
if not src then error("No Base table found to sync.", 2) end
local path = fieldVal("BaseSheetPath", "bases/database.csv")
local storage = fieldVal("BaseStorage", "auto")
local sheetName = fieldVal("BaseName", "Base")
local cells = src.Cells
Sheet.Save(path, cells, { storage = storage, sheetName = sheetName })
ActiveDocument.Fields("BaseLastSync").Value = ActiveDocument.Now:sub(1, 19) .. " -> " .. path .. " (" .. storage .. ")"
print("Pushed " .. tostring(#cells) .. " row(s) to " .. path .. " (" .. storage .. ")")
