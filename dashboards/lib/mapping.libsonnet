// Value mappings (a panel's fieldConfig.defaults.mappings), as arrays: concatenate several with `+`.
//
//   noData(index=0)       the null and nan special mappings, shown as a grey "No data" (indexes `index` and `index + 1`)
//   states(list)          value mappings by position: [[value, text], [value, text, color], ...] keep the list's order
//                         e.g. states([[1, 'up', 'green'], [0, 'down', 'red']])
//
// Give noData a high index (90) beside other mappings, so the states keep their order ahead of it.
local noDataColor = '#6e7681';

local special(match, index) = {
  type: 'special',
  options: { match: match, result: { text: 'No data', color: noDataColor, index: index } },
};

{
  noData(index=0):: [special('null', index), special('nan', index + 1)],
  states(list):: [{
    type: 'value',
    options: {
      [std.toString(list[i][0])]: { text: list[i][1], index: i } + (if std.length(list[i]) > 2 then { color: list[i][2] } else {})
      for i in std.range(0, std.length(list) - 1)
    },
  }],
}
