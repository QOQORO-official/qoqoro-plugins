local day = ActiveDocument.Now:sub(1, 10)
Selection:TypeText(`Revised on {day}\n`)
