local base = loadBase()
do local xml, note = renderCalendar(base); putView("calendar", xml, note) end
do local xml, note = renderTimeline(base); putView("timeline", xml, note) end
print("Database Views: rendered calendar, timeline for " .. #base.records .. " record(s)")
