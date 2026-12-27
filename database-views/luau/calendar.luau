-- ── Calendar (month grid) ──
local function dayOfWeek(y, m, d) -- 1 = Monday … 7 = Sunday
	local t = {0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4}
	if m < 3 then y -= 1 end
	local w = (y + y // 4 - y // 100 + y // 400 + t[m] + d) % 7 -- 0 = Sunday
	return w == 0 and 7 or w
end
local function daysIn(y, m)
	local dm = {31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31}
	if m == 2 and ((y % 4 == 0 and y % 100 ~= 0) or y % 400 == 0) then return 29 end
	return dm[m]
end
local function renderCalendar(base)
	local rows = viewRecords(base)
	local _, due = dateCols(base)
	if not due then return tableXml({VIEW_W}, {cell(caption("No date column in Base_Data."))}), "" end
	local month = fieldVal("BaseCalendarMonth", "")
	local y, m = month:match("^(%d%d%d%d)%-(%d%d)$")
	if not y then
		for _, r in rows do
			y, m = trim(r[due]):match("^(%d%d%d%d)%-(%d%d)")
			if y then break end
		end
	end
	if not y then y, m = ActiveDocument.Now:match("^(%d%d%d%d)%-(%d%d)") end
	y, m = tonumber(y), tonumber(m)
	local status = firstOfType(base, "status") or firstOfType(base, "select")
	local byDay, undated = {}, {}
	for _, r in rows do
		local ry, rm, rd = trim(r[due]):match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
		if ry and tonumber(ry) == y and tonumber(rm) == m then
			local d = tonumber(rd)
			byDay[d] = byDay[d] or {}
			table.insert(byDay[d], r)
		elseif not ry then table.insert(undated, r) end
	end
	local ws = scaled({1, 1, 1, 1, 1, 1, 1}, VIEW_W)
	local out, head = {}, {}
	for _, n in {"Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"} do table.insert(head, cell(R(n, {size = 9, color = MUTED}), {borders = borders(LINE, {"b"})})) end
	table.insert(out, table.concat(head))
	local first = dayOfWeek(y, m, 1)
	local total = daysIn(y, m)
	local day = 1 - (first - 1)
	while day <= total do
		local line = {}
		for _ = 1, 7 do
			if day < 1 or day > total then table.insert(line, cell("", {fill = SOFT, borders = borders(LINE)}))
			else
				local xml = R(tostring(day), {size = 9, color = MUTED})
				for _, r in (byDay[day] or {}) do
					local c = colorOf(status and r[status] or "")
					xml ..= R("\n", {size = 4}) .. R(NBSP .. r[base.title] .. NBSP, {size = 8.5, color = c[2], fill = c[1]})
				end
				table.insert(line, cell(xml, {borders = borders(LINE)}))
			end
			day += 1
		end
		table.insert(out, table.concat(line))
	end
	local note = `{MONTHS[m]} {y}  ·  by {due}`
	if #undated > 0 then note ..= `  ·  {#undated} without a date` end
	return tableXml(ws, out, {pad = {6, 6, 10, 6}, responsive = "scroll"}), note
end
