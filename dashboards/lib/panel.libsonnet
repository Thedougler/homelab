// Panels. Plain objects, not grafonnet's panel builders: those stamp every panel with pluginVersion and a Mixed datasource
// and spell each option as a setter, where these dashboards keep a panel's whole look in one visible place.
//
//   stat(title, targets, ...)           value tiles: lastNotNull, coloured by value, no sparkline (6x4)
//   gauge(title, targets, ...)          radial gauges, one per field: lastNotNull, no threshold markers (12x6)
//   timeseries(title, targets, ...)     lines (12x8)
//   bargauge(title, targets, ...)       horizontal gradient bars (12x8)
//   table(title, targets, ...)          table; `transformations` shapes the columns (12x8)
//   stateTimeline(title, targets, ...)  state bands per series (24x8)
//   logs(title, targets, ...)           Loki log lines (24x14)
//   heatmap(title, targets, ...)        bucketed colour cells (12x8)
//   barchart(title, targets, ...)       bars per category row of a table frame (12x8)
//   echarts(title, targets, ...)        Business Charts: options.getOption is the chart's JavaScript (12x10)
//   text(title, targets, ...)           Business Text: options.content is a Handlebars template per row (12x8)
//   row(title, id=null)                 full-width section header
//
// Every panel builder (row excepted) takes the same arguments after `title` and `targets` (one target or an array, see
// query.libsonnet; refIds A, B, ... are filled in, the panel datasource is the first target's):
//   unit, decimals, min, max            fieldConfig.defaults  (unit.libsonnet)
//   thresholds, mappings, color         fieldConfig.defaults  (threshold.libsonnet, mapping.libsonnet)
//   custom                              fieldConfig.defaults.custom (timeseries and state-timeline draw options)
//   defaults                            more fieldConfig.defaults keys, merged in (noValue, ...)
//   overrides                           fieldConfig.overrides
//   options                             merged over the type's base options (below)
//   transformations, description        only when given
//   w, h                                grid size, 24 columns wide (defaults above)
//   id                                  keep an existing panel id; otherwise the previous panel's id + 1
//   at                                  [x, y] to place the panel exactly instead of flowing (layout.libsonnet)
// Null arguments are left out of the JSON. Anything else is plain object merge on the result:
//   p.timeseries(...) + { interval: '1h', options+: { tooltip: { mode: 'single' } } }
//
// Base options: stat {reduceOptions: lastNotNull, colorMode: 'value', graphMode: 'none', textMode: 'auto'};
// bargauge {reduceOptions: lastNotNull, orientation: 'horizontal', displayMode: 'gradient', showUnfilled: true,
// textMode: 'value_and_name'}; others {}.
//
//   legend.list(placement='bottom')           {displayMode: 'list', placement}
//   legend.table(calcs, placement='bottom')   {displayMode: 'table', placement, calcs}
//   tooltip.multi(sort=null)                  {mode: 'multi', sort?}   for options.legend and options.tooltip
//   fixedColor(seriesName, color)             an `overrides` entry: the series called seriesName in a fixed colour
local g = import 'github.com/grafana/grafonnet/gen/grafonnet-v13.0.0/main.libsonnet';

local present(fields) = { [k]: fields[k] for k in std.objectFields(fields) if fields[k] != null };

local lettered(targets) = [
  { refId: std.char(std.codepoint('A') + i) } + targets[i]
  for i in std.range(0, std.length(targets) - 1)
];

local reduceLast = { reduceOptions: { calcs: ['lastNotNull'], fields: '', values: false } };

local make(type, baseW, baseH, baseOptions) = function(
  title,
  targets,
  unit=null,
  decimals=null,
  min=null,
  max=null,
  thresholds=null,
  mappings=null,
  color=null,
  custom=null,
  defaults={},
  overrides=[],
  options={},
  transformations=null,
  description=null,
  w=baseW,
  h=baseH,
  id=null,
  at=null,
                                              )
  local list = lettered(if std.isArray(targets) then targets else [targets]);
  {
    type: type,
    title: title,
    datasource: list[0].datasource,
    targets: list,
    fieldConfig: {
      defaults: present({
        unit: unit,
        decimals: decimals,
        min: min,
        max: max,
        thresholds: thresholds,
        mappings: mappings,
        color: color,
        custom: custom,
      }) + defaults,
      overrides: overrides,
    },
    options: baseOptions + options,
  }
  + present({ id: id, description: description, transformations: transformations })
  + { size:: { w: w, h: h }, at:: at };

{
  stat: make('stat', 6, 4, reduceLast { colorMode: 'value', graphMode: 'none', textMode: 'auto' }),
  gauge: make('gauge', 12, 6, reduceLast { orientation: 'auto', showThresholdMarkers: false, showThresholdLabels: false, sizing: 'auto' }),
  timeseries: make('timeseries', 12, 8, {}),
  // textMode: with 'auto', the default, a single bar has no name, so a list with one entry doesn't say which.
  // Context7: /grafana/grafana/v13.3.2, "bargauge shouldShowName textMode"
  bargauge: make('bargauge', 12, 8, reduceLast { orientation: 'horizontal', displayMode: 'gradient', showUnfilled: true, textMode: 'value_and_name' }),
  table: make('table', 12, 8, {}),
  stateTimeline: make('state-timeline', 24, 8, {}),
  logs: make('logs', 24, 14, {}),
  heatmap: make('heatmap', 12, 8, {}),
  barchart: make('barchart', 12, 8, {}),
  // Business Charts (Apache ECharts): `options={ getOption: importstr 'chart.js' }`, the function body that turns
  // context.panel.data into an ECharts option. Code mode only, so the chart is all in that one file.
  echarts: make('volkovlabs-echarts-panel', 12, 10, { renderer: 'canvas', editorMode: 'code', editor: { format: 'auto' }, map: 'none' }),
  // Business Text: `options={ content: importstr 'card.hbs', helpers?, styles? }`, a Handlebars template per row.
  text: make('marcusolsson-dynamictext-panel', 12, 8, { renderMode: 'everyRow', wrap: false, editors: [], contentPartials: [] }),

  row(title, id=null):: g.panel.row.new(title) + { panels: [] } + present({ id: id }) + { size:: { w: 24, h: 1 }, at:: null },

  legend: {
    list(placement='bottom'):: { displayMode: 'list', placement: placement },
    table(calcs, placement='bottom'):: { displayMode: 'table', placement: placement, calcs: calcs },
  },
  tooltip: {
    multi(sort=null):: { mode: 'multi' } + present({ sort: sort }),
  },

  fixedColor(seriesName, color):: {
    matcher: { id: 'byName', options: seriesName },
    properties: [{ id: 'color', value: { mode: 'fixed', fixedColor: color } }],
  },
}
