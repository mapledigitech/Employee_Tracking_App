import * as Location from 'expo-location';
import { supabase } from '../lib/supabase';
import { GeofenceEventType, SessionStatus, Site } from '@constructtrack/shared';

/**
 * Calculate distance between two coordinates using Haversine formula
 * Returns distance in meters
 */
function calculateDistance(
  lat1: number,
  lng1: number,
  lat2: number,
  lng2: number
): number {
  const R = 6371e3; // Earth's radius in meters
  const φ1 = (lat1 * Math.PI) / 180;
  const φ2 = (lat2 * Math.PI) / 180;
  const Δφ = ((lat2 - lat1) * Math.PI) / 180;
  const Δλ = ((lng2 - lng1) * Math.PI) / 180;

  const a =
    Math.sin(Δφ / 2) * Math.sin(Δφ / 2) +
    Math.cos(φ1) * Math.cos(φ2) * Math.sin(Δλ / 2) * Math.sin(Δλ / 2);

  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));

  return R * c; // Distance in meters
}

/**
 * Check if a location is inside a geofence
 */
function isInsideGeofence(
  latitude: number,
  longitude: number,
  site: Site
): boolean {
  const distance = calculateDistance(latitude, longitude, site.latitude, site.longitude);
  return distance <= site.radius_meters;
}

/**
 * Create a geofence event
 */
async function createGeofenceEvent(
  siteId: string,
  eventType: typeof GeofenceEventType[keyof typeof GeofenceEventType],
  location: Location.LocationObject,
  sessionId: string | null = null
): Promise<void> {
  try {
    const { data: { user } } = await supabase.auth.getUser();

    if (!user) {
      console.error('[GeofenceService] No authenticated user');
      return;
    }

    const { error } = await supabase.from('geofence_events').insert({
      worker_id: user.id,
      site_id: siteId,
      event_type: eventType,
      triggered_at: new Date(location.timestamp).toISOString(),
      lat: location.coords.latitude,
      lng: location.coords.longitude,
      accuracy_m: location.coords.accuracy || 0,
      session_id: sessionId,
    });

    if (error) {
      console.error('[GeofenceService] Failed to create event:', error);
    } else {
      console.log('[GeofenceService] Event created:', { eventType, siteId });
    }
  } catch (err) {
    console.error('[GeofenceService] Event creation error:', err);
  }
}

/**
 * Start a work session when entering a geofence
 */
async function startWorkSession(
  site: Site,
  location: Location.LocationObject
): Promise<string | null> {
  try {
    const { data: { user } } = await supabase.auth.getUser();

    if (!user) {
      console.error('[GeofenceService] No authenticated user');
      return null;
    }

    // Check if there's already an active session
    const { data: activeSessions } = await supabase
      .from('work_sessions')
      .select('id')
      .eq('worker_id', user.id)
      .is('end_time', null)
      .limit(1);

    if (activeSessions && activeSessions.length > 0) {
      console.log('[GeofenceService] Active session already exists');
      return activeSessions[0].id;
    }

    // Create new session
    const { data, error } = await supabase
      .from('work_sessions')
      .insert({
        worker_id: user.id,
        site_id: site.id,
        start_time: new Date(location.timestamp).toISOString(),
        start_lat: location.coords.latitude,
        start_lng: location.coords.longitude,
        start_accuracy_m: location.coords.accuracy || 0,
        status: SessionStatus.ACTIVE,
      })
      .select('id')
      .single();

    if (error) {
      console.error('[GeofenceService] Failed to start session:', error);
      return null;
    }

    console.log('[GeofenceService] Session started:', data.id);

    // Create enter event
    await createGeofenceEvent(site.id, GeofenceEventType.ENTER, location, data.id);

    return data.id;
  } catch (err) {
    console.error('[GeofenceService] Session start error:', err);
    return null;
  }
}

/**
 * End a work session when exiting a geofence
 */
async function endWorkSession(
  sessionId: string,
  location: Location.LocationObject
): Promise<void> {
  try {
    const { error } = await supabase
      .from('work_sessions')
      .update({
        end_time: new Date(location.timestamp).toISOString(),
        end_lat: location.coords.latitude,
        end_lng: location.coords.longitude,
        end_accuracy_m: location.coords.accuracy || 0,
        status: SessionStatus.COMPLETED,
      })
      .eq('id', sessionId);

    if (error) {
      console.error('[GeofenceService] Failed to end session:', error);
    } else {
      console.log('[GeofenceService] Session ended:', sessionId);
    }
  } catch (err) {
    console.error('[GeofenceService] Session end error:', err);
  }
}

/**
 * Process geofence logic for current location
 */
export async function processGeofenceLogic(
  location: Location.LocationObject
): Promise<void> {
  try {
    const { data: { user } } = await supabase.auth.getUser();

    if (!user) {
      return;
    }

    // Get all active sites
    const { data: sites, error: sitesError } = await supabase
      .from('sites')
      .select('*')
      .eq('active', true);

    if (sitesError || !sites) {
      console.error('[GeofenceService] Failed to fetch sites:', sitesError);
      return;
    }

    // Get current active session if any
    const { data: activeSessions } = await supabase
      .from('work_sessions')
      .select('id, site_id')
      .eq('worker_id', user.id)
      .is('end_time', null)
      .limit(1);

    const activeSession = activeSessions?.[0] || null;

    // Check which sites the worker is currently inside
    const sitesInsideGeofence = sites.filter((site) =>
      isInsideGeofence(location.coords.latitude, location.coords.longitude, site)
    );

    if (sitesInsideGeofence.length > 0) {
      // Worker is inside at least one geofence
      const currentSite = sitesInsideGeofence[0]; // Take the first one if multiple

      if (!activeSession) {
        // No active session - start one
        console.log('[GeofenceService] Entering geofence - starting session');
        await startWorkSession(currentSite, location);
      } else if (activeSession.site_id !== currentSite.id) {
        // Active session but at different site - end old, start new
        console.log('[GeofenceService] Switched sites - ending old session, starting new');
        await endWorkSession(activeSession.id, location);
        await createGeofenceEvent(
          activeSession.site_id,
          GeofenceEventType.EXIT,
          location,
          activeSession.id
        );
        await startWorkSession(currentSite, location);
      }
      // else: Already at correct site, do nothing
    } else {
      // Worker is outside all geofences
      if (activeSession) {
        // Had an active session - end it
        console.log('[GeofenceService] Exiting geofence - ending session');
        await createGeofenceEvent(
          activeSession.site_id,
          GeofenceEventType.EXIT,
          location,
          activeSession.id
        );
        await endWorkSession(activeSession.id, location);
      }
      // else: No active session, do nothing
    }
  } catch (error) {
    console.error('[GeofenceService] Geofence processing error:', error);
  }
}

/**
 * Start geofence monitoring (should be called after location tracking starts)
 */
export async function startGeofenceMonitoring(): Promise<void> {
  console.log('[GeofenceService] Monitoring started (using location pings)');
  // Note: Geofence logic is processed on each location update via processGeofenceLogic
  // This function is kept for future enhancements (e.g., native geofencing APIs)
}

/**
 * Stop geofence monitoring
 */
export async function stopGeofenceMonitoring(): Promise<void> {
  console.log('[GeofenceService] Monitoring stopped');
  // Placeholder for future native geofencing cleanup
}
