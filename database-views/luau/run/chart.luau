local base = loadBase()
do local xml, note = renderChart(base); putView("chart", xml, note) end
print("Database Views: rendered chart for " .. #base.records .. " record(s)")
