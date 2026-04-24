-- Geofence events - entry/exit/dwell events for job sites
CREATE TABLE geofence_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  worker_id UUID NOT NULL REFERENCES users(id),
  site_id UUID NOT NULL REFERENCES sites(id),
  event_type geofence_event_type NOT NULL,
  triggered_at TIMESTAMPTZ NOT NULL,
  lat FLOAT8 NOT NULL CHECK (lat >= -90 AND lat <= 90),
  lng FLOAT8 NOT NULL CHECK (lng >= -180 AND lng <= 180),
  accuracy_m FLOAT4 NOT NULL CHECK (accuracy_m > 0),
  session_id UUID REFERENCES work_sessions(id) ON DELETE SET NULL
);

-- Indexes for querying event history
CREATE INDEX idx_geofence_events_worker_id ON geofence_events(worker_id);
CREATE INDEX idx_geofence_events_site_id ON geofence_events(site_id);
CREATE INDEX idx_geofence_events_triggered_at ON geofence_events(triggered_at DESC);
CREATE INDEX idx_geofence_events_session_id ON geofence_events(session_id);
CREATE INDEX idx_geofence_events_event_type ON geofence_events(event_type);

-- Composite index for worker event timeline
CREATE INDEX idx_geofence_events_worker_timeline ON geofence_events(worker_id, triggered_at DESC);

-- Composite index for site activity
CREATE INDEX idx_geofence_events_site_timeline ON geofence_events(site_id, triggered_at DESC);

-- Comments
COMMENT ON TABLE geofence_events IS 'Geofence boundary crossing events (enter/exit/dwell)';
COMMENT ON COLUMN geofence_events.event_type IS 'enter: crossed into geofence, exit: crossed out, dwell_confirmed: stayed inside long enough';
COMMENT ON COLUMN geofence_events.session_id IS 'Associated work session (linked when enter event creates session)';
COMMENT ON COLUMN geofence_events.accuracy_m IS 'GPS accuracy when event was triggered';
