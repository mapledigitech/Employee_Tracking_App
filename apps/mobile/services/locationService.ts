import * as Location from 'expo-location';
import * as TaskManager from 'expo-task-manager';
import { supabase } from '../lib/supabase';
import { LocationSource } from '@constructtrack/shared';

const BACKGROUND_LOCATION_TASK = 'background-location-task';
const LOCATION_PING_INTERVAL = 5 * 60 * 1000; // 5 minutes in milliseconds

// Background location task handler
TaskManager.defineTask(BACKGROUND_LOCATION_TASK, async ({ data, error }) => {
  if (error) {
    console.error('[LocationService] Background task error:', error);
    return;
  }

  if (data) {
    const { locations } = data as { locations: Location.LocationObject[] };

    for (const location of locations) {
      await uploadLocationPing(location, LocationSource.BACKGROUND);
    }
  }
});

/**
 * Upload a location ping to Supabase
 */
async function uploadLocationPing(
  location: Location.LocationObject,
  source: typeof LocationSource[keyof typeof LocationSource]
): Promise<void> {
  try {
    const { data: { user } } = await supabase.auth.getUser();

    if (!user) {
      console.error('[LocationService] No authenticated user');
      return;
    }

    // Get current active session if any
    const { data: activeSessions } = await supabase
      .from('work_sessions')
      .select('id')
      .eq('worker_id', user.id)
      .is('end_time', null)
      .limit(1);

    const sessionId = activeSessions?.[0]?.id || null;

    const { error } = await supabase.from('location_pings').insert({
      worker_id: user.id,
      session_id: sessionId,
      latitude: location.coords.latitude,
      longitude: location.coords.longitude,
      accuracy_m: location.coords.accuracy || 0,
      altitude_m: location.coords.altitude,
      speed_mps: location.coords.speed,
      recorded_at: new Date(location.timestamp).toISOString(),
      source,
    });

    if (error) {
      console.error('[LocationService] Failed to upload ping:', error);
    } else {
      console.log('[LocationService] Ping uploaded:', { source, sessionId });
    }
  } catch (err) {
    console.error('[LocationService] Upload error:', err);
  }
}

/**
 * Request location permissions
 */
export async function requestLocationPermissions(): Promise<boolean> {
  try {
    // Request foreground permission first
    const { status: foregroundStatus } = await Location.requestForegroundPermissionsAsync();

    if (foregroundStatus !== 'granted') {
      console.error('[LocationService] Foreground permission denied');
      return false;
    }

    // Request background permission
    const { status: backgroundStatus } = await Location.requestBackgroundPermissionsAsync();

    if (backgroundStatus !== 'granted') {
      console.error('[LocationService] Background permission denied');
      return false;
    }

    console.log('[LocationService] Location permissions granted');
    return true;
  } catch (error) {
    console.error('[LocationService] Permission request error:', error);
    return false;
  }
}

/**
 * Start background location tracking
 */
export async function startBackgroundLocationTracking(): Promise<boolean> {
  try {
    const hasPermissions = await requestLocationPermissions();

    if (!hasPermissions) {
      return false;
    }

    // Check if already running
    const isRegistered = await TaskManager.isTaskRegisteredAsync(BACKGROUND_LOCATION_TASK);

    if (isRegistered) {
      console.log('[LocationService] Background tracking already running');
      return true;
    }

    // Start background location updates
    await Location.startLocationUpdatesAsync(BACKGROUND_LOCATION_TASK, {
      accuracy: Location.Accuracy.Balanced,
      timeInterval: LOCATION_PING_INTERVAL,
      distanceInterval: 50, // Update every 50 meters
      foregroundService: {
        notificationTitle: 'ConstructTrack Active',
        notificationBody: 'Tracking your work location',
        notificationColor: '#FF6B35',
      },
      pausesUpdatesAutomatically: false,
      showsBackgroundLocationIndicator: true,
    });

    console.log('[LocationService] Background tracking started');
    return true;
  } catch (error) {
    console.error('[LocationService] Failed to start tracking:', error);
    return false;
  }
}

/**
 * Stop background location tracking
 */
export async function stopBackgroundLocationTracking(): Promise<void> {
  try {
    const isRegistered = await TaskManager.isTaskRegisteredAsync(BACKGROUND_LOCATION_TASK);

    if (isRegistered) {
      await Location.stopLocationUpdatesAsync(BACKGROUND_LOCATION_TASK);
      console.log('[LocationService] Background tracking stopped');
    }
  } catch (error) {
    console.error('[LocationService] Failed to stop tracking:', error);
  }
}

/**
 * Get current location (foreground)
 */
export async function getCurrentLocation(): Promise<Location.LocationObject | null> {
  try {
    const { status } = await Location.requestForegroundPermissionsAsync();

    if (status !== 'granted') {
      return null;
    }

    const location = await Location.getCurrentPositionAsync({
      accuracy: Location.Accuracy.High,
    });

    // Upload foreground ping
    await uploadLocationPing(location, LocationSource.FOREGROUND);

    return location;
  } catch (error) {
    console.error('[LocationService] Failed to get current location:', error);
    return null;
  }
}

/**
 * Check if location services are enabled
 */
export async function isLocationEnabled(): Promise<boolean> {
  try {
    return await Location.hasServicesEnabledAsync();
  } catch (error) {
    console.error('[LocationService] Failed to check location services:', error);
    return false;
  }
}
