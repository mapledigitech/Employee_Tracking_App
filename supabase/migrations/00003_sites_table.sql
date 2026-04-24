-- Job sites table with geofencing
CREATE TABLE sites (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  address TEXT NOT NULL,
  latitude FLOAT8 NOT NULL CHECK (latitude >= -90 AND latitude <= 90),
  longitude FLOAT8 NOT NULL CHECK (longitude >= -180 AND longitude <= 180),
  radius_meters INTEGER NOT NULL DEFAULT 100 CHECK (radius_meters > 0),
  active BOOLEAN NOT NULL DEFAULT true,
  created_by UUID NOT NULL REFERENCES users(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- PostGIS geography column for efficient spatial queries
-- GEOGRAPHY type uses real-world coordinates (lat/lng) and meters
ALTER TABLE sites ADD COLUMN geofence GEOGRAPHY(POINT, 4326);

-- Populate geofence from latitude/longitude
CREATE OR REPLACE FUNCTION update_site_geofence()
RETURNS TRIGGER AS $$
BEGIN
  NEW.geofence = ST_SetSRID(ST_MakePoint(NEW.longitude, NEW.latitude), 4326)::geography;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER sites_update_geofence
  BEFORE INSERT OR UPDATE OF latitude, longitude ON sites
  FOR EACH ROW
  EXECUTE FUNCTION update_site_geofence();

-- Trigger for updated_at
CREATE TRIGGER sites_updated_at
  BEFORE UPDATE ON sites
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- Indexes for performance
CREATE INDEX idx_sites_active ON sites(active);
CREATE INDEX idx_sites_created_by ON sites(created_by);
CREATE INDEX idx_sites_geofence ON sites USING GIST(geofence);

-- Comments
COMMENT ON TABLE sites IS 'Construction job sites with GPS geofences';
COMMENT ON COLUMN sites.radius_meters IS 'Geofence radius in meters (default: 100m)';
COMMENT ON COLUMN sites.geofence IS 'PostGIS geography point for spatial queries';
COMMENT ON COLUMN sites.active IS 'Inactive sites are hidden from workers but preserved in history';
