import { useState } from 'react';
import { View, Text, TextInput, TouchableOpacity, Alert, ActivityIndicator } from 'react-native';
import { supabase } from '../../lib/supabase';
import { useRouter } from 'expo-router';

export default function LoginScreen() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [loading, setLoading] = useState(false);
  const router = useRouter();

  async function handleLogin() {
    if (!email || !password) {
      Alert.alert('Error', 'Please enter email and password');
      return;
    }

    setLoading(true);

    try {
      const { data, error } = await supabase.auth.signInWithPassword({
        email: email.trim(),
        password: password,
      });

      if (error) {
        Alert.alert('Login Failed', error.message);
        return;
      }

      // Check if user is a worker (not admin)
      const { data: userData, error: userError } = await supabase
        .from('users')
        .select('role, active')
        .eq('id', data.user.id)
        .single();

      if (userError || !userData) {
        Alert.alert('Error', 'Failed to load user profile');
        await supabase.auth.signOut();
        return;
      }

      if (userData.role !== 'worker') {
        Alert.alert('Access Denied', 'This app is for workers only. Please use the admin dashboard.');
        await supabase.auth.signOut();
        return;
      }

      if (!userData.active) {
        Alert.alert('Account Inactive', 'Your account has been deactivated. Please contact your administrator.');
        await supabase.auth.signOut();
        return;
      }

      // Success - router will handle navigation via _layout
    } catch (err) {
      Alert.alert('Error', 'An unexpected error occurred');
      console.error(err);
    } finally {
      setLoading(false);
    }
  }

  return (
    <View className="flex-1 bg-white px-6 justify-center">
      <View className="mb-8">
        <Text className="text-3xl font-bold text-gray-900 mb-2">ConstructTrack</Text>
        <Text className="text-lg text-gray-600">Worker Login</Text>
      </View>

      <View className="mb-4">
        <Text className="text-sm font-medium text-gray-700 mb-2">Email</Text>
        <TextInput
          className="border border-gray-300 rounded-lg px-4 py-3 text-base"
          placeholder="you@example.com"
          value={email}
          onChangeText={setEmail}
          autoCapitalize="none"
          keyboardType="email-address"
          editable={!loading}
        />
      </View>

      <View className="mb-6">
        <Text className="text-sm font-medium text-gray-700 mb-2">Password</Text>
        <TextInput
          className="border border-gray-300 rounded-lg px-4 py-3 text-base"
          placeholder="••••••••"
          value={password}
          onChangeText={setPassword}
          secureTextEntry
          editable={!loading}
        />
      </View>

      <TouchableOpacity
        className={`bg-orange-500 rounded-lg py-4 items-center ${loading ? 'opacity-50' : ''}`}
        onPress={handleLogin}
        disabled={loading}
      >
        {loading ? (
          <ActivityIndicator color="white" />
        ) : (
          <Text className="text-white font-semibold text-lg">Sign In</Text>
        )}
      </TouchableOpacity>

      <View className="mt-8 p-4 bg-gray-50 rounded-lg">
        <Text className="text-xs font-medium text-gray-700 mb-2">Test Credentials:</Text>
        <Text className="text-xs text-gray-600">john.smith@constructtrack.com</Text>
        <Text className="text-xs text-gray-600">Password: Worker123!</Text>
      </View>
    </View>
  );
}
