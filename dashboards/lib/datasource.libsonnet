// Datasource references, by the UIDs the Grafana datasources carry (clusters/homelab/monitoring/{grafana,loki,victoria-metrics}).
//
//   prometheus  {type: 'prometheus', uid: 'prometheus'}   kube-prometheus-stack's Prometheus
//   rollups     {type: 'prometheus', uid: 'rollups'}      VictoriaMetrics, the long-retention rollups
//   loki        {type: 'loki', uid: 'loki'}
//   grafana     {type: 'grafana', uid: '-- Grafana --'}   built-in annotations
//   ref(type, uid)                                        any other reference
{
  ref(type, uid):: { type: type, uid: uid },
  prometheus: self.ref('prometheus', 'prometheus'),
  rollups: self.ref('prometheus', 'rollups'),
  loki: self.ref('loki', 'loki'),
  grafana: self.ref('grafana', '-- Grafana --'),
}
