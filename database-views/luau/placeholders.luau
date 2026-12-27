-- ── {{column}} live placeholders ──
local function activeRecord(base)
	local key = fieldVal("BaseActiveRow", "1")
	local rec = base.records[tonumber(key) or 0]
	if not rec then
		for _, r in base.records do if lower(r[base.title]) == lower(key) then rec = r; break end end
	end
	return rec or base.records[1]
end
local function resolveToken(base, token, active)
	local rowName, col = token:match("^(.-)%.([^%.]+)$")
	local rec = active
	if rowName and base.types[trim(col)] then
		rec = nil
		for _, r in base.records do if lower(r[base.title]) == lower(rowName) then rec = r; break end end
		token = trim(col)
	end
	token = trim(token)
	if rec and base.types[token] then return valueXml(base, token, rec[token], 10.5) end
	local f = ActiveDocument.Fields(token).Value
	if f ~= nil then return R(trim(f), {size = 10.5, bold = true}) end
	return R("{{" .. token .. "}}", {size = 10.5, color = "#d44c47"})
end
local function updateKpis(base)
	local done = 0
	local doneCol, statusCol = firstOfType(base, "checkbox"), firstOfType(base, "status")
	for _, r in base.records do
		if (doneCol and lower(r[doneCol]) == "true") or (not doneCol and statusCol and lower(r[statusCol]) == "done") then done += 1 end
	end
	local pct = #base.records > 0 and math.floor(done * 100 / #base.records + 0.5) or 0
	for name, value in {BaseTotalRows = tostring(#base.records), BaseDoneCount = tostring(done), BaseCompletionPct = pct .. "%"} do
		if ActiveDocument.Fields:Has(name) then ActiveDocument.Fields(name).Value = value end
	end
	return done, pct
end
local function renderLive(base)
	local template = fieldVal("BaseLiveTemplate", "")
	local active = activeRecord(base)
	local done, pct = updateKpis(base)
	local xml = {}
	-- {{Column}} / {{Row name.Column}}; {Column} too (a QNote template keeps
	-- single braces, while it fills in {{…}} as its own variables).
	for line in (template .. "\n"):gmatch("(.-)\n") do
		local at, parts = 1, {}
		while true do
			local a, b, token = string.find(line, "{{(.-)}}", at)
			local a1, b1, token1 = string.find(line, "{([^{}]+)}", at)
			if a1 and (not a or a1 < a) then a, b, token = a1, b1, token1 end
			if not a then table.insert(parts, R(line:sub(at), {size = 10.5})); break end
			if a > at then table.insert(parts, R(line:sub(at, a - 1), {size = 10.5})) end
			table.insert(parts, resolveToken(base, token, active))
			at = b + 1
		end
		table.insert(xml, table.concat(parts))
	end
	local body = table.concat(xml, R("\n", {size = 10.5}))
	local box = tableXml({VIEW_W}, {cell(body, {fill = SOFT, borders = "l:solid|3|#2383e2"})}, {pad = {10, 14, 10, 14}})
	return box, `active row: {active and active[base.title] or "—"}  ·  {done}/{#base.records} done ({pct}%)`
end
