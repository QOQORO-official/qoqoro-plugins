-- ── Chart (horizontal bars) ──
local function renderChart(base)
	local rows = viewRecords(base)
	local x, y, agg = base.cfg.chartX, base.cfg.chartY, base.cfg.chartAgg
	if not base.types[x] then x = firstOfType(base, "status") or base.headers[2] end
	local yNum = base.types[y] == "currency" or base.types[y] == "number" or base.types[y] == "formula"
	if not yNum then agg = "count" end
	local groups = groupOrder(base, x, rows)
	local vals, maxV, total = {}, 0, 0
	for i, g in groups do
		local list = {}
		for _, r in rows do if lower(r[x]) == lower(g) then table.insert(list, toNum(r[y]) or 0) end end
		local v = 0
		if agg == "count" then v = #list
		elseif #list > 0 then
			local s, lo2, hi2 = 0, list[1], list[1]
			for _, q in list do s += q; lo2 = math.min(lo2, q); hi2 = math.max(hi2, q) end
			v = (agg == "avg" and s / #list) or (agg == "min" and lo2) or (agg == "max" and hi2) or s
		end
		vals[i] = v
		maxV = math.max(maxV, v)
		total += v
	end
	local bars = VIEW_W >= 760 and 24 or 14
	local ws = {170}
	for _ = 1, bars do table.insert(ws, 25) end
	table.insert(ws, 110); table.insert(ws, 90)
	ws = scaled(ws, VIEW_W)
	local function fmtV(v) return (base.types[y] == "currency" and agg ~= "count") and "$" .. fmtNumber(v, 2) or fmtNumber(v, 1) end
	local out = {}
	for i, g in groups do
		local c = colorOf(g)
		local filled = maxV > 0 and math.max(1, math.floor(vals[i] * bars / maxV + 0.5)) or 0
		local line = {cell(pill(trim(g) == "" and "(empty)" or g, 9), {borders = false})}
		for k = 1, bars do table.insert(line, cell(R("", {size = 9}), {fill = k <= filled and c[3] or "#ffffff", borders = false})) end
		table.insert(line, cell(R(fmtV(vals[i]), {size = 10, bold = true, align = "right"}), {borders = false}))
		table.insert(line, cell(R(total > 0 and string.format("%d%%", math.floor(vals[i] * 100 / total + 0.5)) or "", {size = 9, color = FAINT}), {borders = false}))
		table.insert(out, table.concat(line))
	end
	local footer = {cell(R("Total", {size = 9, color = MUTED}), {borders = borders(LINE, {"t"})})}
	for _ = 1, bars do table.insert(footer, cell("", {borders = borders(LINE, {"t"})})) end
	table.insert(footer, cell(R(fmtV(total), {size = 10, bold = true, align = "right"}), {borders = borders(LINE, {"t"})}))
	table.insert(footer, cell(R(`{#rows} records`, {size = 9, color = FAINT}), {borders = borders(LINE, {"t"})}))
	table.insert(out, table.concat(footer))
	local what = agg == "count" and "count of records" or `{string.upper(agg)} of {y}`
	return tableXml(ws, out, {pad = {4, 0, 4, 4}, responsive = "scale"}), `{what} by {x}`
end
