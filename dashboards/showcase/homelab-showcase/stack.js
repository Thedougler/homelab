// Business Text helpers of the showcase's stack sheet (stack.hbs). `STACK` (prepended by homelab-showcase.jsonnet, the
// rows' one definition) lists each technology with its figures; each figure's query has its refId. `stack` turns them
// into the template's model: every value formatted, a missing one "—".
const frames = context.panelData?.series ?? [];
const last = (ref) => {
  for (const f of frames) {
    if (f.refId !== ref) continue;
    const field = f.fields.find((c) => c.type === 'number');
    const v = field?.values[field.values.length - 1];
    if (Number.isFinite(v)) return v;
  }
  return null;
};

// Up to 9 999 a count is exact; above it, three significant digits (12.4M). Bytes are decimal, three significant digits.
const compact = new Intl.NumberFormat('en-US', { notation: 'compact', maximumSignificantDigits: 3 });
const count = (v) => (v < 10000 ? Math.round(v).toLocaleString('en-US') : compact.format(v));
const UNITS = ['B', 'kB', 'MB', 'GB', 'TB', 'PB'];
const bytes = (v) => {
  let i = 0;
  while (v >= 1000 && i < UNITS.length - 1) {
    v /= 1000;
    i += 1;
  }
  return `${v.toPrecision(3)} ${UNITS[i]}`;
};
const span = (s) => (s >= 86400 ? `${(s / 86400).toFixed(1)} days` : s >= 3600 ? `${(s / 3600).toFixed(1)} h` : `${Math.round(s / 60)} min`);
const FORMATS = {
  count,
  bytes,
  percent: (v) => `${Number((v * 100).toPrecision(3))}%`,
  span,
  // A Unix time, shown as the time since it.
  since: (v) => span(Math.max(0, Date.now() / 1000 - v)),
};

const model = {
  rows: STACK.map((row) => ({
    name: row.name,
    about: row.about,
    figures: row.figures.map((f) => {
      const v = last(f.ref);
      return { value: v == null ? '—' : FORMATS[f.format](v), label: f.label };
    }),
  })),
};

context.handlebars.registerHelper('stack', () => model);
