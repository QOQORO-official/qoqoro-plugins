# Database Views for QoWrite and QoqoroSheet

Turns a table in a document into a small database with views, in the manner of Notion and Obsidian.
Inspired by [bgarciamoura/obsidian-notion-bases-plugin](https://github.com/bgarciamoura/obsidian-notion-bases-plugin);
written from scratch in Luau, QoWrite's sandboxed programs. Not affiliated with Notion or Obsidian.

- **Source data** is a table named `Base_Data` (a header row, then one row per record); formulas start with `=`.
- **Views** are drawn in the document by programs: table, board, gallery and list, calendar and timeline, chart.
  Running a view again replaces it, so views never pile up.
- **Relations, lookups and rollups** between `Base_Data` and `Base_Related`.
- **Vault notes** as a table: every note in a folder is a row, its named fields the columns.
- **QoqoroSheet**: open the table in the spreadsheet editor, push to it and pull from it.

Right-click a table in QoWrite for the menu *Database Views*; three templates (*Project & Task Tracker*,
*Research & Reading Hub*, *Vault Folder Index*) are under Misc → Templates.

## Settings, as custom fields in the document

| Field | Example | Meaning |
|---|---|---|
| `BaseName` | `Product Roadmap` | The database's title and sheet name |
| `BaseFolder` | `Projects` | Folder of notes for *Vault notes* |
| `BaseSheetPath` | `bases/projects.xlsx` | The linked spreadsheet (`.xlsx` or `.csv`) |
| `BaseGroupBy` | `Status` | Column the board and the chart group by |
| `BaseFilter` | `Status!=Done AND Priority=High` | Filter (`=`, `!=`, `>`, `>=`, `<`, `<=`, `~`, `is_empty`, `is_not_empty`) |
| `BaseSort` | `Priority:desc,Due:asc` | Sort order |
| `BaseSubtaskCol` | `Parent` | Column naming a record's parent (three levels) |
| `BaseChartX` / `BaseChartY` / `BaseChartAgg` | `Status` / `Budget` / `sum` | The chart (`count`, `sum`, `avg`, `min`, `max`) |
| `BaseCalendarMonth` | `2026-12` | Month of the calendar (default: the first due date's) |
| `BaseColumns` | `Status,Owner,Due` | Fields shown by *Vault notes* |

## The code

Plain Luau, one file per view. `manifest.xml` says which files make a program, for example
`file="luau/lib.luau luau/board.luau luau/run/board.luau"`: they are put together in that order.

| File | What it does |
|---|---|
| [`luau/lib.luau`](luau/lib.luau) | reads `Base_Data`, works out formulas, filters, sorts, builds the tree of sub-tasks; colours, cells and tables; puts a view into the note |
| [`luau/table.luau`](luau/table.luau) · [`board.luau`](luau/board.luau) · [`gallery.luau`](luau/gallery.luau) · [`list.luau`](luau/list.luau) | the views that show every row |
| [`luau/calendar.luau`](luau/calendar.luau) · [`timeline.luau`](luau/timeline.luau) · [`chart.luau`](luau/chart.luau) | the views by date and by number |
| [`luau/relations.luau`](luau/relations.luau) | relations, lookups and rollups |
| [`luau/placeholders.luau`](luau/placeholders.luau) | text with `{{Column}}` in it |
| [`luau/vault-notes.luau`](luau/vault-notes.luau) | the notes of a folder as a table |
| [`luau/sheet/`](luau/sheet) | open, push and pull a spreadsheet; its look |
| [`luau/run/`](luau/run) | a few lines each: which view to draw. [`autoopen.luau`](luau/run/autoopen.luau) draws all of them when a note opens, if something changed |
