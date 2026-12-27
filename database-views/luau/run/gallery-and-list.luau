local base = loadBase()
do local xml, note = renderGallery(base); putView("gallery", xml, note) end
do local xml, note = renderList(base); putView("list", xml, note) end
print("Database Views: rendered gallery, list for " .. #base.records .. " record(s)")
