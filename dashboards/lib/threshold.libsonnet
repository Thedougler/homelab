// Threshold step lists and the colour modes that use them (a panel's fieldConfig.defaults.thresholds and .color).
//
//   absolute(base, above=[])    {mode: 'absolute', steps: [{color: base, value: null}, {color: c, value: v} for [v, c] in above]}
//   base(color)                 one step, no limit: a fixed colour that thresholds never change
//   warnCrit(warn, crit)        green, then orange from `warn`, red from `crit`
//   redAbove(limit)             green until `limit`, red from there
//   greenFrom(limit)            red until `limit`, green from there (1 for an up/down flag)
//
//   byThresholds                {mode: 'thresholds'}: colour the value by its threshold step
//   fixed(color)                {mode: 'fixed', fixedColor: color}
//   palette                     {mode: 'palette-classic'}: one colour per series
//
// `above` pairs are [value, color], lowest value first. Colours are Grafana names ('green', 'dark-red') or hex.
{
  absolute(base, above=[]):: {
    mode: 'absolute',
    steps: [{ color: base, value: null }] + [{ color: step[1], value: step[0] } for step in above],
  },
  base(color):: self.absolute(color),
  warnCrit(warn, crit):: self.absolute('green', [[warn, 'orange'], [crit, 'red']]),
  redAbove(limit):: self.absolute('green', [[limit, 'red']]),
  greenFrom(limit):: self.absolute('red', [[limit, 'green']]),

  byThresholds: { mode: 'thresholds' },
  fixed(color):: { mode: 'fixed', fixedColor: color },
  palette: { mode: 'palette-classic' },
}
