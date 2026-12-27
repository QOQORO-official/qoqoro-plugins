if string.lower(fieldVal("BaseVaultTarget", "")) == "base_data" then
	-- Replace Base_Data with the notes (the older behaviour), then save the sheet.
	if not Vault.Available then error("Vault is unavailable: " .. tostring(Vault.Error), 2) end
	local folder = fieldVal("BaseFolder", "")
	if folder == "" then error("Set the BaseFolder field to the vault folder whose notes to index.", 2) end
	local files = Vault:Files(folder)
	if #files == 0 then print("No .qnote notes in '" .. folder .. "'"); return end
	local cols = {"Name"}
	local seen = {Name = true, Path = true}
	for _, f in files do for k in f.Fields do if not seen[k] then seen[k] = true; table.insert(cols, k) end end end
	table.insert(cols, "Path")
	local rows = {cols}
	for _, f in files do
		local row = {}
		for _, c in cols do
			table.insert(row, c == "Name" and f.Name or (c == "Path" and f.Path or tostring(f.Fields[c] or "")))
		end
		table.insert(rows, row)
	end
	local tbl = findTable("Base_Data") or (#ActiveDocument.Tables >= 1 and ActiveDocument.Tables(1) or nil)
	if not tbl then Selection:EndKey(); tbl = ActiveDocument.Tables:Add(math.clamp(#rows, 1, 100), math.clamp(#cols, 1, 20)) end
	tbl.Name = "Base_Data"
	tbl:Replace(rows)
	tbl:SetHeaderRow(true)
	tbl:SetRowFill(1, "#f7f6f3")
	print("Indexed " .. #files .. " note(s) from '" .. folder .. "' into Base_Data")
else
	local xml, note = renderVault()
	putView("vault", xml, note)
	print("Database Views: vault notes view — " .. note)
end
