-- ── Database Views · shared library (built into every program by src/build.py) ──
-- Reads the Base_Data table, evaluates formulas, filters, sorts and builds the
-- subtask tree; draws views as QNote XML in a light palette; and puts a
-- view between its two marker fields (nb_<view> … nb_<view>_end), adding the
-- markers at the end of the document the first time.

local FONT = "Segoe UI, Helvetica, Arial, sans-serif"
local INK, MUTED, FAINT, LINE, SOFT = "#37352f", "#787774", "#9b9a97", "#e9e9e7", "#f7f6f3"
local NBSP = "\u{A0}"
-- The text width of this page: a blog page uses 1040 px; paper pages subtract the margins.
local function textWidth()
	local ps = ActiveDocument.PageSetup
	local size = string.lower(tostring(ps.PaperSize or "a4"))
	if size == "blog" or size == "" then return 1040 end
	local PAPER = {a4 = {794, 1123}, letter = {816, 1056}, legal = {816, 1344}, a5 = {559, 794}, a3 = {1123, 1587}, b5 = {665, 945}}
	local p = PAPER[size] or PAPER.a4
	local w = if string.lower(tostring(ps.Orientation or "")) == "landscape" then p[2] else p[1]
	return math.clamp(math.floor(w - (tonumber(ps.LeftMargin) or 96) - (tonumber(ps.RightMargin) or 96) - 8), 360, 1040)
end
local VIEW_W = textWidth()

local function trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
local function lower(s) return string.lower(trim(s)) end
local function esc(s)
	local t = tostring(s or "")
	t = t:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"):gsub('"', "&quot;")
	return t
end
local function fieldVal(name, fallback)
	local v = ActiveDocument.Fields(name).Value
	if v == nil or trim(v) == "" then return fallback or "" end
	return trim(v)
end
local function findTable(name)
	for _, t in ActiveDocument.Tables do
		if t.Name == name then return t end
	end
	return nil
end
local function toNum(v)
	local s = trim(v):gsub("[,%$%%]", "")
	return tonumber(s)
end

-- ── formulas: =IF, =SUM, =AVG, =MIN, =MAX, =ROUND, =ABS, =CONCAT, =LEFT, =RIGHT,
--    =UPPER, =LOWER, =LEN, {Column} references and a + - * / b ──
local function splitArgs(s)
	local args, depth, cur, inQ = {}, 0, "", false
	for i = 1, #s do
		local ch = s:sub(i, i)
		if ch == '"' then inQ = not inQ; cur ..= ch
		elseif not inQ and ch == "(" then depth += 1; cur ..= ch
		elseif not inQ and ch == ")" then depth -= 1; cur ..= ch
		elseif not inQ and depth == 0 and ch == "," then table.insert(args, trim(cur)); cur = ""
		else cur ..= ch end
	end
	if cur ~= "" or #args > 0 then table.insert(args, trim(cur)) end
	return args
end
local function compare(a, opStr, b)
	local na, nb = toNum(a), toNum(b)
	local sa, sb = lower(a), lower(b)
	if opStr == "=" or opStr == "==" then
		if na and nb then return na == nb end
		return sa == sb
	elseif opStr == "!=" or opStr == "<>" then
		if na and nb then return na ~= nb end
		return sa ~= sb
	elseif opStr == "~" then return string.find(sa, sb, 1, true) ~= nil
	elseif opStr == ">" then return (na or 0) > (nb or 0)
	elseif opStr == ">=" then return (na or 0) >= (nb or 0)
	elseif opStr == "<" then return (na or 0) < (nb or 0)
	elseif opStr == "<=" then return (na or 0) <= (nb or 0) end
	return false
end
-- "lhs op rhs" with the longest operator first (Lua patterns have no "a|b").
local OPS = {"!=", ">=", "<=", "<>", "==", "=", ">", "<", "~"}
local function splitComparison(s)
	local best, bestAt
	for _, opStr in OPS do
		local at = string.find(s, opStr, 1, true)
		if at and (bestAt == nil or at < bestAt or (at == bestAt and #opStr > #best)) then best, bestAt = opStr, at end
	end
	if not best then return nil end
	return trim(s:sub(1, bestAt - 1)), best, trim(s:sub(bestAt + #best))
end

local function evalExpr(expr, rec)
	expr = trim(expr)
	if expr:sub(1, 1) == '"' and expr:sub(-1) == '"' and #expr >= 2 then return expr:sub(2, -2) end
	local fn, inner = expr:match("^([A-Za-z_]+)%((.*)%)$")
	if fn then
		fn = string.upper(fn)
		local args = splitArgs(inner)
		local function arg(i) return evalExpr(args[i] or "", rec) end
		if fn == "IF" and #args >= 2 then
			local lhs, opStr, rhs = splitComparison(args[1])
			local truth
			if lhs then truth = compare(evalExpr(lhs, rec), opStr, evalExpr(rhs, rec))
			else
				local v = lower(arg(1))
				truth = v ~= "" and v ~= "false" and v ~= "0" and v ~= "no"
			end
			return truth and arg(2) or (args[3] and arg(3) or "")
		elseif fn == "SUM" or fn == "AVG" or fn == "MIN" or fn == "MAX" then
			local vals = {}
			for i = 1, #args do local n = toNum(arg(i)); if n then table.insert(vals, n) end end
			if #vals == 0 then return "0" end
			local s, lo, hi = 0, vals[1], vals[1]
			for _, n in vals do s += n; lo = math.min(lo, n); hi = math.max(hi, n) end
			if fn == "SUM" then return tostring(s) elseif fn == "AVG" then return tostring(s / #vals)
			elseif fn == "MIN" then return tostring(lo) else return tostring(hi) end
		elseif fn == "ROUND" then
			local n = toNum(arg(1)) or 0
			local d = math.max(0, math.floor(toNum(arg(2)) or 0))
			local p = 10 ^ d
			return tostring(math.floor(n * p + 0.5) / p)
		elseif fn == "ABS" then return tostring(math.abs(toNum(arg(1)) or 0))
		elseif fn == "CONCAT" then
			local out = {}
			for i = 1, #args do table.insert(out, tostring(arg(i))) end
			return table.concat(out)
		elseif fn == "LEFT" then return tostring(arg(1)):sub(1, math.max(0, math.floor(toNum(arg(2)) or 1)))
		elseif fn == "RIGHT" then
			local s, n = tostring(arg(1)), math.max(0, math.floor(toNum(arg(2)) or 1))
			return n == 0 and "" or s:sub(math.max(1, #s - n + 1))
		elseif fn == "UPPER" then return string.upper(tostring(arg(1)))
		elseif fn == "LOWER" then return string.lower(tostring(arg(1)))
		elseif fn == "LEN" then return tostring(#tostring(arg(1)))
		end
	end
	-- {Column} references, then simple arithmetic
	local replaced = expr:gsub("{([^}]+)}", function(col)
		local v = rec[trim(col)]
		return v ~= nil and tostring(v) or ""
	end)
	local a, opA, b = replaced:match("^%s*([%-]?[%d%.]+)%s*([%+%-%*/])%s*([%-]?[%d%.]+)%s*$")
	if a then
		local x, y = tonumber(a) or 0, tonumber(b) or 0
		if opA == "+" then return tostring(x + y) elseif opA == "-" then return tostring(x - y)
		elseif opA == "*" then return tostring(x * y) else return y ~= 0 and tostring(x / y) or "0" end
	end
	return replaced
end

-- ── the base: records (formulas evaluated), column types, config ──
local function config()
	return {
		name = fieldVal("BaseName", "Base"),
		filter = fieldVal("BaseFilter", ""),
		sort = fieldVal("BaseSort", ""),
		groupBy = fieldVal("BaseGroupBy", "Status"),
		subCol = fieldVal("BaseSubtaskCol", "Parent"),
		relCol = fieldVal("BaseRelationCol", "Parent"),
		rollupCol = fieldVal("BaseRollupCol", "Budget"),
		chartX = fieldVal("BaseChartX", "Status"),
		chartY = fieldVal("BaseChartY", "Budget"),
		chartAgg = string.lower(fieldVal("BaseChartAgg", "sum")),
	}
end

local function isBool(v) local l = lower(v); return l == "true" or l == "false" or l == "yes" or l == "no" end
local function isDate(v) return trim(v):match("^%d%d%d%d%-%d%d%-%d%d$") ~= nil end

local function columnType(h, index, raws, values, cfg)
	local lh = string.lower(h)
	if index == 1 then return "title" end
	if h == cfg.subCol or h == cfg.relCol or lh == "parent" or lh == "relation" then return "relation" end
	local nonEmpty, allBool, allDate, allNum, formula, distinct, nDistinct = 0, true, true, true, false, {}, 0
	for i, v in values do
		local t = trim(v)
		if trim(raws[i]):sub(1, 1) == "=" then formula = true end
		if t ~= "" then
			nonEmpty += 1
			if not isBool(t) then allBool = false end
			if not isDate(t) then allDate = false end
			if not toNum(t) then allNum = false end
			if not distinct[lower(t)] then distinct[lower(t)] = true; nDistinct += 1 end
		end
	end
	if nonEmpty == 0 then return "text" end
	if allBool then return "checkbox" end
	if allDate then return "date" end
	if lh:find("owner") or lh:find("assignee") or lh:find("person") or lh:find("author") then return "person" end
	if allNum then
		if formula then return "formula" end
		if lh:find("budget") or lh:find("cost") or lh:find("price") or lh:find("amount") or lh:find("revenue") then return "currency" end
		return "number"
	end
	if lh == "status" or lh == "state" or lh == "stage" or lh:find("progress") then return "status" end
	if lh == "priority" or lh == "category" or lh == "type" or lh == "tags" or lh == "group" or lh == "area" then return "select" end
	if nDistinct <= 6 and nDistinct < nonEmpty then return "select" end
	return "text"
end

local function loadBase()
	local src = findTable("Base_Data") or (#ActiveDocument.Tables >= 1 and ActiveDocument.Tables(1) or nil)
	if not src then error("No Base_Data table: insert a table (header row + rows) or a Database Views template first.", 2) end
	local recs, headers = src:ToRecords()
	if #headers == 0 then error("Base_Data has no header row.", 2) end
	local cfg = config()
	local records, raws = {}, {}
	for i, rec in recs do
		local copy, raw = {__row = rec.__row or i}, {}
		for _, h in headers do copy[h] = trim(rec[h] or ""); raw[h] = copy[h] end
		for _, h in headers do
			if copy[h]:sub(1, 1) == "=" then copy[h] = trim(evalExpr(copy[h]:sub(2), copy)) end
		end
		table.insert(records, copy)
		table.insert(raws, raw)
	end
	local types = {}
	for ci, h in headers do
		local rv, vv = {}, {}
		for i, rec in records do table.insert(rv, raws[i][h]); table.insert(vv, rec[h]) end
		types[h] = columnType(h, ci, rv, vv, cfg)
	end
	return {headers = headers, records = records, types = types, title = headers[1], cfg = cfg, src = src}
end

-- ── filter (AND/OR clauses: = != > >= < <= ~ is_empty is_not_empty), sort, tree ──
local function matchClause(rec, clause)
	clause = trim(clause)
	if clause == "" then return true end
	local colE = clause:match("^(.-)%s+is_empty$")
	if colE then return trim(rec[trim(colE)] or "") == "" end
	local colN = clause:match("^(.-)%s+is_not_empty$")
	if colN then return trim(rec[trim(colN)] or "") ~= "" end
	local col, opStr, val = splitComparison(clause)
	if not col then return true end
	return compare(rec[col] or "", opStr, val)
end
local function filterRecords(records, spec)
	if trim(spec) == "" then return records end
	local out = {}
	for _, rec in records do
		local any = false
		for orPart in (spec .. " OR "):gmatch("(.-)%s+OR%s+") do
			local all = true
			for andPart in (orPart .. " AND "):gmatch("(.-)%s+AND%s+") do
				if not matchClause(rec, andPart) then all = false; break end
			end
			if all then any = true; break end
		end
		if any then table.insert(out, rec) end
	end
	return out
end
local RANK = {critical = 4, urgent = 4, high = 3, medium = 2, normal = 2, low = 1}
local function sortKey(v)
	local l = lower(v)
	if RANK[l] then return RANK[l], true end
	local n = toNum(v)
	if n then return n, true end
	return l, false
end
local function sortRecords(records, spec)
	local rules = {}
	for part in (spec .. ","):gmatch("([^,]+),") do
		local c, dir = trim(part):match("^([^:]+):?(.*)$")
		if c and trim(c) ~= "" then table.insert(rules, {col = trim(c), desc = lower(dir) == "desc"}) end
	end
	local out = table.clone(records)
	table.sort(out, function(a, b)
		for _, rule in rules do
			local ka, na = sortKey(a[rule.col] or "")
			local kb, nb = sortKey(b[rule.col] or "")
			if ka ~= kb then
				if na and nb then return if rule.desc then ka > kb else ka < kb end
				return if rule.desc then tostring(ka) > tostring(kb) else tostring(ka) < tostring(kb)
			end
		end
		return (a.__row or 0) < (b.__row or 0)
	end)
	return out
end
-- Sub-items under their parent (up to 3 levels); each record gets __depth.
local function treeOrder(base, records)
	local col, title = base.cfg.subCol, base.title
	if col == "" or base.types[col] == nil then
		for _, r in records do r.__depth = 0 end
		return records
	end
	local byName, kids, roots, out = {}, {}, {}, {}
	for _, r in records do byName[r[title]] = r end
	for _, r in records do
		local p = r[col] or ""
		if p ~= "" and byName[p] and p ~= r[title] then
			kids[p] = kids[p] or {}
			table.insert(kids[p], r)
		else table.insert(roots, r) end
	end
	local function walk(list, depth)
		for _, r in list do
			r.__depth = depth
			table.insert(out, r)
			if kids[r[title]] and depth < 3 then walk(kids[r[title]], depth + 1) end
		end
	end
	walk(roots, 0)
	return out
end
local function viewRecords(base)
	return treeOrder(base, sortRecords(filterRecords(base.records, base.cfg.filter), base.cfg.sort))
end

-- ── palette ──
local COLORS = {
	gray = {"#ebeae7", "#32302c", "#9b9a97"}, brown = {"#eee0da", "#442a1e", "#937264"},
	orange = {"#fadec9", "#49290e", "#d9730d"}, yellow = {"#fdecc8", "#402c1b", "#cb912f"},
	green = {"#dbeddb", "#1c3829", "#448361"}, blue = {"#d3e5ef", "#183347", "#337ea9"},
	purple = {"#e8deee", "#412454", "#9065b0"}, pink = {"#f5e0e9", "#4c2337", "#c14c8a"},
	red = {"#ffe2dd", "#5d1715", "#d44c47"},
}
local NAMED = {
	todo = "gray", ["not started"] = "gray", backlog = "gray", ["to do"] = "gray", open = "gray",
	["in progress"] = "blue", doing = "blue", active = "blue", ["active track"] = "blue", review = "purple",
	done = "green", complete = "green", completed = "green", shipped = "green",
	blocked = "red", ["gate review"] = "orange", ["docs track"] = "purple", cancelled = "brown",
	critical = "red", urgent = "red", high = "red", medium = "yellow", low = "blue",
}
local ORDER = {"gray", "brown", "orange", "yellow", "green", "blue", "purple", "pink", "red"}
local function colorOf(value)
	local key = lower(value)
	local name = NAMED[key]
	if not name then
		local h = 0
		for i = 1, #key do h = (h * 31 + string.byte(key, i)) % 9973 end
		name = ORDER[h % #ORDER + 1]
	end
	return COLORS[name]
end

-- ── XML pieces ──
local function R(text, o)
	o = o or {}
	local body = esc(text)
	if o.bold then body = "<bold>" .. body .. "</bold>" end
	if o.italic then body = "<italic>" .. body .. "</italic>" end
	local a = `size="{o.size or 10}" color="{o.color or INK}" font="{FONT}"`
	if o.fill then a ..= ` fill="{o.fill}"` end
	if o.align then a ..= ` align="{o.align}"` end
	if o.underline then a ..= ` underline="1"` end
	return `<qotext {a}>{body}</qotext>`
end
local function pill(value, size)
	if trim(value) == "" then return "" end
	local c = colorOf(value)
	return R(NBSP .. trim(value) .. NBSP, {size = size or 9, color = c[2], fill = c[1]})
end
local function borders(color, sides)
	local parts = {}
	for _, s in (sides or {"t", "r", "b", "l"}) do table.insert(parts, `{s}:solid|1|{color}`) end
	return table.concat(parts, "~")
end
local function cell(content, o)
	o = o or {}
	local a = `fill="{o.fill or "#ffffff"}"`
	if o.borders ~= false then a ..= ` borders="{o.borders or borders(LINE)}"` end
	if o.colspan then a ..= ` colspan="{o.colspan}"` end
	if content == nil or content == "" then content = R("", {size = o.size or 9}) end
	return `<cell {a}>{content}</cell>`
end
local function hiddenCell() return `<cell hidden="1">{R("", {size = 9})}</cell>` end
local function tableXml(widths, rows, o)
	o = o or {}
	local total, cw = 0, {}
	for _, w in widths do total += w; table.insert(cw, tostring(w)) end
	local pad = o.pad or {5, 8, 5, 8}
	local resp = o.responsive and ` responsive="{o.responsive}"` or ""
	return `<table cols="{#widths}" borderradius="0" paddingtop="{pad[1]}" paddingright="{pad[2]}" paddingbottom="{pad[3]}" paddingleft="{pad[4]}"`
		.. ` cw="{table.concat(cw, " ")}" x="0" y="0" w="{total}" h="30" size="10" color="{INK}" border="rgba(0,0,0,0)" fill="#ffffff"{resp}>`
		.. "<row>" .. table.concat(rows, "</row><row>") .. "</row></table>"
end

-- ── values as they are shown ──
local MONTHS = {"Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"}
local function fmtDate(v, short)
	local y, m, d = trim(v):match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
	if not y then return trim(v) end
	if short then return `{MONTHS[tonumber(m)]} {tonumber(d)}` end
	return `{MONTHS[tonumber(m)]} {tonumber(d)}, {y}`
end
-- 4500 → "4,500"; 18.25 with 1 decimal → "18.3"; trailing zeros dropped.
local function fmtNumber(n, decimals)
	if n == nil then return "" end
	decimals = decimals or 0
	local p = 10 ^ decimals
	local r = math.floor(math.abs(n) * p + 0.5) / p
	local whole = math.floor(r)
	local s = string.format("%d", whole):reverse():gsub("(%d%d%d)", "%1,"):reverse()
	s = (s:gsub("^,", ""))
	if decimals > 0 and r - whole > 1e-9 then
		local f = (string.format("%." .. decimals .. "f", r - whole):sub(3):gsub("0+$", ""))
		if f ~= "" then s ..= "." .. f end
	end
	return (n < 0 and "-" or "") .. s
end
local function fmtValue(base, h, v)
	local t, ty = trim(v), base.types[h]
	if t == "" then return "" end
	if ty == "currency" then return "$" .. fmtNumber(toNum(t) or 0, 2)
	elseif ty == "number" or ty == "formula" then return fmtNumber(toNum(t) or 0, 1)
	elseif ty == "date" then return fmtDate(t)
	elseif ty == "checkbox" then return (lower(t) == "true" or lower(t) == "yes") and "☑" or "☐" end
	return t
end
local function personXml(name, size)
	if trim(name) == "" then return "" end
	local c = colorOf(name)
	return R("●" .. NBSP, {size = size or 9, color = c[3]}) .. R(trim(name), {size = size or 10})
end
-- One property value as XML (tags, people, dates …).
local function valueXml(base, h, v, size, opts)
	local ty, t = base.types[h], trim(v)
	if t == "" then return "" end
	size = size or 10
	if ty == "status" or ty == "select" then return pill(t, size - 1)
	elseif ty == "person" then return personXml(t, size)
	elseif ty == "checkbox" then
		local on = lower(t) == "true" or lower(t) == "yes"
		return R(on and "☑" or "☐", {size = size + 2, color = on and "#448361" or FAINT})
	elseif ty == "relation" then return R("↗ " .. t, {size = size - 1, color = MUTED, underline = true})
	elseif ty == "currency" or ty == "number" or ty == "formula" then return R(fmtValue(base, h, t), {size = size, align = opts and opts.align})
	end
	return R(fmtValue(base, h, t), {size = size})
end
local ICONS = {title = "Aa", text = "≡", number = "#", currency = "#", formula = "ƒ", select = "▾", status = "◉",
	person = "☺", date = "◷", checkbox = "☑", relation = "↗"}
local function headerXml(base, h, size)
	return R((ICONS[base.types[h]] or "≡") .. "  ", {size = (size or 9.5) - 0.5, color = FAINT})
		.. R(h, {size = size or 9.5, color = MUTED})
end
local function caption(text)
	return R(text, {size = 9, color = FAINT})
end
local function viewCaption(base, shown)
	local parts = {`{shown} of {#base.records} records`}
	if base.cfg.filter ~= "" then table.insert(parts, "filter: " .. base.cfg.filter) end
	if base.cfg.sort ~= "" then table.insert(parts, "sort: " .. base.cfg.sort) end
	return table.concat(parts, "  ·  ")
end

-- ── a view between its markers ──
local function putView(name, xml, note)
	local b, e = "nb_" .. name, "nb_" .. name .. "_end"
	if not ActiveDocument.Fields:Has(b) or not ActiveDocument.Fields:Has(e) then
		Selection:EndKey()
		Selection:TypeParagraph()
		ActiveDocument.Fields:Add(b, "\u{200B}")
		Selection:TypeParagraph()
		ActiveDocument.Fields:Add(e, "\u{200B}")
		Selection:TypeParagraph()
		for _, f in {b, e} do ActiveDocument.Fields(f):Format({Size = 1, Color = "#ffffff"}) end
	end
	ActiveDocument.Fields:ClearBetween(b, e)
	local head = if note and note ~= "" then `<qotext size="9" color="{FAINT}" font="{FONT}">{esc(note)}</qotext>` else ""
	Selection:InsertXml(head .. xml)
end

-- Column widths by property type, scaled to the view width.
local TYPE_W = {title = 205, status = 105, select = 80, person = 78, date = 108, currency = 82, number = 62,
	formula = 62, checkbox = 52, relation = 160, text = 140}
local function scaled(ws, total)
	local sum = 0
	for _, w in ws do sum += w end
	local out = {}
	for _, w in ws do table.insert(out, math.floor(w * total / sum)) end
	return out
end
local function firstOfType(base, ty, prefer)
	if prefer and base.types[prefer] == ty then return prefer end
	for _, h in base.headers do if base.types[h] == ty then return h end end
	return nil
end
local function dateCols(base)
	local startCol, endCol
	for _, h in base.headers do
		if base.types[h] == "date" then
			local l = string.lower(h)
			if l:find("start") or l:find("begin") then startCol = startCol or h
			elseif l:find("due") or l:find("end") or l:find("deadline") then endCol = endCol or h
			elseif not endCol then endCol = h end
		end
	end
	return startCol, endCol or startCol
end
local function groupOrder(base, col, records)
	local seen, values = {}, {}
	local canon = {"not started", "todo", "to do", "backlog", "open", "in progress", "doing", "review", "blocked", "done", "complete", "completed",
		"critical", "urgent", "high", "medium", "normal", "low"}
	local present = {}
	for _, r in records do present[lower(r[col])] = r[col] end
	for _, c in canon do
		if present[c] and not seen[c] then seen[c] = true; table.insert(values, present[c]) end
	end
	for _, r in records do
		local k = lower(r[col])
		if not seen[k] then seen[k] = true; table.insert(values, r[col]) end
	end
	return values
end
