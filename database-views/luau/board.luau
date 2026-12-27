-- ── Board (Kanban) ──
local function cardXml(base, r, skip)
	local parts = {R(r[base.title], {size = 10.5, bold = true})}
	local tags = {}
	for _, h in base.headers do
		local ty = base.types[h]
		if h ~= skip and (ty == "status" or ty == "select") and trim(r[h]) ~= "" then table.insert(tags, pill(r[h], 8.5)) end
	end
	if #tags > 0 then table.insert(parts, R("\n", {size = 5}) .. table.concat(tags, R("  ", {size = 8}))) end
	local meta = {}
	local person = firstOfType(base, "person")
	if person and trim(r[person]) ~= "" then table.insert(meta, personXml(r[person], 9)) end
	local _, due = dateCols(base)
	if due and trim(r[due]) ~= "" then table.insert(meta, R("◷ " .. fmtDate(r[due], true), {size = 9, color = MUTED})) end
	if #meta > 0 then table.insert(parts, R("\n", {size = 9}) .. table.concat(meta, R("   ", {size = 9}))) end
	local money = firstOfType(base, "currency")
	if money and trim(r[money]) ~= "" then table.insert(parts, R("\n" .. fmtValue(base, money, r[money]), {size = 9, color = MUTED})) end
	return table.concat(parts)
end
local function renderBoard(base)
	local col = base.cfg.groupBy
	if not base.types[col] then col = firstOfType(base, "status") or firstOfType(base, "select") or base.headers[2] end
	local rows = viewRecords(base)
	local groups = groupOrder(base, col, rows)
	if #groups > 6 then groups = {table.unpack(groups, 1, 6)} end
	local lanes, depth = {}, 0
	for i, g in groups do
		lanes[i] = {}
		for _, r in rows do if lower(r[col]) == lower(g) then table.insert(lanes[i], r) end end
		depth = math.max(depth, #lanes[i])
	end
	local laneW, gap = math.floor((VIEW_W - 14 * (#groups - 1)) / #groups), 14
	local ws = {}
	for i = 1, #groups do
		table.insert(ws, laneW)
		if i < #groups then table.insert(ws, gap) end
	end
	local out, head = {}, {}
	for i, g in groups do
		local label = trim(g) == "" and "No " .. col or g
		table.insert(head, cell(pill(label, 9) .. R("   " .. tostring(#lanes[i]), {size = 9, color = FAINT}), {borders = false}))
		if i < #groups then table.insert(head, cell("", {borders = false})) end
	end
	table.insert(out, table.concat(head))
	for k = 1, math.max(depth, 1) do
		local line = {}
		for i = 1, #groups do
			local r = lanes[i][k]
			if r then table.insert(line, cell(cardXml(base, r, col), {borders = borders("#e3e2df")}))
			else table.insert(line, cell("", {fill = SOFT, borders = false})) end
			if i < #groups then table.insert(line, cell("", {borders = false})) end
		end
		table.insert(out, table.concat(line))
	end
	return tableXml(ws, out, {pad = {8, 10, 8, 10}, responsive = "scroll"}), `grouped by {col}  ·  ` .. viewCaption(base, #rows)
end
