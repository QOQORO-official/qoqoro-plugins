-- ── vault notes as a base (a vault folder → a table) ──
local function renderVault()
	if not Vault.Available then
		return tableXml({VIEW_W}, {cell(caption("Open this note from the vault to index notes (" .. tostring(Vault.Error) .. ")."), {fill = SOFT, borders = false})}), ""
	end
	-- BaseFolder names the folder (the editor reads it before the program runs).
	local folder = fieldVal("BaseFolder", "")
	if folder == "" then
		return tableXml({VIEW_W}, {cell(caption("Set the BaseFolder field to the vault folder whose notes to index."), {fill = SOFT, borders = false})}), ""
	end
	local files = Vault:Files(folder)
	if #files == 0 then
		return tableXml({VIEW_W}, {cell(caption(`No .qnote notes in "{folder}".`), {fill = SOFT, borders = false})}), ""
	end
	local spec, cols = fieldVal("BaseColumns", ""), {}
	if spec ~= "" then
		for c in (spec .. ","):gmatch("([^,]+),") do
			local name = trim(c)
			if name ~= "" and lower(name) ~= "name" and lower(name) ~= "title" then table.insert(cols, name) end -- the note itself is the first column
		end
	else
		local seen, found = {}, {}
		for _, f in files do
			for k in f.Fields do
				-- marker fields (nb_…, …_begin / …_end) and Base settings are not note properties
				local marker = k:sub(1, 3) == "nb_" or k:sub(1, 4) == "Base" or k:match("_begin$") or k:match("_end$")
				if not seen[k] and not marker then seen[k] = true; table.insert(found, k) end
			end
		end
		table.sort(found)
		for i = 1, math.min(5, #found) do table.insert(cols, found[i]) end
	end
	local ws = {260}
	for _ = 1, #cols do table.insert(ws, 150) end
	ws = scaled(ws, VIEW_W)
	local out, head = {}, {cell(R("Aa  ", {size = 9, color = FAINT}) .. R("Note", {size = 9.5, color = MUTED}), {borders = borders(LINE, {"t", "b", "r"})})}
	for _, c in cols do table.insert(head, cell(R("≡  ", {size = 9, color = FAINT}) .. R(c, {size = 9.5, color = MUTED}), {borders = borders(LINE, {"t", "b", "r"})})) end
	table.insert(out, table.concat(head))
	for _, f in files do
		local line = {cell(R("▤  ", {size = 10, color = FAINT}) .. `<link kind="note" target="{esc(f.Path)}" size="10.5" color="{INK}" underline="1" font="{FONT}">{esc(f.Name)}</link>`, {borders = borders(LINE, {"b", "r"})})}
		for _, c in cols do
			local v = lower(c) == "path" and f.Path or (lower(c) == "folder" and f.Folder or trim(f.Fields[c] or ""))
			local short = #v <= 24 and not v:find("%[") and NAMED[lower(v)] ~= nil
			table.insert(line, cell(short and pill(v, 8.5) or R(v, {size = 9.5, color = v:find("^%[") and FAINT or INK}), {borders = borders(LINE, {"b", "r"})}))
		end
		table.insert(out, table.concat(line))
	end
	return tableXml(ws, out, {responsive = "scroll"}), `{#files} notes in "{folder}"  ·  fields: {table.concat(cols, ", ")}  ·  double-tap a note to open it`
end
