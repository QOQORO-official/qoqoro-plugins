-- ── Table ──
local function renderTable(base)
	local rows = viewRecords(base)
	local ws = {}
	for _, h in base.headers do table.insert(ws, TYPE_W[base.types[h]] or 140) end
	ws = scaled(ws, VIEW_W)
	local out = {}
	local head = {}
	for _, h in base.headers do table.insert(head, cell(headerXml(base, h), {borders = borders(LINE, {"t", "b", "r"})})) end
	table.insert(out, table.concat(head))
	for _, r in rows do
		local line = {}
		for ci, h in base.headers do
			local xml
			if ci == 1 then
				local depth = r.__depth or 0
				xml = (depth > 0 and R(string.rep("    ", depth - 1) .. "  ↳  ", {size = 10, color = FAINT}) or "")
					.. R(r[h], {size = 10.5, bold = depth == 0})
			else xml = valueXml(base, h, r[h], 10, {align = "right"}) end   -- numbers right-aligned in their column
			table.insert(line, cell(xml, {borders = borders(LINE, {"b", "r"})}))
		end
		table.insert(out, table.concat(line))
	end
	-- The calculations row: only where it means something.
	local foot = {}
	for ci, h in base.headers do
		local ty, label = base.types[h], ""
		if ci == 1 then label = "COUNT  " .. tostring(#rows)
		else
			local nums, on, bools = {}, 0, 0
			for _, r in rows do
				if ty == "checkbox" then
					bools += 1
					if lower(r[h]) == "true" or lower(r[h]) == "yes" then on += 1 end
				else
					local n = toNum(r[h]); if n then table.insert(nums, n) end
				end
			end
			if ty == "checkbox" and bools > 0 then label = `☑ {math.floor(on * 100 / bools + 0.5)}%`
			elseif ty == "currency" and #nums > 0 then
				local s = 0; for _, n in nums do s += n end
				label = "SUM  $" .. fmtNumber(s, 2)
			elseif (ty == "number" or ty == "formula") and #nums > 0 then
				local s = 0; for _, n in nums do s += n end
				label = "AVG " .. fmtNumber(s / #nums, 1)
			end
		end
		table.insert(foot, cell(R(label, {size = 8.5, color = FAINT}), {borders = false}))
	end
	table.insert(out, table.concat(foot))
	return tableXml(ws, out, {responsive = "scroll"}), viewCaption(base, #rows)
end
