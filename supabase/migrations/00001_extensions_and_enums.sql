-- Enable PostGIS extension for geospatial queries
CREATE EXTENSION IF NOT EXISTS postgis;

-- Create custom enum types
CREATE TYPE user_role AS ENUM ('admin', 'worker');
CREATE TYPE device_platform AS ENUM ('ios', 'android');
CREATE TYPE session_status AS ENUM ('active', 'completed', 'auto_closed', 'admin_edited');
CREATE TYPE location_source AS ENUM ('foreground', 'background', 'significant_change');
CREATE TYPE geofence_event_type AS ENUM ('enter', 'exit', 'dwell_confirmed');

-- Comment documentation
COMMENT ON TYPE user_role IS 'User roles: admin (full access) or worker (restricted access)';
COMMENT ON TYPE device_platform IS 'Mobile device platform for push notifications';
COMMENT ON TYPE session_status IS 'Work session lifecycle status';
COMMENT ON TYPE location_source IS 'Source of location data collection';
COMMENT ON TYPE geofence_event_type IS 'Type of geofence boundary crossing event';
