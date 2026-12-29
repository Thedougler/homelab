// Grid layout: gives panels their gridPos and ids, in the order written.
//
//   flow(items)   panels left to right on a 24-column grid, wrapping to a new line when the next panel does not fit;
//                 a line is as tall as its tallest panel, and a row (24 wide) always starts a new line.
//                 `items` mixes panels and arrays of panels (flattened one level, e.g. a comprehension).
//                 A panel built with `at=[x, y]` goes exactly there and the flow continues after it.
//                 A panel keeps its `id` when it has one, otherwise gets the previous panel's id + 1 (the first gets 1).
//
// Sizes come from the panel builders' `w` and `h` (panel.libsonnet); dashboard.new applies flow to its `panels`.
local columns = 24;

local flatten(items) = std.flattenArrays([if std.isArray(item) then item else [item] for item in items]);

local nextLine(cursor) = if cursor.x == 0 then cursor else cursor { x: 0, y: cursor.y + cursor.line, line: 0 };

local place(cursor, panel) =
  local at = std.get(panel, 'at');
  local start = if at != null || cursor.x + panel.size.w <= columns then cursor else nextLine(cursor);
  local pos = if at != null then { x: at[0], y: at[1] } else { x: start.x, y: start.y };
  local line = if at != null then panel.size.h else std.max(start.line, panel.size.h);
  local id = std.get(panel, 'id', cursor.id + 1);
  {
    x: pos.x + panel.size.w,
    y: pos.y,
    line: line,
    id: id,
    panels: cursor.panels + [panel { id: id, gridPos: { x: pos.x, y: pos.y, w: panel.size.w, h: panel.size.h } }],
  };

{
  flow(items):: std.foldl(place, flatten(items), { x: 0, y: 0, line: 0, id: 0, panels: [] }).panels,
}
