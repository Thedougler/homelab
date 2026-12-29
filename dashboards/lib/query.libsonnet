// Query targets for a panel's `targets`, on grafonnet's query builders. Each returns one target without a refId;
// panel.libsonnet letters them A, B, ... in order. Extra fields merge in with `+ { hide: true }`.
//
//   prom(expr, legend=null)         Prometheus range query            {datasource, expr, legendFormat?}
//   instant(expr, legend=null)      Prometheus instant query          + instant: true
//   table(expr, legend=null)        instant query for a table panel   + instant: true, format: 'table'
//   rollup(expr, legend=null)       range query on the `rollups` datasource
//   loki(expr, legend=null)         Loki query (metric or log lines)  {datasource, expr, legendFormat?}
//   exported(target)                spells the editor state Grafana's UI saves: editorMode 'code', instant and range explicit
//
// `legend` null leaves legendFormat out (Grafana's automatic series name); '' would send an empty one.
local g = import 'github.com/grafana/grafonnet/gen/grafonnet-v13.0.0/main.libsonnet';

local legendOf(legend) = if legend == null then {} else g.query.prometheus.withLegendFormat(legend);

{
  prom(expr, legend=null):: g.query.prometheus.new('prometheus', expr) + legendOf(legend),
  instant(expr, legend=null):: self.prom(expr, legend) + g.query.prometheus.withInstant(true),
  table(expr, legend=null):: self.instant(expr, legend) + g.query.prometheus.withFormat('table'),
  rollup(expr, legend=null):: g.query.prometheus.new('rollups', expr) + legendOf(legend),
  loki(expr, legend=null):: g.query.loki.new('loki', expr) + legendOf(legend),
  exported(target):: target + g.query.prometheus.withEditorMode('code') + {
    local instant = std.get(target, 'instant', false),
    instant: instant,
    range: !instant,
  },
}
