// Scraparr retains gauges across failed scrapes; only show counts while the corresponding API answers.
local live(app, expr) = '(%s) and on () (max(scraparr_services_up{alias="%s"}) == 1)' % [expr, app];
local jobs = 'job="jellyfin", kind="Transcode"';
local finished(outcome) =
  '(round(sum(increase(tentacle_jobs_total{%s, outcome=~"%s"}[24h]))) or (0 * max(tentacle_broker_up{job="jellyfin"} == 1)))' % [jobs, outcome];
{
  sessions: live('jellyfin', 'max(jellyfin_sessions_total{alias="jellyfin"})'),
  playing: 'max(jellyfin_playback_playing{job="scraparr"})',
  transcoding: 'max(jellyfin_playback_transcoding{job="scraparr"})',
  movies: live('jellyfin', 'max(jellyfin_number_of_movies{alias="jellyfin"})'),
  series: live('jellyfin', 'max(jellyfin_number_of_series{alias="jellyfin"})'),
  episodes: live('sonarr', 'max(sonarr_episodes_total{alias="sonarr"})'),
  requests(status):: live('seerr', 'sum(jellyseerr_request_status{alias="seerr", status=~"%s"}) or (0 * max(jellyseerr_request_total{alias="seerr"}))' % status),
  open: self.requests('Pending|Processing|Partially'),
  queued(app):: live(app, 'max(%s_queue_count{alias="%s"})' % [app, app]),
  flags(app):: live(app, 'max(%s_queue_error{alias="%s"}) + max(%s_queue_warning{alias="%s"})' % [app, app, app, app]),

  // Tentacle's playback jobs include remuxes. They are not a count of video encodes.
  running: '(sum by (node) (tentacle_jobs_running{%s}) or 0 * max by (node) (tentacle_node_info{job="jellyfin"})) and on () (max(tentacle_broker_up{job="jellyfin"}) == 1)' % jobs,
  completed: finished('ok'),
  failures: finished('error|failed|lost'),
  // DCGM names only one tenant of a shared card. Match the physical worker instead.
  gpu(engine):: 'max by (hostname) (DCGM_FI_DEV_%s_UTIL_RATIO) and on (hostname) label_replace(tentacle_node_info{job="jellyfin", vendor="nvidia"}, "hostname", "$1", "host", "(.+)")' % engine,
}
