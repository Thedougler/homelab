// Put before the globe's Business Charts body (globe.js): Grafana's theme text tones and the classic palette's pink, and
// the panel's frames by refId.
const { data } = context.panel;
const echarts = context.echarts;
const theme = context.grafana.theme;
const C = {
  pink: '#ff7383',
  ink: theme.colors.text.primary,
  muted: theme.colors.text.secondary,
};
const frames = (ref) => data.series.filter((f) => f.refId === ref);
