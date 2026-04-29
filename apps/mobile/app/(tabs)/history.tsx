import { useEffect, useState } from 'react';
import { View, Text, FlatList, RefreshControl, StyleSheet } from 'react-native';
import { supabase } from '../../lib/supabase';
import { WorkSession } from '@constructtrack/shared';
import { format } from 'date-fns';

export default function HistoryScreen() {
  const [sessions, setSessions] = useState<WorkSession[]>([]);
  const [refreshing, setRefreshing] = useState(false);

  useEffect(() => {
    loadSessions();
  }, []);

  async function loadSessions() {
    try {
      const { data: { user } } = await supabase.auth.getUser();
      if (!user) return;

      const { data } = await supabase
        .from('work_sessions')
        .select('*, sites(name)')
        .eq('worker_id', user.id)
        .not('end_time', 'is', null)
        .order('start_time', { ascending: false })
        .limit(50);

      if (data) setSessions(data as any);
    } catch (error) {
      console.error('Failed to load sessions:', error);
    }
  }

  async function onRefresh() {
    setRefreshing(true);
    await loadSessions();
    setRefreshing(false);
  }

  function formatDuration(seconds: number | null): string {
    if (!seconds) return 'N/A';
    const hours = Math.floor(seconds / 3600);
    const minutes = Math.floor((seconds % 3600) / 60);
    return `${hours}h ${minutes}m`;
  }

  function renderSession({ item }: { item: any }) {
    return (
      <View style={styles.sessionCard}>
        <Text style={styles.sessionSite}>{item.sites?.name || 'Unknown Site'}</Text>
        <Text style={styles.sessionDetail}>
          {format(new Date(item.start_time), 'MMM d, yyyy • h:mm a')}
        </Text>
        <Text style={styles.sessionDetail}>
          Duration: {formatDuration(item.duration_seconds)}
        </Text>
        {item.flags && item.flags.length > 0 && (
          <View style={styles.flagsRow}>
            {item.flags.map((flag: string) => (
              <View key={flag} style={styles.flag}>
                <Text style={styles.flagText}>{flag}</Text>
              </View>
            ))}
          </View>
        )}
      </View>
    );
  }

  return (
    <View style={styles.container}>
      <FlatList
        data={sessions}
        renderItem={renderSession}
        keyExtractor={(item) => item.id}
        contentContainerStyle={styles.listContent}
        refreshControl={<RefreshControl refreshing={refreshing} onRefresh={onRefresh} />}
        ListEmptyComponent={
          <View style={styles.empty}>
            <Text style={styles.emptyText}>No work history yet</Text>
          </View>
        }
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#F9FAFB',
  },
  listContent: {
    padding: 16,
  },
  sessionCard: {
    backgroundColor: '#fff',
    padding: 16,
    marginBottom: 12,
    borderRadius: 8,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 1 },
    shadowOpacity: 0.05,
    shadowRadius: 2,
    elevation: 1,
  },
  sessionSite: {
    fontWeight: 'bold',
    color: '#111827',
    fontSize: 16,
    marginBottom: 4,
  },
  sessionDetail: {
    color: '#4B5563',
    fontSize: 14,
  },
  flagsRow: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    marginTop: 8,
  },
  flag: {
    backgroundColor: '#FEF9C3',
    paddingHorizontal: 8,
    paddingVertical: 4,
    borderRadius: 4,
    marginRight: 8,
    marginBottom: 4,
  },
  flagText: {
    color: '#854D0E',
    fontSize: 12,
  },
  empty: {
    alignItems: 'center',
    justifyContent: 'center',
    paddingVertical: 48,
  },
  emptyText: {
    color: '#6B7280',
    fontSize: 16,
  },
});
