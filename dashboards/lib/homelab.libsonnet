// The one import a dashboard needs: `local h = import 'homelab.libsonnet';` then h.dashboard.new(...), h.panel.stat(...),
// h.q.instant(...), h.threshold.warnCrit(...), h.mapping.noData(), h.unit.bytes, h.layout.flow(...), h.variable.query(...).
// Each field is the module of the same name in this directory; read its header for the builders.
{
  datasource: import 'datasource.libsonnet',
  q: import 'query.libsonnet',
  threshold: import 'threshold.libsonnet',
  mapping: import 'mapping.libsonnet',
  unit: import 'unit.libsonnet',
  panel: import 'panel.libsonnet',
  layout: import 'layout.libsonnet',
  variable: import 'variable.libsonnet',
  dashboard: import 'dashboard.libsonnet',
}
