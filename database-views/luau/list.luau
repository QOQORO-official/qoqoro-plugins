-- ── List ──
local function renderList(base)
	local rows = viewRecords(base)
	local out = {}
	for _, r in rows do
		local chips = {}
		for _, h in base.headers do
			local ty = base.types[h]
			if h ~= base.title and trim(r[h]) ~= "" then
				if ty == "status" or ty == "select" then table.insert(chips, pill(r[h], 8.5))
				elseif ty == "person" then table.insert(chips, personXml(r[h], 9))
				elseif ty == "date" then table.insert(chips, R(fmtDate(r[h], true), {size = 9, color = MUTED}))
				elseif ty == "currency" then table.insert(chips, R(fmtValue(base, h, r[h]), {size = 9, color = MUTED}))
				elseif ty == "checkbox" then
					if lower(r[h]) == "true" then table.insert(chips, R("☑ " .. h, {size = 9, color = "#448361"})) end
				end
			end
		end
		local depth = r.__depth or 0
		local lead = depth > 0 and R(string.rep("    ", depth) .. "↳ ", {size = 10, color = FAINT}) or R("▤  ", {size = 10, color = FAINT})
		table.insert(out, cell(lead .. R(r[base.title], {size = 10.5, bold = depth == 0}) .. R("      ", {size = 9})
			.. table.concat(chips, R("   ", {size = 9})), {borders = borders(LINE, {"b"})}))
	end
	return tableXml({VIEW_W}, out, {pad = {6, 6, 6, 6}}), viewCaption(base, #rows)
end
