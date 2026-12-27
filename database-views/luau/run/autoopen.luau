-- Database Views · AutoOpen: the views are drawn again when the note opens, but only
-- when Base_Data, Base_Related or a setting changed since the last time (a fingerprint
-- in the hidden nb_signature field); the vault-notes view is always refreshed.
local base = loadBase()
local parts = {}
for _, r in base.records do for _, h in base.headers do table.insert(parts, r[h]) end end
for _, h in base.headers do table.insert(parts, h) end
local rel = findTable("Base_Related")
if rel then
	local recs, hs = rel:ToRecords()
	for _, r in recs do for _, h in hs do table.insert(parts, tostring(r[h] or "")) end end
end
for _, n in {"BaseFilter", "BaseSort", "BaseGroupBy", "BaseSubtaskCol", "BaseRelationCol", "BaseRollupCol", "BaseChartX",
		"BaseChartY", "BaseChartAgg", "BaseLiveTemplate", "BaseActiveRow", "BaseCalendarMonth", "BaseName"} do
	table.insert(parts, fieldVal(n, ""))
end
local text, h1, h2 = table.concat(parts, "\u{1F}"), 5381, 52711
for i = 1, #text do
	local b = string.byte(text, i)
	h1 = (h1 * 33 + b) % 2147483647
	h2 = (h2 * 31 + b) % 2147483629
end
local signature = "v1:" .. #text .. ":" .. h1 .. ":" .. h2
local fresh = not ActiveDocument.Fields:Has("nb_signature") or fieldVal("nb_signature", "") ~= signature
local drawn = 0
if fresh then
	for _, v in {{"table", renderTable}, {"board", renderBoard}, {"gallery", renderGallery}, {"list", renderList},
			{"calendar", renderCalendar}, {"timeline", renderTimeline}, {"chart", renderChart}, {"rollups", renderRollups}} do
		if ActiveDocument.Fields:Has("nb_" .. v[1]) then
			local xml, note = v[2](base)
			putView(v[1], xml, note)
			drawn += 1
		end
	end
	if ActiveDocument.Fields:Has("nb_live") and fieldVal("BaseLiveTemplate", "") ~= "" then
		local xml, note = renderLive(base); putView("live", xml, note); drawn += 1
	end
	if ActiveDocument.Fields:Has("nb_signature") then ActiveDocument.Fields("nb_signature").Value = signature end
end
if ActiveDocument.Fields:Has("nb_vault") then
	local xml, note = renderVault(); putView("vault", xml, note)
end
ActiveDocument:Message("Database Views · " .. #base.records .. " records · " .. (fresh and (drawn .. " views redrawn") or "views up to date"))
