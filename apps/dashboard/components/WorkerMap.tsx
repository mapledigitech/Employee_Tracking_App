'use client';

import { useEffect, useRef, useState } from 'react';
import mapboxgl from 'mapbox-gl';
import 'mapbox-gl/dist/mapbox-gl.css';
import { createClient } from '@/lib/supabase/client';
import { Site, WorkSession, User } from '@constructtrack/shared';

mapboxgl.accessToken = process.env.NEXT_PUBLIC_MAPBOX_ACCESS_TOKEN || '';

interface WorkerLocation {
  workerId: string;
  workerName: string;
  latitude: number;
  longitude: number;
  accuracy: number;
  sessionId: string | null;
  siteName: string | null;
  lastUpdate: string;
}

export default function WorkerMap() {
  const mapContainer = useRef<HTMLDivElement>(null);
  const map = useRef<mapboxgl.Map | null>(null);
  const [sites, setSites] = useState<Site[]>([]);
  const [workerLocations, setWorkerLocations] = useState<WorkerLocation[]>([]);
  const [activeSessions, setActiveSessions] = useState<number>(0);
  const markersRef = useRef<mapboxgl.Marker[]>([]);
  const supabase = createClient();

  // Initialize map
  useEffect(() => {
    if (!mapContainer.current || map.current) return;

    map.current = new mapboxgl.Map({
      container: mapContainer.current,
      style: 'mapbox://styles/mapbox/streets-v12',
      center: [-114.0719, 51.0447], // Calgary, AB (default center)
      zoom: 11,
    });

    map.current.addControl(new mapboxgl.NavigationControl(), 'top-right');

    return () => {
      map.current?.remove();
    };
  }, []);

  // Load sites and draw geofences
  useEffect(() => {
    loadSites();

    const channel = supabase
      .channel('sites_changes')
      .on(
        'postgres_changes',
        {
          event: '*',
          schema: 'public',
          table: 'sites',
        },
        () => {
          loadSites();
        }
      )
      .subscribe();

    return () => {
      channel.unsubscribe();
    };
  }, []);

  // Load worker locations and active sessions
  useEffect(() => {
    loadWorkerLocations();

    // Poll for updates every 30 seconds
    const interval = setInterval(loadWorkerLocations, 30000);

    // Subscribe to session changes
    const channel = supabase
      .channel('work_sessions_changes')
      .on(
        'postgres_changes',
        {
          event: '*',
          schema: 'public',
          table: 'work_sessions',
        },
        () => {
          loadWorkerLocations();
        }
      )
      .subscribe();

    return () => {
      clearInterval(interval);
      channel.unsubscribe();
    };
  }, []);

  // Draw sites on map
  useEffect(() => {
    if (!map.current || !map.current.isStyleLoaded() || sites.length === 0) return;

    // Remove existing site layers
    if (map.current.getSource('sites')) {
      if (map.current.getLayer('sites-fill')) map.current.removeLayer('sites-fill');
      if (map.current.getLayer('sites-outline')) map.current.removeLayer('sites-outline');
      map.current.removeSource('sites');
    }

    // Add sites as GeoJSON
    const geojson: GeoJSON.FeatureCollection = {
      type: 'FeatureCollection',
      features: sites.map((site) => ({
        type: 'Feature',
        geometry: {
          type: 'Point',
          coordinates: [site.longitude, site.latitude],
        },
        properties: {
          name: site.name,
          radius: site.radius_meters,
          active: site.active,
        },
      })),
    };

    map.current.addSource('sites', {
      type: 'geojson',
      data: geojson,
    });

    // Draw circles for geofences
    map.current.addLayer({
      id: 'sites-fill',
      type: 'circle',
      source: 'sites',
      paint: {
        'circle-radius': {
          stops: [
            [0, 0],
            [20, ['/', ['get', 'radius'], 2]],
          ],
          base: 2,
        },
        'circle-color': '#FF6B35',
        'circle-opacity': 0.15,
      },
    });

    map.current.addLayer({
      id: 'sites-outline',
      type: 'circle',
      source: 'sites',
      paint: {
        'circle-radius': {
          stops: [
            [0, 0],
            [20, ['/', ['get', 'radius'], 2]],
          ],
          base: 2,
        },
        'circle-color': '#FF6B35',
        'circle-opacity': 0.5,
        'circle-stroke-width': 2,
        'circle-stroke-color': '#FF6B35',
      },
    });

    // Add click handlers for sites
    map.current.on('click', 'sites-fill', (e) => {
      if (!e.features || e.features.length === 0) return;
      const feature = e.features[0];

      new mapboxgl.Popup()
        .setLngLat(e.lngLat)
        .setHTML(`
          <div class="p-2">
            <h3 class="font-bold text-gray-900">${feature.properties?.name}</h3>
            <p class="text-sm text-gray-600">Radius: ${feature.properties?.radius}m</p>
            <p class="text-sm ${feature.properties?.active ? 'text-green-600' : 'text-gray-400'}">
              ${feature.properties?.active ? 'Active' : 'Inactive'}
            </p>
          </div>
        `)
        .addTo(map.current!);
    });

    map.current.on('mouseenter', 'sites-fill', () => {
      if (map.current) {
        map.current.getCanvas().style.cursor = 'pointer';
      }
    });

    map.current.on('mouseleave', 'sites-fill', () => {
      if (map.current) {
        map.current.getCanvas().style.cursor = '';
      }
    });
  }, [sites]);

  // Draw worker markers
  useEffect(() => {
    if (!map.current) return;

    // Remove existing markers
    markersRef.current.forEach((marker) => marker.remove());
    markersRef.current = [];

    // Add new markers
    workerLocations.forEach((location) => {
      const el = document.createElement('div');
      el.className = 'worker-marker';
      el.style.width = '32px';
      el.style.height = '32px';
      el.style.borderRadius = '50%';
      el.style.backgroundColor = location.sessionId ? '#10B981' : '#6B7280';
      el.style.border = '3px solid white';
      el.style.boxShadow = '0 2px 4px rgba(0,0,0,0.3)';
      el.style.cursor = 'pointer';

      const marker = new mapboxgl.Marker(el)
        .setLngLat([location.longitude, location.latitude])
        .setPopup(
          new mapboxgl.Popup({ offset: 25 }).setHTML(`
            <div class="p-2">
              <h3 class="font-bold text-gray-900">${location.workerName}</h3>
              ${location.siteName ? `<p class="text-sm text-gray-600">Site: ${location.siteName}</p>` : ''}
              <p class="text-sm ${location.sessionId ? 'text-green-600' : 'text-gray-500'}">
                ${location.sessionId ? 'Active Session' : 'No Active Session'}
              </p>
              <p class="text-xs text-gray-400 mt-1">
                Last update: ${new Date(location.lastUpdate).toLocaleTimeString()}
              </p>
            </div>
          `)
        )
        .addTo(map.current!);

      markersRef.current.push(marker);
    });
  }, [workerLocations]);

  async function loadSites() {
    try {
      const { data, error } = await supabase
        .from('sites')
        .select('*')
        .eq('active', true);

      if (error) throw error;

      setSites(data || []);
    } catch (error) {
      console.error('Failed to load sites:', error);
    }
  }

  async function loadWorkerLocations() {
    try {
      // Get all active work sessions with latest location ping
      const { data: sessions, error: sessionsError } = await supabase
        .from('work_sessions')
        .select(`
          id,
          worker_id,
          site_id,
          start_time,
          users!worker_id (full_name),
          sites (name)
        `)
        .is('end_time', null);

      if (sessionsError) throw sessionsError;

      setActiveSessions(sessions?.length || 0);

      if (!sessions || sessions.length === 0) {
        setWorkerLocations([]);
        return;
      }

      // Get latest location ping for each worker
      const locations: WorkerLocation[] = [];

      for (const session of sessions) {
        const { data: pings } = await supabase
          .from('location_pings')
          .select('*')
          .eq('worker_id', session.worker_id)
          .order('recorded_at', { ascending: false })
          .limit(1);

        if (pings && pings.length > 0) {
          const ping = pings[0];
          locations.push({
            workerId: session.worker_id,
            workerName: (session as any).users?.full_name || 'Unknown',
            latitude: ping.latitude,
            longitude: ping.longitude,
            accuracy: ping.accuracy_m,
            sessionId: session.id,
            siteName: (session as any).sites?.name || null,
            lastUpdate: ping.recorded_at,
          });
        }
      }

      setWorkerLocations(locations);
    } catch (error) {
      console.error('Failed to load worker locations:', error);
    }
  }

  return (
    <div className="h-full flex flex-col">
      {/* Stats Bar */}
      <div className="bg-white border-b border-gray-200 px-6 py-4">
        <div className="flex space-x-6">
          <div>
            <p className="text-sm text-gray-500">Active Sessions</p>
            <p className="text-2xl font-bold text-gray-900">{activeSessions}</p>
          </div>
          <div>
            <p className="text-sm text-gray-500">Active Sites</p>
            <p className="text-2xl font-bold text-gray-900">{sites.length}</p>
          </div>
          <div>
            <p className="text-sm text-gray-500">Tracked Workers</p>
            <p className="text-2xl font-bold text-gray-900">{workerLocations.length}</p>
          </div>
        </div>
      </div>

      {/* Map */}
      <div ref={mapContainer} className="flex-1" />
    </div>
  );
}
