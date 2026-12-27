-- ── Timeline (Gantt) ──
local function dayNumber(s) -- days since 1970-01-01
	local y, m, d = trim(s):match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	if not y then return nil end
	y, m, d = tonumber(y), tonumber(m), tonumber(d)
	if m <= 2 then y -= 1; m += 12 end
	return 365 * y + y // 4 - y // 100 + y // 400 + (153 * (m - 3) + 2) // 5 + d - 719469
end
local function renderTimeline(base)
	local rows = viewRecords(base)
	local startCol, endCol = dateCols(base)
	if not endCol then return tableXml({VIEW_W}, {cell(caption("No date columns in Base_Data."))}), "" end
	startCol = startCol or endCol
	local lo, hi
	for _, r in rows do
		local a, b = dayNumber(r[startCol]) or dayNumber(r[endCol]), dayNumber(r[endCol]) or dayNumber(r[startCol])
		if a then lo = math.min(lo or a, a); hi = math.max(hi or b, b) end
	end
	if not lo then return tableXml({VIEW_W}, {cell(caption("No dated records."))}), "" end
	local step = (hi - lo) > 45 and 7 or 1
	local n = (hi - lo) // step + 1
	local labelW = math.min(210, math.floor(VIEW_W * 0.26))
	local ws = {labelW}
	for _ = 1, n do table.insert(ws, (VIEW_W - labelW) / n) end
	local status = firstOfType(base, "status") or firstOfType(base, "select")
	-- the date under each column, from the first record date
	local firstDate
	for _, r in rows do
		for _, c in {startCol, endCol} do
			if dayNumber(r[c]) == lo then firstDate = trim(r[c]) end
		end
	end
	local fy, fm, fd = firstDate:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	fy, fm, fd = tonumber(fy), tonumber(fm), tonumber(fd)
	local labels, weekend = {}, {}
	local cy, cmo, cd = fy, fm, fd
	for i = 1, n do
		labels[i] = step == 1 and tostring(cd) or fmtDate(string.format("%04d-%02d-%02d", cy, cmo, cd), true)
		weekend[i] = step == 1 and dayOfWeek(cy, cmo, cd) >= 6
		for _ = 1, step do
			cd += 1
			if cd > daysIn(cy, cmo) then cd = 1; cmo += 1; if cmo > 12 then cmo = 1; cy += 1 end end
		end
	end
	local out, head = {}, {}
	table.insert(head, cell(R(`{MONTHS[fm]} {fy}`, {size = 9, color = MUTED, bold = true}), {borders = borders(LINE, {"b", "r"})}))
	for i = 1, n do
		table.insert(head, cell(R(labels[i], {size = 7.5, color = FAINT, align = "center"}), {fill = weekend[i] and SOFT or "#ffffff", borders = borders(LINE, {"b"})}))
	end
	table.insert(out, table.concat(head))
	for _, r in rows do
		local a = dayNumber(r[startCol]) or dayNumber(r[endCol])
		local b = dayNumber(r[endCol]) or a
		local depth = r.__depth or 0
		local label = (depth > 0 and R(string.rep("  ", depth) .. "↳ ", {size = 9, color = FAINT}) or "")
			.. R(r[base.title], {size = 9.5, bold = depth == 0})
		local line = {cell(label, {borders = borders(LINE, {"b", "r"})})}
		local c = colorOf(status and r[status] or "")
		for i = 1, n do
			local d0 = lo + (i - 1) * step
			local on = a and d0 + step - 1 >= a and d0 <= b
			local fill = on and c[3] or (weekend[i] and SOFT or "#ffffff")
			table.insert(line, cell(R("", {size = 7}), {fill = fill, borders = borders(on and fill or LINE, {"b"})}))
		end
		table.insert(out, table.concat(line))
	end
	return tableXml(ws, out, {pad = {5, 1, 5, 1}, responsive = "scroll"}), `{startCol} → {endCol}  ·  one column per {step == 1 and "day" or "week"}  ·  colour = {status or "record"}`
end
