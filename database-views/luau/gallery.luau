-- ── Gallery ──
local function renderGallery(base)
	local rows = viewRecords(base)
	local per, gap = (VIEW_W >= 760 and 3 or 2), 20
	local cardW = math.floor((VIEW_W - gap * (per - 1)) / per)
	local ws = {}
	for i = 1, per do table.insert(ws, cardW); if i < per then table.insert(ws, gap) end end
	local status = firstOfType(base, "status") or firstOfType(base, "select")
	local start, due = dateCols(base)
	local out = {}
	for i = 1, #rows, per do
		local line = {}
		for k = 0, per - 1 do
			local r = rows[i + k]
			if r then
				local accent = colorOf(status and r[status] or "")[3]
				local xml = {R(r[base.title], {size = 11.5, bold = true})}
				local tags = {}
				for _, h in base.headers do
					local ty = base.types[h]
					if (ty == "status" or ty == "select") and trim(r[h]) ~= "" then table.insert(tags, pill(r[h], 8.5)) end
				end
				if #tags > 0 then table.insert(xml, R("\n", {size = 6}) .. table.concat(tags, R("  ", {size = 8}))) end
				local person = firstOfType(base, "person")
				if person and trim(r[person]) ~= "" then table.insert(xml, R("\n", {size = 9}) .. personXml(r[person], 9.5)) end
				if start and due and trim(r[due]) ~= "" then
					table.insert(xml, R("\n◷  " .. (trim(r[start]) ~= "" and fmtDate(r[start], true) .. " → " or "") .. fmtDate(r[due]), {size = 9, color = MUTED}))
				end
				local money = firstOfType(base, "currency")
				if money and trim(r[money]) ~= "" then table.insert(xml, R("\n" .. fmtValue(base, money, r[money]), {size = 9, color = MUTED})) end
				table.insert(line, cell(table.concat(xml), {borders = `t:solid|4|{accent}~r:solid|1|#e3e2df~b:solid|1|#e3e2df~l:solid|1|#e3e2df`}))
			else table.insert(line, cell("", {borders = false})) end
			if k < per - 1 then table.insert(line, cell("", {borders = false})) end
		end
		table.insert(out, table.concat(line))
		if i + per <= #rows then
			local spacer = {}
			for k = 1, #ws do table.insert(spacer, cell(R("", {size = 3}), {borders = false})) end
			table.insert(out, table.concat(spacer))
		end
	end
	return tableXml(ws, out, {pad = {10, 12, 10, 12}, responsive = "cards"}), viewCaption(base, #rows)
end
