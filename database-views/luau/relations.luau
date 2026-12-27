-- ── Relations, lookups & rollups ──
local function renderRollups(base)
	local rows = viewRecords(base)
	local rel, roll, title = base.cfg.relCol, base.cfg.rollupCol, base.title
	local kids = {}
	for _, r in base.records do
		local p = trim(r[rel] or "")
		if p ~= "" then kids[p] = kids[p] or {}; table.insert(kids[p], r) end
	end
	local related, relTitle = {}, nil
	local relTable = findTable("Base_Related")
	if relTable then
		local recs, heads = relTable:ToRecords()
		relTitle = heads[1]
		for _, rr in recs do related[trim(rr[relTitle])] = rr end
	end
	local doneCol = firstOfType(base, "checkbox")
	local statusCol = firstOfType(base, "status")
	local function isDone(r)
		if doneCol then return lower(r[doneCol]) == "true" end
		return statusCol and (lower(r[statusCol]) == "done" or lower(r[statusCol]) == "complete") or false
	end
	local money = base.types[roll] == "currency"
	local function fm(v) return money and "$" .. fmtNumber(v, 2) or fmtNumber(v, 1) end
	local ws = scaled({230, 75, 120, 135, 120, 200, 150}, VIEW_W)
	local out = {}
	local heads = {"Record", "Sub-items", "Σ " .. roll .. " (self + sub)", "Avg · Min–Max (sub)", "Sub-items done", "Lookup: related track", "Target"}
	local head = {}
	for _, h in heads do table.insert(head, cell(R(h, {size = 9, color = MUTED}), {borders = borders(LINE, {"t", "b", "r"})})) end
	table.insert(out, table.concat(head))
	for _, r in rows do
		local name = r[title]
		local list = kids[name] or {}
		local own = toNum(r[roll]) or 0
		local s, lo2, hi2, d = 0, nil, nil, 0
		for _, k in list do
			local v = toNum(k[roll]) or 0
			s += v; lo2 = math.min(lo2 or v, v); hi2 = math.max(hi2 or v, v)
			if isDone(k) then d += 1 end
		end
		local depth = r.__depth or 0
		local line = {cell((depth > 0 and R(string.rep("  ", depth) .. "↳ ", {size = 9, color = FAINT}) or "") .. R(name, {size = 10, bold = depth == 0}), {borders = borders(LINE, {"b", "r"})})}
		table.insert(line, cell(R(#list > 0 and tostring(#list) or "—", {size = 10, color = #list > 0 and INK or FAINT}), {borders = borders(LINE, {"b", "r"})}))
		table.insert(line, cell(R(fm(own + s), {size = 10, bold = #list > 0}), {borders = borders(LINE, {"b", "r"})}))
		table.insert(line, cell(R(#list > 0 and `{fm(s / #list)}  ·  {fm(lo2)}–{fm(hi2)}` or "—", {size = 9, color = #list > 0 and INK or FAINT}), {borders = borders(LINE, {"b", "r"})}))
		local doneXml = R("—", {size = 9, color = FAINT})
		if #list > 0 then
			local pct = math.floor(d * 100 / #list + 0.5)
			doneXml = R(`{d}/{#list}  `, {size = 9.5}) .. R(string.rep("▰", math.floor(pct / 20 + 0.5)) .. string.rep("▱", 5 - math.floor(pct / 20 + 0.5)), {size = 9, color = "#448361"})
				.. R(`  {pct}%`, {size = 9, color = MUTED})
		end
		table.insert(line, cell(doneXml, {borders = borders(LINE, {"b", "r"})}))
		local hit, via = related[name], false
		if not hit and trim(r[rel] or "") ~= "" then hit = related[trim(r[rel])]; via = hit ~= nil end
		local lookXml, targetXml = R("—", {size = 9, color = FAINT}), R("—", {size = 9, color = FAINT})
		if hit then
			local hs = {}
			for k2, v2 in hit do if type(k2) == "string" and k2 ~= relTitle and k2:sub(1, 2) ~= "__" then hs[string.lower(k2)] = v2 end end
			lookXml = pill(hs.status or "linked", 8.5) .. R("  " .. (hs.milestone or ""), {size = 9, color = MUTED})
			if via then lookXml ..= R("  (via parent)", {size = 8, color = FAINT}) end
			local target = toNum(hs.targetbudget or hs.target or "")
			if target and not via then
				local actual = own + s
				local mark = actual > target and "▲ over" or (actual < target and "▼ under" or "✓ on target")
				targetXml = R(fm(target), {size = 9.5}) .. R("  " .. mark, {size = 8.5, color = actual > target and "#d44c47" or "#448361"})
			end
		end
		table.insert(line, cell(lookXml, {borders = borders(LINE, {"b", "r"})}))
		table.insert(line, cell(targetXml, {borders = borders(LINE, {"b"})}))
		table.insert(out, table.concat(line))
	end
	return tableXml(ws, out, {responsive = "scroll"}), `relation: {rel}  ·  rollup: {roll}  ·  lookup: Base_Related`
end
