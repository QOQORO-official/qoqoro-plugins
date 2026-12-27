local base = loadBase()
do local xml, note = renderBoard(base); putView("board", xml, note) end
print("Database Views: rendered board for " .. #base.records .. " record(s)")
