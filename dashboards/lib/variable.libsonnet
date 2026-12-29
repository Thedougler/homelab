// Template variables for dashboard.new's `variables`. Plain objects: grafonnet's variable builders add current/options
// defaults these dashboards do not keep.
//
//   query(name, query, label=null, description=null, datasource=ds.prometheus, multi=false, includeAll=false,
//         current=null, refresh=2, sort=1)
//                         values from a datasource query, refreshed on time range change (2), sorted ascending (1);
//                         `query` is a string (label_values(...)) or, for Loki, its {label, stream, type, refId} object.
//                         includeAll adds All, with allValue '.*' (regex-safe for label matchers).
//   custom(name, values, label=null, description=null, multi=false, includeAll=false, current=null)
//                         a fixed comma-separated list
//   textbox(name, label=null, description=null)
//                         free text, empty by default
//   currentAll            the `current` of a variable that starts on All
local ds = import 'datasource.libsonnet';

local present(fields) = { [k]: fields[k] for k in std.objectFields(fields) if fields[k] != null };

local selection(multi, includeAll, current) = { multi: multi, includeAll: includeAll } + (if includeAll then { allValue: '.*' } else {}) + present({ current: current });

{
  currentAll: { text: 'All', value: '$__all' },

  query(name, query, label=null, description=null, datasource=ds.prometheus, multi=false, includeAll=false, current=null, refresh=2, sort=1)::
    { type: 'query', name: name, datasource: datasource, query: query, refresh: refresh, sort: sort }
    + present({ label: label, description: description })
    + selection(multi, includeAll, current),

  custom(name, values, label=null, description=null, multi=false, includeAll=false, current=null)::
    { type: 'custom', name: name, query: std.join(',', values), options: [] }
    + present({ label: label, description: description })
    + selection(multi, includeAll, current),

  textbox(name, label=null, description=null)::
    { type: 'textbox', name: name, query: '', current: { text: '', value: '' } }
    + present({ label: label, description: description }),
}
