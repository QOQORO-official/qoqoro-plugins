# QOQORO's plugins

Fonts, themes, mouse pointers, templates and programs for [QOQORO](https://github.com/QOQORO-official/qoqoro).
Everything is here to read, copy and change: the programs are plain [Luau](https://luau.org).

**日本語：** QOQOROのプラグイン集です。プログラムは読みやすいLuauのファイルのまま置いてあります。
QOQOROの **Misc → Plugins → Download** で入れられます。

| Plugin | What it brings | Luau to read |
|---|---|---|
| [Database Views](database-views) | one table drawn as table, board, gallery, list, calendar, timeline and chart | [lib](database-views/luau/lib.luau) · [table](database-views/luau/table.luau) · [board](database-views/luau/board.luau) · [calendar](database-views/luau/calendar.luau) · [timeline](database-views/luau/timeline.luau) · [chart](database-views/luau/chart.luau) · [all](database-views/luau) |
| [Plugin Demo](plugin-demo) | a small example of every kind of content: **start your own from it** | [program](plugin-demo/luau/stamp-revision.luau) · [menu](plugin-demo/luau/menu.luau) · [spreadsheet](plugin-demo/luau/monthly-totals.luau) |
| [Report Kit](report-kit) | a lab report template and a revision stamp | [stamp](report-kit/luau/stamp-revision.luau) |
| [Writing Kit](writing-kit) | blocks for diagrams about writing | |
| [Arabic عربي](arabic) | Geometric Arabic NC and Noto Naskh Arabic, right-to-left and upright | |
| [Hebrew עברית](hebrew) | Noto Sans and Noto Serif Hebrew, with niqqud and cantillation marks | |
| [Google Fonts](google-fonts) | 14 families: Noto Sans JP, Noto Serif JP, Klee One, Inter, Lora and more | |
| [Japanese](japanese) | the themes Sakura and Cosmic Waves | |
| [Retro Computers](retro-computers) | the themes Retro Windows and Pixel C64 | |
| [Pixel Cursors](pixel-cursors) | 1-bit mouse pointers | |

## Use one

In QOQORO: **Misc → Plugins** (or **Plugins** on the start page) → **Download**. It is checked against its checksum,
installed and switched on. The switch turns it off again; **Uninstall** takes it away. Only Database Views is on from the
start, because the sample notes use it.

Without a connection: **Another plugin → Upload .zip**, with a file from [the packages](../../releases/tag/packages).

## Make your own

A plugin is a folder with a `manifest.xml`, and the files it names:

```
my-plugin/
  manifest.xml
  luau/hello.luau
```
```xml
<qnotePlugin id="com.example.my-plugin" name="My Plugin" version="1.0.0" author="Me">
  <description>What it adds.</description>
  <program name="Say hello" language="lua" app="qowrite" description="Types a greeting" file="luau/hello.luau"/>
  <template name="Letter" app="qowrite" description="A letter" file="templates/letter.json"/>
</qnotePlugin>
```
```lua
-- luau/hello.luau
Selection:TypeText(`Hello, it is {ActiveDocument.Now:sub(1, 10)}\n`)
```

- `file` may name several files: `file="luau/lib.luau luau/board.luau"`. They are put together in that order.
- What a program can use (documents, tables, shapes, the vault, spreadsheets) is listed in QOQORO at `/luau-api`.
- Programs run in QOQORO's sandbox when you start them. They have no network and no access to your computer. Themes are plain CSS.
- Files a plugin may hold: `.xml .css .svg .png .jpg .jpeg .webp .gif .cur .woff .woff2 .ttf .otf .txt .md .json .luau .lua .csv`,
  up to 16 MB each and 64 MB together.

Put the folder into a public GitHub repository, and anyone can install it: **Plugins → Another plugin → GitHub**, with the
repository's address and the folder. To have it in QOQORO's own list, open a pull request here: your folder, and a line in
[`plugins.json`](plugins.json).

## This repository

`node build.mjs --out dist --zips <address>` packs every folder and writes `catalog.json`, the list QOQORO reads.
Each plugin has its licence inside; the fonts are under the SIL Open Font License 1.1, the rest under the Apache License 2.0.
