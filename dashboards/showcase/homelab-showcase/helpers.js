// Business Text helpers of the showcase's header (hero.hbs). Each query's refId names its figure
// (homelab-showcase.jsonnet); `showcase` turns them into the template's model. A figure with no data reads "—", never
// 0, and an unknown status is never green.
const frames = context.panelData?.series ?? [];
const values = (ref) =>
  frames
    .filter((f) => f.refId === ref)
    .flatMap((f) => {
      const field = f.fields.find((c) => c.type === 'number');
      const v = field?.values[field.values.length - 1];
      return Number.isFinite(v) ? [{ labels: field.labels ?? {}, value: v }] : [];
    });
const one = (ref) => values(ref)[0]?.value ?? null;
const percent = (v, digits) => `${(v * 100).toFixed(digits)}%`;

// Service checks by category, in the order a reader thinks of the stack.
const ORDER = ['infrastructure', 'network', 'storage', 'apps'];
const NAMES = { infrastructure: 'Infrastructure', network: 'Network', storage: 'Storage', apps: 'Apps' };
const checks = new Map(values('checks').map((r) => [r.labels.category, r.value]));
const level = (v) => (v == null ? 'na' : v >= 1 ? 'ok' : v >= 0.9 ? 'warn' : 'bad');
const categories = ORDER.map((c) => {
  const v = checks.has(c) ? checks.get(c) : null;
  return { name: NAMES[c], pct: v == null ? '—' : percent(v, v >= 1 ? 0 : 1), cls: level(v) };
});

const online = one('online');
const expected = one('expected');
const known = categories.filter((c) => c.cls !== 'na');
const worst = known.some((c) => c.cls === 'bad') ? 'bad' : known.some((c) => c.cls === 'warn') ? 'warn' : 'ok';
const machinesShort = online != null && expected != null && online < expected;
let state = known.length === 0 ? 'na' : worst;
if (state === 'ok' && machinesShort) state = 'warn';
const STATES = {
  ok: 'All systems operational',
  warn: 'Partially degraded',
  bad: 'Service disruption',
  na: 'Status unknown',
};

// Each machine by its friendly name, with the time since it booted (whole days, then hours, then minutes), or
// "online" while a failed scrape hides that time, or "offline".
const booted = new Map(values('machine_uptime').map((r) => [r.labels.machine, r.value]));
const span = (s) => (s >= 86400 ? `${Math.floor(s / 86400)}d` : s >= 3600 ? `${Math.floor(s / 3600)}h` : `${Math.floor(s / 60)}m`);
const machineList = values('machine_online')
  .map((r) => {
    const name = r.labels.machine;
    const s = booted.get(name);
    const up = r.value >= 1;
    return { name, up: !up ? 'offline' : s == null ? 'online' : span(s), cls: up ? 'ok' : 'bad' };
  })
  .sort((a, b) => a.name.localeCompare(b.name));

const uptime = one('uptime');
// When the figures were recorded (the newest sample's Unix time); the ticker counts its age up every second.
const updated = one('updated');

const model = {
  state,
  stateText: STATES[state],
  updated: updated == null ? '' : Math.round(updated * 1000),
  uptime: uptime == null ? '—' : percent(uptime, uptime >= 0.9995 ? 2 : 1),
  machines: online == null || expected == null ? '—' : `${online} of ${expected}`,
  machineList,
  categories,
};

context.handlebars.registerHelper('showcase', () => model);
