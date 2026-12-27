local base = loadBase()
if fieldVal("BaseLiveTemplate", "") ~= "" then
	local xml, note = renderLive(base)
	putView("live", xml, note)
	print("Database Views: live placeholders resolved (" .. note .. ")")
else
	-- No BaseLiveTemplate field: replace literal {{Column}} / {{Row.Column}} text once (older documents).
	local active, replaced = activeRecord(base), 0
	for _, h in base.headers do
		local token = "{{" .. h .. "}}"
		if string.find(ActiveDocument.Text, token, 1, true) then
			ActiveDocument:ReplaceAll(token, fmtValue(base, h, active[h]), true); replaced += 1
		end
	end
	for _, r in base.records do
		for _, h in base.headers do
			local token = "{{" .. r[base.title] .. "." .. h .. "}}"
			if string.find(ActiveDocument.Text, token, 1, true) then
				ActiveDocument:ReplaceAll(token, fmtValue(base, h, r[h]), true); replaced += 1
			end
		end
	end
	updateKpis(base)
	print("Database Views: replaced " .. replaced .. " placeholder(s); add a BaseLiveTemplate field to keep them live")
end
