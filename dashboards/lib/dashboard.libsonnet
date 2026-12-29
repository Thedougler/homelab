// The dashboard envelope, on grafonnet's dashboard builder.
//
//   new(uid, title, tags=[], description=null, from='now-6h', refresh='1m', timezone='America/Vancouver', graphTooltip=null,
//       editable=false, links=[], variables=[], annotations=[], panels=[])
//       schemaVersion 41, time {from, to: 'now'}, `panels` laid out by layout.flow. null/empty arguments are left out
//       of the JSON (links []: no links bar). timezone is America/Vancouver, the one zone every time in the homelab is
//       read in; null leaves it to Grafana's default. graphTooltip 0 off, 1 shared crosshair,
//       2 shared tooltip. Extra top-level keys merge in with `+`.
//   link(title, uid, keepTime=true, icon=null, tooltip=null, includeVars=null, targetBlank=null)
//       an entry for `links`: a button to /d/<uid>; null options are left out
//   annotations.builtin   the "Annotations & Alerts" entry Grafana's UI saves, for `annotations`
//   exported              the keys Grafana's UI saves with their default values, for a dashboard that spells them:
//                         fiscalYearStartMonth, liveNow, weekStart, timepicker, version
local datasource = import 'datasource.libsonnet';
local g = import 'github.com/grafana/grafonnet/gen/grafonnet-v13.0.0/main.libsonnet';
local layout = import 'layout.libsonnet';

local present(fields) = { [k]: fields[k] for k in std.objectFields(fields) if fields[k] != null };

{
  new(uid, title, tags=[], description=null, from='now-6h', refresh='1m', timezone='America/Vancouver', graphTooltip=null, editable=false, links=[], variables=[], annotations=[], panels=[])::
    g.dashboard.new(title)
    + g.dashboard.withUid(uid)
    + g.dashboard.withTags(tags)
    + g.dashboard.withSchemaVersion(41)
    + g.dashboard.withEditable(editable)
    + g.dashboard.withRefresh(refresh)
    + { time: { from: from, to: 'now' } }
    + g.dashboard.withVariables(variables)
    + g.dashboard.withAnnotations(annotations)
    + { panels: layout.flow(panels) }  // not withPanels, which renumbers every id
    + (if description != null then g.dashboard.withDescription(description) else {})
    + (if timezone != null then g.dashboard.withTimezone(timezone) else { timezone:: '' })
    + (if graphTooltip != null then { graphTooltip: graphTooltip } else {})
    + (if std.length(links) > 0 then g.dashboard.withLinks(links) else {}),

  link(title, uid, keepTime=true, icon=null, tooltip=null, includeVars=null, targetBlank=null)::
    g.dashboard.link.link.new(title, '/d/' + uid)
    + { keepTime: keepTime }
    + present({ icon: icon, tooltip: tooltip, includeVars: includeVars, targetBlank: targetBlank }),

  annotations: {
    builtin: {
      builtIn: 1,
      datasource: datasource.grafana,
      enable: true,
      hide: true,
      iconColor: 'rgba(0, 211, 255, 1)',
      name: 'Annotations & Alerts',
      type: 'dashboard',
    },
  },

  exported: { fiscalYearStartMonth: 0, liveNow: false, weekStart: '', timepicker: {}, version: 1 },
}
