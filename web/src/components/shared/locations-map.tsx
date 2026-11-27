import { useEffect } from 'react';
import { Circle, MapContainer, Marker, Popup, TileLayer, useMap } from 'react-leaflet';
import L from 'leaflet';
import 'leaflet/dist/leaflet.css';
import { googleMapsUrl, parseCoord } from './attendance-map';
import { isLocationActive, type StoreLocation } from '@/types/location';

interface LocationPoint {
  id: number;
  name: string;
  lat: number;
  lng: number;
  radius: number;
  active: boolean;
}

function toPoint(loc: StoreLocation): LocationPoint | null {
  const lat = parseCoord(loc.latitude, true);
  const lng = parseCoord(loc.longitude, false);
  if (lat === null || lng === null) return null;
  return {
    id: loc.id,
    name: loc.name,
    lat,
    lng,
    radius: loc.radius_meter > 0 ? loc.radius_meter : 50,
    active: isLocationActive(loc),
  };
}

function pinIcon(active: boolean): L.DivIcon {
  const color = active ? '#16a34a' : '#64748b';
  return L.divIcon({
    className: 'gcc-map-pin',
    html:
      `<div style="width:30px;height:30px;border-radius:9999px;background:${color};` +
      `border:3px solid #fff;box-shadow:0 2px 8px rgba(0,0,0,.35);` +
      `display:flex;align-items:center;justify-content:center;color:#fff;font-size:14px;font-weight:800;">⌂</div>`,
    iconSize: [30, 30],
    iconAnchor: [15, 15],
    popupAnchor: [0, -14],
  });
}

/** Sesuaikan viewport agar semua titik terlihat. */
function FitAll({ points }: { points: LocationPoint[] }) {
  const map = useMap();
  useEffect(() => {
    if (points.length === 1) {
      map.setView([points[0].lat, points[0].lng], 16);
    } else if (points.length > 1) {
      map.fitBounds(
        L.latLngBounds(points.map((p) => [p.lat, p.lng] as [number, number])),
        { padding: [28, 28] },
      );
    }
  }, [map, points]);
  return null;
}

/** Fokus ke toko yang dipilih dari daftar. */
function FocusOn({ point }: { point: LocationPoint | null }) {
  const map = useMap();
  useEffect(() => {
    if (point) map.setView([point.lat, point.lng], 17);
  }, [map, point]);
  return null;
}

/** Peta semua lokasi toko beserta lingkaran radius absensi. */
export function LocationsMap({
  locations,
  focusId,
}: {
  locations: StoreLocation[];
  focusId?: number | null;
}) {
  const points = locations
    .map(toPoint)
    .filter((p): p is LocationPoint => p !== null);
  const focused = focusId != null ? (points.find((p) => p.id === focusId) ?? null) : null;

  if (points.length === 0) {
    return (
      <p className="rounded-lg bg-muted/60 px-3 py-6 text-center text-sm text-muted-foreground">
        Lokasi GPS tidak tersedia.
      </p>
    );
  }

  return (
    <MapContainer
      center={[points[0].lat, points[0].lng]}
      zoom={13}
      scrollWheelZoom={false}
      className="z-0 h-64 w-full overflow-hidden rounded-lg border sm:h-80 lg:h-96"
    >
      <TileLayer
        attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'
        url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
      />
      {points.map((p) => (
        <Circle
          key={`circle-${p.id}`}
          center={[p.lat, p.lng]}
          radius={p.radius}
          pathOptions={{
            color: p.active ? '#16a34a' : '#64748b',
            weight: 2,
            fillOpacity: 0.12,
          }}
        />
      ))}
      {points.map((p) => (
        <Marker key={`pin-${p.id}`} position={[p.lat, p.lng]} icon={pinIcon(p.active)}>
          <Popup>
            <div style={{ fontFamily: 'inherit' }}>
              <p style={{ fontWeight: 700, margin: 0 }}>{p.name}</p>
              <p style={{ margin: '2px 0', fontSize: 12, color: '#64748b' }}>
                {p.lat}, {p.lng}
              </p>
              <p style={{ margin: '2px 0', fontSize: 12 }}>Radius {p.radius} m</p>
              <a href={googleMapsUrl(p.lat, p.lng)} target="_blank" rel="noreferrer">
                Buka di Google Maps
              </a>
            </div>
          </Popup>
        </Marker>
      ))}
      <FitAll points={points} />
      <FocusOn point={focused} />
    </MapContainer>
  );
}
