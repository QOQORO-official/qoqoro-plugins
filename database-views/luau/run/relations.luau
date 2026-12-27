local base = loadBase()
do local xml, note = renderRollups(base); putView("rollups", xml, note) end
print("Database Views: rendered rollups for " .. #base.records .. " record(s)")
