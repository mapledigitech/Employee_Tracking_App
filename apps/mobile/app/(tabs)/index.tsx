import { useEffect, useState } from 'react';
import { View, Text, TouchableOpacity, Alert, ScrollView, RefreshControl, StyleSheet } from 'react-native';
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

    const subscription = supabase
      .channel('active_session_changes')
      .on('postgres_changes', { event: '*', schema: 'public', table: 'work_sessions' }, () => {
        loadActiveSession();
      })
      .subscribe();

    return () => { subscription.unsubscribe(); };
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
      const location = await Location.getCurrentPositionAsync({ accuracy: Location.Accuracy.High });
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
    return hours > 0 ? `${hours}h ${minutes}m` : `${minutes}m`;
  }

  return (
    <ScrollView
      style={styles.scroll}
      refreshControl={<RefreshControl refreshing={refreshing} onRefresh={onRefresh} />}
    >
      <View style={styles.content}>
        {activeSession ? (
          <View style={styles.activeCard}>
            <View style={styles.activeCardHeader}>
              <Text style={styles.activeCardTitle}>Active Session</Text>
              <View style={styles.badge}>
                <Text style={styles.badgeText}>CLOCKED IN</Text>
              </View>
            </View>
            <Text style={styles.siteName}>{siteName}</Text>
            <Text style={styles.activeCardDetail}>
              Started: {format(new Date(activeSession.start_time), 'h:mm a')}
            </Text>
            <Text style={styles.activeCardDetail}>
              Duration: {formatDuration(activeSession.start_time)}
            </Text>
          </View>
        ) : (
          <View style={styles.inactiveCard}>
            <Text style={styles.inactiveCardTitle}>No Active Session</Text>
            <Text style={styles.inactiveCardSubtitle}>Enter a job site to start tracking</Text>
          </View>
        )}

        <View style={styles.card}>
          <Text style={styles.cardTitle}>Location Tracking</Text>
          <View style={styles.statusRow}>
            <Text style={styles.statusLabel}>Status:</Text>
            <Text style={[styles.statusValue, tracking ? styles.statusActive : styles.statusStopped]}>
              {tracking ? 'Active' : 'Stopped'}
            </Text>
          </View>
          {tracking ? (
            <TouchableOpacity style={styles.stopButton} onPress={handleStopTracking}>
              <Text style={styles.buttonText}>Stop Tracking</Text>
            </TouchableOpacity>
          ) : (
            <TouchableOpacity style={styles.startButton} onPress={handleStartTracking}>
              <Text style={styles.buttonText}>Start Tracking</Text>
            </TouchableOpacity>
          )}
          <Text style={styles.trackingHint}>
            Tracking runs in the background and automatically clocks you in/out when you enter or leave job sites.
          </Text>
        </View>

        <View style={styles.card}>
          <Text style={styles.cardTitle}>How It Works</Text>
          <Text style={styles.howItWorksItem}>• Enable location tracking above</Text>
          <Text style={styles.howItWorksItem}>• Arrive at a job site (within geofence)</Text>
          <Text style={styles.howItWorksItem}>• Session automatically starts</Text>
          <Text style={styles.howItWorksItem}>• Leave the site when done</Text>
          <Text style={styles.howItWorksItem}>• Session automatically ends</Text>
        </View>
      </View>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  scroll: {
    flex: 1,
    backgroundColor: '#F9FAFB',
  },
  content: {
    padding: 24,
  },
  activeCard: {
    backgroundColor: '#F0FDF4',
    borderWidth: 2,
    borderColor: '#22C55E',
    borderRadius: 8,
    padding: 16,
    marginBottom: 24,
  },
  activeCardHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 8,
  },
  activeCardTitle: {
    fontSize: 18,
    fontWeight: 'bold',
    color: '#14532D',
  },
  badge: {
    backgroundColor: '#22C55E',
    paddingHorizontal: 12,
    paddingVertical: 4,
    borderRadius: 999,
  },
  badgeText: {
    color: '#fff',
    fontSize: 12,
    fontWeight: '600',
  },
  siteName: {
    color: '#166534',
    fontWeight: '600',
    fontSize: 16,
    marginBottom: 4,
  },
  activeCardDetail: {
    color: '#15803D',
    fontSize: 14,
  },
  inactiveCard: {
    backgroundColor: '#F3F4F6',
    borderWidth: 2,
    borderColor: '#D1D5DB',
    borderRadius: 8,
    padding: 16,
    marginBottom: 24,
    alignItems: 'center',
  },
  inactiveCardTitle: {
    color: '#4B5563',
    fontWeight: '600',
    fontSize: 16,
  },
  inactiveCardSubtitle: {
    color: '#6B7280',
    fontSize: 14,
    marginTop: 4,
  },
  card: {
    backgroundColor: '#fff',
    borderRadius: 8,
    padding: 16,
    marginBottom: 16,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 1 },
    shadowOpacity: 0.05,
    shadowRadius: 2,
    elevation: 1,
  },
  cardTitle: {
    fontSize: 18,
    fontWeight: 'bold',
    color: '#111827',
    marginBottom: 16,
  },
  statusRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: 16,
  },
  statusLabel: {
    color: '#374151',
    fontSize: 16,
  },
  statusValue: {
    fontWeight: '600',
    fontSize: 16,
  },
  statusActive: {
    color: '#16A34A',
  },
  statusStopped: {
    color: '#6B7280',
  },
  startButton: {
    backgroundColor: '#F97316',
    borderRadius: 8,
    paddingVertical: 12,
    alignItems: 'center',
  },
  stopButton: {
    backgroundColor: '#EF4444',
    borderRadius: 8,
    paddingVertical: 12,
    alignItems: 'center',
  },
  buttonText: {
    color: '#fff',
    fontWeight: '600',
    fontSize: 16,
  },
  trackingHint: {
    fontSize: 12,
    color: '#6B7280',
    marginTop: 12,
    textAlign: 'center',
  },
  howItWorksItem: {
    color: '#374151',
    fontSize: 14,
    marginBottom: 8,
  },
});
