import { useEffect, useState } from 'react';
import { View, Text, FlatList, RefreshControl } from 'react-native';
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

      if (data) {
        setSessions(data as any);
      }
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
      <View className="bg-white p-4 mb-3 rounded-lg shadow-sm">
        <Text className="font-bold text-gray-900 text-base mb-1">{item.sites?.name || 'Unknown Site'}</Text>
        <Text className="text-gray-600 text-sm">
          {format(new Date(item.start_time), 'MMM d, yyyy • h:mm a')}
        </Text>
        <Text className="text-gray-600 text-sm">
          Duration: {formatDuration(item.duration_seconds)}
        </Text>
        {item.flags && item.flags.length > 0 && (
          <View className="mt-2 flex-row flex-wrap">
            {item.flags.map((flag: string) => (
              <View key={flag} className="bg-yellow-100 px-2 py-1 rounded mr-2 mb-1">
                <Text className="text-yellow-800 text-xs">{flag}</Text>
              </View>
            ))}
          </View>
        )}
      </View>
    );
  }

  return (
    <View className="flex-1 bg-gray-50">
      <FlatList
        data={sessions}
        renderItem={renderSession}
        keyExtractor={(item) => item.id}
        contentContainerStyle={{ padding: 16 }}
        refreshControl={<RefreshControl refreshing={refreshing} onRefresh={onRefresh} />}
        ListEmptyComponent={
          <View className="items-center justify-center py-12">
            <Text className="text-gray-500">No work history yet</Text>
          </View>
        }
      />
    </View>
  );
}
