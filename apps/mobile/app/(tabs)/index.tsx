import { useEffect, useState } from 'react';
import { View, Text, TouchableOpacity, Alert, ScrollView, RefreshControl } from 'react-native';
import { supabase } from '../../lib/supabase';
import { startBackgroundLocationTracking, stopBackgroundLocationTracking } from '../../services/locationService';
import { processGeofenceLogic } from '../../services/geofenceService';
import { WorkSession } from '@constructtrack/shared';
import { format } from 'date-fns';
import * as Location from 'expo-location';

export default function DashboardScreen() {
  const [activeSession, setActiveSession] = useState<WorkSession | null>(null);
  const [siteName, setSiteName] = useState<string>('');
  const [tracking, setTracking] = useState(false);
  const [refreshing, setRefreshing] = useState(false);

  useEffect(() => {
    loadActiveSession();

    // Subscribe to session changes
    const subscription = supabase
      .channel('active_session_changes')
      .on(
        'postgres_changes',
        {
          event: '*',
          schema: 'public',
          table: 'work_sessions',
        },
        () => {
          loadActiveSession();
        }
      )
      .subscribe();

    return () => {
      subscription.unsubscribe();
    };
  }, []);

  async function loadActiveSession() {
    try {
      const { data: { user } } = await supabase.auth.getUser();

      if (!user) return;

      const { data: sessions } = await supabase
        .from('work_sessions')
        .select('*, sites(name)')
        .eq('worker_id', user.id)
        .is('end_time', null)
        .limit(1);

      if (sessions && sessions.length > 0) {
        setActiveSession(sessions[0]);
        setSiteName((sessions[0] as any).sites?.name || 'Unknown Site');
      } else {
        setActiveSession(null);
        setSiteName('');
      }
    } catch (error) {
      console.error('Failed to load active session:', error);
    }
  }

  async function handleStartTracking() {
    const started = await startBackgroundLocationTracking();

    if (started) {
      setTracking(true);
      Alert.alert('Tracking Started', 'Your location is now being tracked automatically.');

      // Check current location for geofence
      const location = await Location.getCurrentPositionAsync({
        accuracy: Location.Accuracy.High,
      });

      await processGeofenceLogic(location);
    } else {
      Alert.alert('Permission Denied', 'Location permissions are required for automatic tracking.');
    }
  }

  async function handleStopTracking() {
    await stopBackgroundLocationTracking();
    setTracking(false);
    Alert.alert('Tracking Stopped', 'Location tracking has been stopped.');
  }

  async function onRefresh() {
    setRefreshing(true);
    await loadActiveSession();
    setRefreshing(false);
  }

  function formatDuration(startTime: string): string {
    const start = new Date(startTime);
    const now = new Date();
    const diffMs = now.getTime() - start.getTime();
    const hours = Math.floor(diffMs / 3600000);
    const minutes = Math.floor((diffMs % 3600000) / 60000);

    if (hours > 0) {
      return `${hours}h ${minutes}m`;
    }
    return `${minutes}m`;
  }

  return (
    <ScrollView
      className="flex-1 bg-gray-50"
      refreshControl={<RefreshControl refreshing={refreshing} onRefresh={onRefresh} />}
    >
      <View className="p-6">
        {/* Active Session Card */}
        {activeSession ? (
          <View className="bg-green-50 border-2 border-green-500 rounded-lg p-4 mb-6">
            <View className="flex-row items-center justify-between mb-2">
              <Text className="text-lg font-bold text-green-900">Active Session</Text>
              <View className="bg-green-500 px-3 py-1 rounded-full">
                <Text className="text-white text-xs font-semibold">CLOCKED IN</Text>
              </View>
            </View>

            <Text className="text-green-800 font-semibold text-base mb-1">{siteName}</Text>
            <Text className="text-green-700 text-sm">
              Started: {format(new Date(activeSession.start_time), 'h:mm a')}
            </Text>
            <Text className="text-green-700 text-sm">
              Duration: {formatDuration(activeSession.start_time)}
            </Text>
          </View>
        ) : (
          <View className="bg-gray-100 border-2 border-gray-300 rounded-lg p-4 mb-6">
            <Text className="text-gray-600 font-semibold text-center">No Active Session</Text>
            <Text className="text-gray-500 text-sm text-center mt-1">
              Enter a job site to start tracking
            </Text>
          </View>
        )}

        {/* Tracking Status */}
        <View className="bg-white rounded-lg p-4 mb-4 shadow-sm">
          <Text className="text-lg font-bold text-gray-900 mb-4">Location Tracking</Text>

          <View className="flex-row items-center justify-between mb-4">
            <Text className="text-gray-700">Status:</Text>
            <Text className={`font-semibold ${tracking ? 'text-green-600' : 'text-gray-500'}`}>
              {tracking ? 'Active' : 'Stopped'}
            </Text>
          </View>

          {tracking ? (
            <TouchableOpacity
              className="bg-red-500 rounded-lg py-3 items-center"
              onPress={handleStopTracking}
            >
              <Text className="text-white font-semibold">Stop Tracking</Text>
            </TouchableOpacity>
          ) : (
            <TouchableOpacity
              className="bg-orange-500 rounded-lg py-3 items-center"
              onPress={handleStartTracking}
            >
              <Text className="text-white font-semibold">Start Tracking</Text>
            </TouchableOpacity>
          )}

          <Text className="text-xs text-gray-500 mt-3 text-center">
            Tracking runs in the background and automatically clocks you in/out when you enter or leave job sites.
          </Text>
        </View>

        {/* How It Works */}
        <View className="bg-white rounded-lg p-4 shadow-sm">
          <Text className="text-lg font-bold text-gray-900 mb-3">How It Works</Text>
          <View className="space-y-2">
            <Text className="text-gray-700 text-sm">• Enable location tracking above</Text>
            <Text className="text-gray-700 text-sm">• Arrive at a job site (within geofence)</Text>
            <Text className="text-gray-700 text-sm">• Session automatically starts</Text>
            <Text className="text-gray-700 text-sm">• Leave the site when done</Text>
            <Text className="text-gray-700 text-sm">• Session automatically ends</Text>
          </View>
        </View>
      </View>
    </ScrollView>
  );
}
