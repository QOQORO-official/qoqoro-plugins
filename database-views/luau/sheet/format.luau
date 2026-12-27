local ws = ActiveSheet
local lastR = ws:LastRow()
local lastC = ws:LastColumn()
if lastR < 2 or lastC < 1 then
  MsgBox("Add a header row and at least one data row first.")
  return
end
for c = 1, lastC do
  local hdr = ws:Text(1, c)
  ws:SetCell(1, c, { Value = hdr, Bold = true, Background = "#ede9fe", Color = "#3b0764", Align = "center" })
end
local footerR = lastR + 1
ws:SetCell(footerR, 1, { Value = "Summary (" .. tostring(lastR - 1) .. " rows)", Bold = true, Background = "#f8fafc", Color = "#0f172a" })
for c = 2, lastC do
  local nums = 0
  for r = 2, lastR do
    if type(ws:Cell(r, c)) == "number" then nums += 1 end
  end
  local colLet = ColumnLetters(c)
  if nums >= 1 then
    ws:SetCell(footerR, c, { Formula = "=SUM(" .. colLet .. "2:" .. colLet .. tostring(lastR) .. ")", Bold = true, Background = "#f8fafc", Color = "#1e293b" })
  else
    ws:SetCell(footerR, c, { Formula = "=COUNTA(" .. colLet .. "2:" .. colLet .. tostring(lastR) .. ")", Bold = true, Background = "#f8fafc", Color = "#475569" })
  end
end
