'use client';

import { useState } from 'react';
import { useRouter, useSearchParams } from 'next/navigation';
import { createClient } from '@/lib/supabase/client';

export default function LoginPage() {
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');
  const router = useRouter();
  const searchParams = useSearchParams();

  const supabase = createClient();

  async function handleLogin(e: React.FormEvent) {
    e.preventDefault();
    setError('');
    setLoading(true);

    try {
      const { data, error: signInError } = await supabase.auth.signInWithPassword({
        email,
        password,
      });

      if (signInError) {
        setError(signInError.message);
        setLoading(false);
        return;
      }

      // Verify admin role
      const { data: userData, error: userError } = await supabase
        .from('users')
        .select('role, active')
        .eq('id', data.user.id)
        .single();

      if (userError || !userData) {
        setError('Failed to verify user permissions');
        await supabase.auth.signOut();
        setLoading(false);
        return;
      }

      if (userData.role !== 'admin') {
        setError('Access denied. Admin access required.');
        await supabase.auth.signOut();
        setLoading(false);
        return;
      }

      if (!userData.active) {
        setError('Your account has been deactivated.');
        await supabase.auth.signOut();
        setLoading(false);
        return;
      }

      // Success
      router.push('/');
      router.refresh();
    } catch (err) {
      setError('An unexpected error occurred');
      console.error(err);
      setLoading(false);
    }
  }

  return (
    <div className="min-h-screen bg-gray-100 flex items-center justify-center px-4">
      <div className="max-w-md w-full bg-white rounded-lg shadow-lg p-8">
        <div className="mb-8">
          <h1 className="text-3xl font-bold text-gray-900 mb-2">ConstructTrack</h1>
          <p className="text-gray-600">Admin Dashboard</p>
        </div>

        {(error || searchParams.get('error')) && (
          <div className="mb-4 p-3 bg-red-50 border border-red-200 rounded-md">
            <p className="text-sm text-red-800">
              {error || (searchParams.get('error') === 'unauthorized' ? 'Unauthorized access. Admin role required.' : 'An error occurred.')}
            </p>
          </div>
        )}

        <form onSubmit={handleLogin}>
          <div className="mb-4">
            <label htmlFor="email" className="block text-sm font-medium text-gray-700 mb-2">
              Email
            </label>
            <input
              id="email"
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-orange-500 focus:border-transparent"
              required
              disabled={loading}
            />
          </div>

          <div className="mb-6">
            <label htmlFor="password" className="block text-sm font-medium text-gray-700 mb-2">
              Password
            </label>
            <input
              id="password"
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-orange-500 focus:border-transparent"
              required
              disabled={loading}
            />
          </div>

          <button
            type="submit"
            disabled={loading}
            className="w-full bg-orange-500 hover:bg-orange-600 text-white font-semibold py-2 px-4 rounded-md transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
          >
            {loading ? 'Signing In...' : 'Sign In'}
          </button>
        </form>

        <div className="mt-6 p-4 bg-gray-50 rounded-md">
          <p className="text-xs font-medium text-gray-700 mb-1">Test Credentials:</p>
          <p className="text-xs text-gray-600">admin@constructtrack.com</p>
          <p className="text-xs text-gray-600">Password: Admin123!</p>
        </div>
      </div>
    </div>
  );
}
