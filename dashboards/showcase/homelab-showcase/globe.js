// Business Charts body: where attacks came from over the time shown, as a turning ECharts-GL globe whose texture is an
// off-screen world map with each country shaded by its attack count, a glowing point on each attacking country, and
// the busiest countries as chips beneath. Countries only: the series carries no address, and nothing marks the lab.
// Query (instant): attacks, showcase:attacks_by_country:count10m summed over the time shown, one series per `country`
// (ISO 3166 alpha-2).
// The panel's `map: json` option registers Business Charts' `world` GeoJSON; countryName and displayName come from
// lib/world-names.js, which the dashboard puts before this body.
const G = {
  ocean: '#0a1322',
  land: '#2c3850',
  border: '#46536d',
  scale: ['#fade2a', '#ff9830', '#f2495c', '#c4162a'],
};

const counts = frames('attacks').flatMap((f) => {
  const value = f.fields.find((c) => c.type === 'number');
  const v = value?.values[value.values.length - 1];
  const code = value?.labels?.country;
  return code && Number.isFinite(v) && v > 0 ? [{ code, name: countryName(code), label: displayName(code), value: v }] : [];
});
const max = Math.max(1, ...counts.map((c) => c.value));
const shade = (value) => echarts.color.lerp(Math.log(1 + value) / Math.log(1 + max), G.scale);

// A country's point: the mean of the outer ring of its largest polygon (by area) in the world GeoJSON.
const world = echarts.getMap('world');
const features = new Map((world?.geoJSON?.features ?? []).map((f) => [f.properties.name, f]));
const centre = (name) => {
  const geometry = features.get(name)?.geometry;
  if (!geometry) return null;
  const polygons = geometry.type === 'Polygon' ? [geometry.coordinates] : geometry.coordinates;
  const area = (r) => Math.abs(r.reduce((a, [x, y], i) => a + x * r[(i + 1) % r.length][1] - r[(i + 1) % r.length][0] * y, 0));
  const ring = polygons.map((p) => p[0]).sort((a, b) => area(b) - area(a))[0];
  if (!ring?.length) return null;
  const sum = ring.reduce((acc, [x, y]) => [acc[0] + x, acc[1] + y], [0, 0]);
  const at = [sum[0] / ring.length, sum[1] / ring.length];
  return at.every(Number.isFinite) ? at : null;
};

const key = '__homelabShowcaseGlobeTexture';
if (!window[key]) {
  window[key] = echarts.init(document.createElement('canvas'), null, { width: 4096, height: 2048 });
}
const texture = window[key];
texture.setOption(
  {
    animation: false,
    backgroundColor: G.ocean,
    series: [
      {
        type: 'map',
        map: 'world',
        left: 0,
        top: 0,
        right: 0,
        bottom: 0,
        boundingCoords: [
          [-180, 90],
          [180, -90],
        ],
        silent: true,
        label: { show: false },
        itemStyle: { areaColor: G.land, borderColor: G.border, borderWidth: 2 },
        data: counts.map((c) => ({ name: c.name, value: c.value, itemStyle: { areaColor: shade(c.value) } })),
      },
    ],
  },
  true
);

const ranked = [...counts].sort((a, b) => b.value - a.value);
const rich = { n: { color: C.ink, fontSize: 12, padding: [0, 3, 0, 0] }, v: { color: C.muted, fontSize: 12, padding: [0, 12, 0, 0] } };
ranked.slice(0, 6).forEach((c, i) => {
  rich[`d${i}`] = { color: shade(c.value), fontSize: 14, padding: [0, 4, 0, 0] };
});
const chips = ranked
  .slice(0, 6)
  .map((c, i) => `{d${i}|●}{n|${c.label}}{v|${c.value}}`)
  .join('');
const total = counts.reduce((a, c) => a + c.value, 0);

// A refresh merges into the live chart, so the globe keeps turning where it is; it is rebuilt on its first draw.
const first = !(context.panel.chart.getOption() || {}).globe;
const spin = { autoRotate: true, autoRotateDirection: 'cw', autoRotateSpeed: 6, autoRotateAfterStill: 4, damping: 0.9 };

const option = {
  backgroundColor: 'transparent',
  tooltip: {
    trigger: 'item',
    formatter: (p) => (p.data?.country ? `<b>${p.data.country}</b><br/>${p.data.count} attack${p.data.count === 1 ? '' : 's'} in the time shown` : ''),
  },
  title: {
    text: `{v|${total.toLocaleString('en')}}{n|attacks from ${counts.length} countries}`,
    left: 0,
    top: 0,
    textStyle: { rich: { v: { color: C.ink, fontSize: 22, fontWeight: 700 }, n: { color: C.muted, fontSize: 12, padding: [0, 0, 0, 6] } } },
  },
  graphic: [
    {
      type: 'text',
      left: 'center',
      bottom: 4,
      style: {
        text: counts.length ? chips : 'No attacks in the time shown',
        rich,
        fill: C.muted,
        fontSize: 12,
        width: context.panel.chart.getWidth() - 16,
        overflow: 'truncate',
        align: 'center',
      },
    },
  ],
  globe: {
    left: 0,
    top: 28,
    right: 0,
    bottom: 26,
    baseTexture: texture,
    shading: 'lambert',
    environment: 'none',
    globeRadius: 100,
    atmosphere: { show: true, offset: 4, color: '#5794f2', glowPower: 3, innerGlowPower: 1.2 },
    light: { main: { intensity: 0.6, alpha: 30, beta: -40 }, ambient: { intensity: 0.75 } },
    viewControl: first ? { ...spin, targetCoord: [-40, 25], distance: 165, minDistance: 120, maxDistance: 320, animation: false } : spin,
  },
  series: [
    {
      type: 'scatter3D',
      coordinateSystem: 'globe',
      blendMode: 'lighter',
      itemStyle: { color: C.pink, opacity: 0.95 },
      label: { show: false },
      data: counts
        .map((c) => ({ c, at: centre(c.name) }))
        .filter((x) => x.at)
        .map(({ c, at }) => ({ name: c.label, country: c.label, count: c.value, value: [...at, 0], symbolSize: 6 + 4 * Math.log2(1 + c.value) })),
    },
  ],
};

return { version: 2, notMerge: first, option };
