import { useEffect, useState } from 'react';
import { View, Text, TouchableOpacity, Alert } from 'react-native';
import { supabase } from '../../lib/supabase';
import { useRouter } from 'expo-router';
import { User } from '@constructtrack/shared';

export default function ProfileScreen() {
  const [user, setUser] = useState<User | null>(null);
  const router = useRouter();

  useEffect(() => {
    loadUser();
  }, []);

  async function loadUser() {
    try {
      const { data: { user: authUser } } = await supabase.auth.getUser();
      if (!authUser) return;

      const { data } = await supabase
        .from('users')
        .select('*')
        .eq('id', authUser.id)
        .single();

      if (data) {
        setUser(data);
      }
    } catch (error) {
      console.error('Failed to load user:', error);
    }
  }

  async function handleSignOut() {
    Alert.alert(
      'Sign Out',
      'Are you sure you want to sign out?',
      [
        { text: 'Cancel', style: 'cancel' },
        {
          text: 'Sign Out',
          style: 'destructive',
          onPress: async () => {
            await supabase.auth.signOut();
            router.replace('/login');
          },
        },
      ]
    );
  }

  return (
    <View className="flex-1 bg-gray-50 p-6">
      <View className="bg-white rounded-lg p-6 mb-4 shadow-sm">
        <Text className="text-2xl font-bold text-gray-900 mb-4">{user?.full_name}</Text>

        <View className="mb-3">
          <Text className="text-sm text-gray-500">Email</Text>
          <Text className="text-base text-gray-900">{user?.email}</Text>
        </View>

        {user?.phone && (
          <View className="mb-3">
            <Text className="text-sm text-gray-500">Phone</Text>
            <Text className="text-base text-gray-900">{user.phone}</Text>
          </View>
        )}

        <View className="mb-3">
          <Text className="text-sm text-gray-500">Role</Text>
          <Text className="text-base text-gray-900 capitalize">{user?.role}</Text>
        </View>

        <View>
          <Text className="text-sm text-gray-500">Status</Text>
          <Text className={`text-base font-semibold ${user?.active ? 'text-green-600' : 'text-red-600'}`}>
            {user?.active ? 'Active' : 'Inactive'}
          </Text>
        </View>
      </View>

      <TouchableOpacity
        className="bg-red-500 rounded-lg py-4 items-center"
        onPress={handleSignOut}
      >
        <Text className="text-white font-semibold text-base">Sign Out</Text>
      </TouchableOpacity>
    </View>
  );
}
