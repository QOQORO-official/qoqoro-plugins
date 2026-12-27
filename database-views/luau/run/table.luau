local base = loadBase()
do local xml, note = renderTable(base); putView("table", xml, note) end
print("Database Views: rendered table for " .. #base.records .. " record(s)")
