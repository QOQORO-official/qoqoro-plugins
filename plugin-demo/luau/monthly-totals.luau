local total = 0
for row = 1, 20 do
  local value = tonumber(Sheet:GetCell(row, 1)) or 0
  total = total + value
end
Sheet:SetCell(21, 1, total)
