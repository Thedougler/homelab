// The public showcase at stats.nickdavenock.pro and mylab.nickdavenock.pro: exact figures of the lab from the
// showcase:* recording rules (alerts/showcase.yaml). Its data contract (#1035, policy/showcase) allows no host names or
// other private detail; `mise run lint:showcase` checks the rendered JSON.
//
// The page is meant to read as a well-made Grafana dashboard, not a custom site (Nick, 2026-12-19: crisp, clean,
// professional, never looking modified): every figure is a native panel in Grafana's own type and classic palette, used
// by meaning (blue capacity, orange threats, green health and defences, purple workloads, cyan speed). Two panels are
// custom, each because Grafana has no panel for it: the header (Business Text: what the lab is, its live status and the
// figures' age, counted up between refreshes by ticker.js) and the attack globe (Business Charts). Their code lives
// beside this file in homelab-showcase/; nothing loads from outside Grafana (policy/showcase).
//
// Grafana's own time picker and refresh picker drive every panel (the share enables time selection,
// grafana/dashboards.yaml). Stat sparklines and charts read the `rollups` data source (VictoriaMetrics, 400 days), so any
// range works; a figure "in the time shown" sums or averages over `$__range`.
local h = import 'homelab.libsonnet';

local p = h.panel;
local q = h.q;

// Queries in Grafana's editor state (code mode, instant or range explicit), refId named after the figure. `now` is the
// current value from Prometheus; `over` a range over the time shown from the rollups; `inView` one value for the
// whole time shown, from the rollups.
local now(ref, expr) = q.exported(q.instant(expr)) + { refId: ref };
local over(ref, expr, legend=null) = q.exported(q.rollup(expr, legend)) + { refId: ref };
local inView(ref, expr) = q.exported(q.rollup(expr) + { instant: true }) + { refId: ref };
local mixed = { datasource: h.datasource.ref('datasource', '-- Mixed --') };

// Counts per hour summed over the time shown (a subquery stepping an hour reads each hourly sample once).
local hourlySum(series) = 'sum(sum_over_time(%s[$__range:1h]))' % series;
// A rate in bits per second integrated into bytes over the time shown.
local bytesIn(series) = 'sum(sum_over_time(%s[$__range:5m])) * 300 / 8' % series;
// A series averaged over each step Grafana picks for the time shown. `max` folds a series the rollups hold twice
// (with and without an old replica label) into one.
local stepped(series) = 'max(avg_over_time(%s[$__interval]))' % series;

// Grafana's classic palette.
local palette = {
  blue: '#5794f2',
  cyan: '#33b5e5',
  green: '#73bf69',
  yellow: '#fade2a',
  orange: '#ff9830',
  red: '#f2495c',
  purple: '#b877d9',
  pink: '#ff7383',
};

// A figure of a stat row. `trend` draws its value over the time shown as a sparkline (the last point is the current
// value); `view` is one figure for the whole time shown; neither is the current value with no line.
local figure(ref, name, expr, unit='none', trend=false, view=false, decimals=null, color=null) = {
  target: if trend then over(ref, 'max(%s)' % expr) else if view then inView(ref, expr) else now(ref, expr),
  override: {
    matcher: { id: 'byFrameRefID', options: ref },
    properties: [{ id: 'displayName', value: name }, { id: 'unit', value: unit }]
                + (if decimals == null then [] else [{ id: 'decimals', value: decimals }])
                + (if color == null then [] else [{ id: 'color', value: { mode: 'fixed', fixedColor: color } }]),
  },
};

// A row of figures: one native stat panel, name above value, every value in the section's colour, a sparkline where the
// figure has one. The description says what each figure counts.
local stats(id, title, figures, color, description, w=24, h=5) =
  p.stat(
    title,
    [f.target for f in figures],
    color={ mode: 'fixed', fixedColor: color },
    defaults={ noValue: '—' },
    overrides=[f.override for f in figures],
    options={
      colorMode: 'value',
      graphMode: 'area',
      textMode: 'value_and_name',
      justifyMode: 'center',
      orientation: 'auto',
      wideLayout: true,
      showPercentChange: false,
    },
    description=description,
    id=id,
    w=w,
    h=h,
  ) + mixed + { maxDataPoints: 120 };

// A native time-series panel over the time shown: lines with a light fill, or bars for counts per step; the legend
// table lists each series' mean, peak and latest value (total and peak for bars). `series` maps each legend name to its
// colour, and optionally a display `label` and a `unit` on a second axis; `step` is the smallest step Grafana may pick.
local graph(id, title, unit, targets, series, w, h, bars=false, stack=false, step=null, max=null, description=null) =
  p.timeseries(
    title,
    targets,
    unit=unit,
    min=0,
    max=max,
    defaults={ noValue: '—' },
    custom={
      drawStyle: if bars then 'bars' else 'line',
      lineInterpolation: 'smooth',
      lineWidth: if bars then 1 else 2,
      fillOpacity: if bars then 80 else 12,
      gradientMode: 'opacity',
      showPoints: 'never',
      spanNulls: true,
      barAlignment: 0,
      stacking: { mode: if stack then 'normal' else 'none', group: 'A' },
      axisSoftMin: 0,
      axisBorderShow: false,
    },
    overrides=[
      {
        matcher: { id: 'byName', options: name },
        properties: [{ id: 'color', value: { mode: 'fixed', fixedColor: series[name].color } }]
                    + (if std.objectHas(series[name], 'label') then [{ id: 'displayName', value: series[name].label }] else [])
                    + (if std.objectHas(series[name], 'unit') then [{ id: 'unit', value: series[name].unit }, { id: 'custom.axisPlacement', value: 'right' }] else []),
      }
      for name in std.objectFields(series)
    ],
    options={
      // Below the chart Grafana caps the legend table's height and scrolls it, so a chart with four or more series, or a
      // chart wider than half the page with three or more lines, puts its table on the right.
      legend: {
        displayMode: 'table',
        placement:
          local n = std.length(std.objectFields(series));
          if n >= 4 || (!bars && w > 12 && n >= 3) then 'right' else 'bottom',
        calcs: if bars then ['sum', 'max'] else ['mean', 'max', 'lastNotNull'],
        showLegend: true,
      },
      tooltip: { mode: 'multi', sort: 'desc' },
    },
    description=description,
    id=id,
    w=w,
    h=h,
  ) + (if step == null then {} else { interval: step }) + { maxDataPoints: 200 };

// The stack sheet's rows: each technology, one plain sentence (55 characters at most, so it fits one line) on what it
// does here, and its figures (refId, label, query, format in homelab-showcase/stack.js). Per day means the last 24
// hours.
local fig(ref, label, expr, format='count') = { ref: ref, label: label, expr: expr, format: format };
local stack = [
  {
    name: 'K3s',
    about: 'Kubernetes on bare metal, with VMs beside containers.',
    figures: [
      fig('k3s_nodes', 'nodes', 'showcase:k3s_nodes:count'),
      fig('etcd_voters', 'etcd voters', 'showcase:etcd_voters:count'),
      fig('vms', 'virtual machines', 'showcase:vms_running:count'),
      fig('api', 'API calls a day', 'showcase:api_requests_day:count'),
    ],
  },
  {
    name: 'Flux',
    about: 'Keeps the cluster in step with Git and undoes drift.',
    figures: [
      fig('flux_objects', 'objects', 'showcase:flux_resources:count'),
      fig('helm', 'Helm releases', 'showcase:helm_releases:count'),
      fig('flux_ready', 'ready', 'showcase:flux_ready:ratio', 'percent'),
      fig('syncs', 'syncs a day', 'showcase:flux_reconciles_day:count'),
    ],
  },
  {
    name: 'OpenTofu and Ansible',
    about: 'Cloud resources as code; hosts configure themselves.',
    figures: [
      fig('tofu_roots', 'OpenTofu roots', 'showcase:tofu_roots:count'),
      fig('tofu_run', 'since the last apply', 'showcase:tofu_reconciled:timestamp', 'since'),
      fig('ansible', 'hosts converging', 'showcase:ansible_hosts:count'),
    ],
  },
  {
    name: 'Longhorn',
    about: 'Block storage replicated across nodes, self-healing.',
    figures: [
      fig('volumes', 'volumes', 'showcase:longhorn_volumes:count'),
      fig('replicas', 'replicas', 'showcase:longhorn_replicas:count'),
      fig('healthy', 'healthy', 'showcase:longhorn_healthy:ratio', 'percent'),
      fig('backup_data', 'backed up', 'showcase:longhorn_backup_bytes:sum', 'bytes'),
    ],
  },
  {
    name: 'OpenZFS',
    about: 'Checksummed storage for media, backups and apps.',
    figures: [
      fig('zfs_capacity', 'capacity', 'showcase:storage_bytes:sum', 'bytes'),
      fig('datasets', 'datasets', 'showcase:zfs_datasets:count'),
      fig('zfs_read', 'read a day', 'showcase:zfs_read_day:bytes', 'bytes'),
      fig('zfs_written', 'written a day', 'showcase:zfs_written_day:bytes', 'bytes'),
    ],
  },
  {
    name: 'CloudNativePG',
    about: 'PostgreSQL with replicas and point-in-time recovery.',
    figures: [
      fig('databases', 'databases', 'showcase:postgres_databases:count'),
      fig('instances', 'instances', 'showcase:postgres_instances:count'),
      fig('pitr', 'recovery window', 'showcase:postgres_recovery_window:seconds', 'span'),
      fig('backup_age', 'max backup age', 'showcase:postgres_backup_age:seconds', 'span'),
    ],
  },
  {
    name: 'Prometheus, Loki and Tempo',
    about: 'Metrics, logs and traces: the data behind this page.',
    figures: [
      fig('series', 'series', 'showcase:metric_series:count'),
      fig('samples', 'samples a second', 'showcase:samples:rate5m'),
      fig('log_lines', 'log lines a day', 'showcase:log_lines_day:count'),
      fig('spans', 'spans a day', 'showcase:spans_day:count'),
    ],
  },
  {
    name: 'KEDA',
    about: 'Idle apps scale to zero and wake when work arrives.',
    figures: [
      fig('scaled', 'apps on demand', 'showcase:keda_scaled_objects:count'),
      fig('awake', 'awake now', 'showcase:keda_awake:count'),
      fig('asleep', 'of the day asleep', 'showcase:keda_zero:ratio', 'percent'),
    ],
  },
  {
    name: 'Cloudflare',
    about: 'This page arrives through an outbound-only tunnel.',
    figures: [
      fig('tunnel', 'tunnel links', 'showcase:tunnel_connections:count'),
      fig('edges', 'edge sites', 'showcase:tunnel_edge_locations:count'),
      fig('requests', 'requests a day', 'showcase:tunnel_requests_day:count'),
    ],
  },
];

local capacity = [
  ['cpu', 'CPU', 'showcase:cpu_used:ratio'],
  ['memory', 'Memory', 'showcase:memory_used:ratio'],
  ['storage', 'Network storage', 'showcase:storage_used:ratio'],
  ['shared_storage', 'Shared storage', 'showcase:shared_storage_used:ratio'],
  ['gpu', 'GPU', 'showcase:gpu_used:ratio'],
];

h.dashboard.new(
  uid='homelab-showcase',
  title='Homelab showcase',
  tags=['showcase'],
  description='Live figures of a self-hosted lab: capacity, security, speed, workloads and automation.',
  from='now-24h',
  refresh='30s',
  graphTooltip=1,
  panels=[
    // What the lab is, and whether it is well.
    p.text(
      '',
      [
        now('checks', 'showcase:service_checks_passing:ratio'),
        now('online', 'showcase:machines_online:count'),
        now('expected', 'showcase:machines_expected:count'),
        now('machine_uptime', 'showcase:machine_uptime:seconds'),
        now('machine_online', 'showcase:machine_online:bool'),
        now('updated', 'timestamp(showcase:machines_online:count)'),
        inView('uptime', 'avg(avg_over_time(showcase:uptime:ratio[$__range]))'),
      ],
      options={
        content: importstr 'homelab-showcase/hero.hbs',
        defaultContent: importstr 'homelab-showcase/hero.hbs',
        helpers: importstr 'homelab-showcase/helpers.js',
        afterRender: importstr 'homelab-showcase/ticker.js',
        styles: importstr 'homelab-showcase/showcase.css',
        renderMode: 'data',
        externalStyles: [],
      },
      id=1,
      w=24,
      h=7,
    ) + mixed,

    // Hardware and how much of it is in use.
    stats(
      2,
      'Hardware',
      [
        figure('online', 'Machines online', 'showcase:machines_online:count', trend=true),
        figure('threads', 'CPU threads', 'showcase:cpu_threads:count', trend=true),
        figure('memory', 'Memory', 'showcase:memory_bytes:sum', 'bytes', trend=true),
        figure('storage', 'Network storage', 'showcase:storage_bytes:sum', 'decbytes', trend=true),
        figure('shared', 'Shared storage', 'showcase:shared_storage_bytes:sum', 'decbytes', trend=true),
        figure('disks', 'Drives', 'showcase:disks:count', trend=true),
        figure('gpus', 'GPUs', 'showcase:gpus:count', trend=true),
        figure('containers', 'Containers', 'showcase:containers_running:count', trend=true),
      ],
      palette.blue,
      'Bare-metal machines reporting; processor threads and memory installed across them; the ZFS pool shared over NFS and SMB; the SSDs and NVMe drives Longhorn replicates across nodes; physical drives in every machine; graphics processors for media and AI; containers running now.',
    ),
    // Panel 3 is the one Gatus `stats-data` queries (refId `cpu`).
    p.gauge(
      'Capacity in use',
      [now(c[0], c[2]) for c in capacity],
      unit='percentunit',
      decimals=1,
      min=0,
      max=1,
      color={ mode: 'thresholds' },
      thresholds={ mode: 'absolute', steps: [{ color: palette.blue, value: null }, { color: palette.orange, value: 0.7 }, { color: palette.red, value: 0.9 }] },
      defaults={ noValue: '—' },
      overrides=[{ matcher: { id: 'byFrameRefID', options: c[0] }, properties: [{ id: 'displayName', value: c[1] }] } for c in capacity],
      description='Share in use now of every machine’s processors and memory, the ZFS network storage, the replicated shared storage and the NVIDIA GPUs. Blue below 70 %, orange to 90 %, red above.',
      id=3,
      w=24,
      h=6,
    ),
    graph(
      4,
      'Use',
      'percentunit',
      [over(c[0], stepped(c[2]), c[1]) for c in capacity],
      {
        CPU: { color: palette.blue },
        Memory: { color: palette.purple },
        'Network storage': { color: palette.yellow },
        'Shared storage': { color: palette.orange },
        GPU: { color: palette.green },
      },
      16,
      9,
      max=1,
    ),
    stats(
      5,
      'Efficiency',
      [
        figure('power', 'Wall power', 'showcase:power_watts:sum', 'watt', trend=true),
        figure('energy', 'Energy/day', 'showcase:energy_kwh_day:sum', 'kwatth', trend=true, decimals=1),
        figure('ci_jobs', 'CI jobs/day', 'showcase:ci_jobs_day:count', trend=true),
      ],
      palette.green,
      'The whole lab’s power at the wall, measured at the smart plugs, and its energy over the last 24 hours; CI jobs self-hosted runners finished in the last 24 hours.',
      w=8,
      h=9,
    ),

    // The stack: one row per major technology, what it does here and how hard it works (Nick, 2026-12-19), set as a
    // quiet table so nine technologies read as one list.
    p.text(
      'The stack',
      [now(f.ref, f.expr) for row in stack for f in row.figures],
      options={
        content: importstr 'homelab-showcase/stack.hbs',
        defaultContent: importstr 'homelab-showcase/stack.hbs',
        helpers: 'const STACK = %s;\n%s' % [
          std.manifestJsonMinified([{ name: r.name, about: r.about, figures: [{ ref: f.ref, label: f.label, format: f.format } for f in r.figures] } for r in stack]),
          importstr 'homelab-showcase/stack.js',
        ],
        styles: importstr 'homelab-showcase/stack.css',
        renderMode: 'data',
        externalStyles: [],
      },
      description='Per day: the last 24 hours. Every figure is live and exact.',
      id=22,
      w=24,
      h=11,
    ) + mixed,

    // Security: what attacked the public sites and what stopped it.
    stats(
      9,
      'Threats detected and stopped',
      [
        figure('attacks', 'Attacks detected', hourlySum('showcase:attacks:count1h'), view=true, color=palette.orange),
        figure('countries', 'Countries', 'count(sum by (country) (sum_over_time(showcase:attacks_by_country:count10m[$__range:10m]))) or vector(0)', view=true, color=palette.orange),
        figure('banned', 'Banned now', 'showcase:attackers_banned:count', trend=true),
        figure('blocklist', 'Blocklisted', 'showcase:blocklist_addresses:count', trend=true),
        figure('inspected', 'Requests inspected', hourlySum('showcase:requests_inspected:count1h'), view=true),
        figure('blocked', 'Requests blocked', hourlySum('showcase:requests_blocked:count1h'), view=true),
        figure('lines', 'Log lines analysed', hourlySum('showcase:log_lines_analysed:count1h'), view=true),
      ],
      palette.green,
      'In the time shown: attacks CrowdSec detected on the public sites and the countries they came from, the requests the web application firewall inspected and blocked, and the log lines read for attack patterns. Now: attackers banned by the lab’s own rules, and known-bad addresses refused before they reach a site.',
    ),
    p.echarts(
      'Where attacks come from',
      [inView('attacks', 'sum by (country) (sum_over_time(showcase:attacks_by_country:count10m[$__range:10m]))')],
      options={ map: 'json', getOption: (importstr 'homelab-showcase/prelude.js') + '\n' + (importstr 'world-names.js') + '\n' + (importstr 'homelab-showcase/globe.js') },
      description='Each country shades from yellow to red by the attacks its addresses made on the public sites in the time shown. Drag to turn.',
      id=10,
      w=10,
      h=13,
    ),
    graph(
      11,
      'Attacks by type',
      'none',
      [over('attacks', 'sum by (kind) (sum_over_time(showcase:attacks:count1h[$__interval:1h]))', '{{kind}}')],
      {
        scan: { color: palette.yellow, label: 'Scans and probes' },
        bot: { color: palette.orange, label: 'Bad bots' },
        brute_force: { color: palette.pink, label: 'Password guessing' },
        exploit: { color: palette.red, label: 'Exploit attempts' },
      },
      14,
      13,
      bars=true,
      stack=true,
      step='1h',
      description='CrowdSec’s detections on the public sites per step: scans for admin pages and sensitive files, abusive bots, sign-in guessing, and attempts at known vulnerabilities.',
    ) + { maxDataPoints: 60 },
    graph(
      12,
      'Web firewall',
      'none',
      [
        over('inspected', 'sum(sum_over_time(showcase:requests_inspected:count1h[$__interval:1h]))', 'inspected'),
        over('blocked', 'sum(sum_over_time(showcase:requests_blocked:count1h[$__interval:1h]))', 'blocked'),
      ],
      { inspected: { color: palette.blue }, blocked: { color: palette.red } },
      24,
      8,
      bars=true,
      step='1h',
      description='Every public request passes a blocklist of known attackers, then a web application firewall that matches it against known exploits; requests per step.',
    ) + { maxDataPoints: 60 },

    // Speed.
    stats(
      13,
      'Speed',
      [
        figure('down', 'Download', 'showcase:internet_download_mbps:max', 'Mbits', trend=true),
        figure('up', 'Upload', 'showcase:internet_upload_mbps:max', 'Mbits', trend=true),
        figure('ping', 'Latency', 'showcase:internet_ping_ms:max', 'ms', trend=true),
        figure('tested', 'Speed tested', 'max(showcase:internet_tested:timestamp) * 1000', 'dateTimeFromNow'),
        figure('link', 'Host links', 'max(showcase:network_link_bits:max)', 'bps'),
        figure('response', 'Service response', 'showcase:check_response:seconds', 's', trend=true),
      ],
      palette.cyan,
      'The internet link as the router’s hourly speed test measures it, and when it last ran; the machines’ fastest network links; the mean time the monitored services take to answer.',
    ),
    graph(
      14,
      'Throughput',
      'bps',
      [over('network', stepped('showcase:network_bits:rate1m'), 'network'), over('disk', stepped('showcase:disk_bytes:rate5m'), 'disk')],
      { network: { color: palette.cyan }, disk: { color: palette.purple, unit: 'Bps' } },
      24,
      8,
      description='Bits received per second by every machine, and bytes read and written per second by every physical drive.',
    ),

    // Workloads and the media pipeline.
    stats(
      17,
      'Workloads',
      [
        figure('pods', 'Pods', 'showcase:pods_running:count', trend=true),
        figure('workloads', 'Workloads', 'showcase:workloads:count', trend=true),
        figure('namespaces', 'Namespaces', 'showcase:namespaces:count', trend=true),
        figure('volumes', 'Volumes', 'showcase:volumes:count', trend=true),
        figure('database', 'Databases', 'showcase:database_bytes:sum', 'decbytes', trend=true),
        figure('processed', 'Data processed', bytesIn('showcase:media_ingest_bits:rate5m'), 'decbytes', view=true),
        figure('streamed', 'Streamed', bytesIn('showcase:media_stream_bits:rate5m'), 'decbytes', view=true),
      ],
      palette.purple,
      'Pods running; Deployments, StatefulSets and DaemonSets; namespaces; persistent volumes; PostgreSQL data under CloudNativePG. In the time shown: data the ingest pipeline processed and media streamed to screens at home and away.',
    ),
    graph(
      18,
      'Media pipeline',
      'bps',
      [over('ingest', stepped('showcase:media_ingest_bits:rate5m'), 'processed'), over('stream', stepped('showcase:media_stream_bits:rate5m'), 'streamed')],
      { processed: { color: palette.orange }, streamed: { color: palette.green } },
      12,
      9,
      description='Bits per second the ingest pipeline receives and the media server streams to screens.',
    ),
    graph(
      19,
      'Media data',
      'decbytes',
      [
        over('ingest', 'sum(sum_over_time(showcase:media_ingest_bits:rate5m[$__interval:5m])) * 300 / 8', 'processed'),
        over('stream', 'sum(sum_over_time(showcase:media_stream_bits:rate5m[$__interval:5m])) * 300 / 8', 'streamed'),
      ],
      { processed: { color: palette.orange }, streamed: { color: palette.green } },
      12,
      9,
      bars=true,
      step='1h',
      description='Bytes per step the ingest pipeline processed and the media server streamed.',
    ) + { maxDataPoints: 60 },

    // Automation: what the lab did by itself.
    stats(
      8,
      'Automation',
      [
        figure('merged', 'PRs merged', 'max(showcase:pull_requests_merged:count) - max(min_over_time(showcase:pull_requests_merged:count[$__range]))', view=true),
        figure('merged_total', 'PRs, all time', 'showcase:pull_requests_merged:count', trend=true),
        figure('images', 'Images built', hourlySum('showcase:builds:count1h{kind="image"}'), view=true),
        figure('firmware', 'Firmware built', hourlySum('showcase:builds:count1h{kind="firmware"}'), view=true),
        figure('packages', 'Packages built', hourlySum('showcase:builds:count1h{kind="package"}'), view=true),
        figure('deploys', 'Deploys', 'showcase:deploys_day:count', trend=true),
        figure('backups', 'Backups made', 'showcase:backups_day:count', trend=true),
        figure('restarts', 'Auto restarts', 'showcase:restarts_day:count', trend=true),
      ],
      palette.green,
      'In the time shown: pull requests merged into the lab’s Git repository, and the builds CI ran: container images (CI runners, AI and remediation services, apps), router firmware images, and software packages and installers. All pull requests merged since the repository began. In the last 24 hours: configuration versions pulled from Git and applied; backups of disks, virtual machines, databases and cluster state; containers restarted after a crash or failed health check.',
    ),
    graph(
      21,
      'Delivery',
      'none',
      [
        over('merged', 'sum(sum_over_time(showcase:pull_requests_merged:count1h[$__interval:1h]))', 'pull requests merged'),
        over('builds', 'sum by (kind) (sum_over_time(showcase:builds:count1h[$__interval:1h]))', '{{kind}}'),
      ],
      {
        'pull requests merged': { color: palette.blue },
        image: { color: palette.purple, label: 'container images built' },
        firmware: { color: palette.orange, label: 'firmware images built' },
        package: { color: palette.yellow, label: 'packages built' },
      },
      12,
      9,
      bars=true,
      step='1h',
      stack=true,
      description='Pull requests merged into the lab’s Git repository, and the container images, router firmware and software packages CI built, per step.',
    ) + { maxDataPoints: 60 },
    graph(
      20,
      'Automation, rolling 24 hours',
      'none',
      [
        over('deploys', 'max(showcase:deploys_day:count)', 'deploys'),
        over('ci', 'max(showcase:ci_jobs_day:count)', 'CI jobs'),
        over('backups', 'max(showcase:backups_day:count)', 'backups'),
      ],
      { deploys: { color: palette.blue }, 'CI jobs': { color: palette.purple }, backups: { color: palette.green } },
      12,
      9,
      description='At each moment, the changes deployed from Git, the CI jobs run and the backups made in the 24 hours before it.',
    ),
  ],
) + h.dashboard.exported + { timepicker: { refresh_intervals: ['10s', '30s', '1m', '5m', '15m', '1h'] } }
