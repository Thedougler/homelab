// Grafana unit ids for a panel's `unit`, spelled once so a typo fails the render instead of drawing a bare number.
// Each field is the id Grafana saves; the comment says how it reads.
{
  none: 'none',  // plain number
  short: 'short',  // 1.2 K, 3 Mil
  percent: 'percent',  // 0-100
  percentunit: 'percentunit',  // 0-1 drawn as a percentage
  bytes: 'bytes',  // IEC: KiB, MiB
  decbytes: 'decbytes',  // SI: kB, MB
  Bps: 'Bps',  // bytes per second
  bps: 'bps',  // bits per second
  Mbits: 'Mbits',  // megabits per second
  pps: 'pps',  // packets per second
  ops: 'ops',  // operations per second
  iops: 'iops',
  s: 's',  // seconds, shown as ms, min, h, d as it grows
  ms: 'ms',
  hertz: 'hertz',
  celsius: 'celsius',
  watt: 'watt',
  kwatth: 'kwatth',
  joule: 'joule',
  rpm: 'rpm',
  cad: 'suffix: CAD',  // Grafana has no CAD currency unit: 12.3 CAD
  cadPerKwh: 'suffix: CAD/kWh',  // 0.2 CAD/kWh
}
