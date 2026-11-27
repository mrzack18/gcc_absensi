import { useEffect } from 'react';
import { MapContainer, Marker, Popup, TileLayer, useMap } from 'react-leaflet';
import L from 'leaflet';
import 'leaflet/dist/leaflet.css';

export type MapPinTone = 'green' | 'sky';

export interface MapPoint {
  lat: number;
  lng: number;
  label: string;
  sub?: string;
  tone: MapPinTone;
}

const PIN_COLOR: Record<MapPinTone, string> = {
  green: '#16a34a',
  sky: '#0284c7',
};

/** Pin bulat custom (divIcon) agar tidak bergantung pada file gambar marker Leaflet. */
function pinIcon(tone: MapPinTone): L.DivIcon {
  const color = PIN_COLOR[tone];
  return L.divIcon({
    className: 'gcc-map-pin',
    html:
      `<div style="width:30px;height:30px;border-radius:9999px;background:${color};` +
      `border:3px solid #fff;box-shadow:0 2px 8px rgba(0,0,0,.35);` +
      `display:flex;align-items:center;justify-content:center;">` +
      `<div style="width:8px;height:8px;border-radius:9999px;background:#fff;"></div></div>`,
    iconSize: [30, 30],
    iconAnchor: [15, 15],
    popupAnchor: [0, -14],
  });
}

/** Sesuaikan viewport peta agar semua titik terlihat. */
function FitBounds({ points }: { points: MapPoint[] }) {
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

export function googleMapsUrl(lat: number, lng: number): string {
  return `https://www.google.com/maps?q=${lat},${lng}`;
}

/** Peta lokasi absensi (OpenStreetMap). */
export function AttendanceMap({ points }: { points: MapPoint[] }) {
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
      zoom={16}
      scrollWheelZoom={false}
      className="z-0 h-64 w-full overflow-hidden rounded-lg border sm:h-80 lg:h-96"
    >
      <TileLayer
        attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'
        url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
      />
      {points.map((p, i) => (
        <Marker key={`${p.label}-${i}`} position={[p.lat, p.lng]} icon={pinIcon(p.tone)}>
          <Popup>
            <div style={{ fontFamily: 'inherit' }}>
              <p style={{ fontWeight: 700, margin: 0 }}>{p.label}</p>
              {p.sub && <p style={{ margin: '2px 0', fontSize: 12 }}>{p.sub}</p>}
              <p style={{ margin: '2px 0', fontSize: 12, color: '#64748b' }}>
                {p.lat}, {p.lng}
              </p>
              <a href={googleMapsUrl(p.lat, p.lng)} target="_blank" rel="noreferrer">
                Buka di Google Maps
              </a>
            </div>
          </Popup>
        </Marker>
      ))}
      <FitBounds points={points} />
    </MapContainer>
  );
}

/** Ubah nilai lat/lng backend (number|string|null) menjadi number valid. */
export function parseCoord(value: number | string | null | undefined, isLat: boolean): number | null {
  if (value === null || value === undefined || value === '') return null;
  const n = typeof value === 'number' ? value : Number(value);
  if (!Number.isFinite(n)) return null;
  if (isLat && (n < -90 || n > 90)) return null;
  if (!isLat && (n < -180 || n > 180)) return null;
  return n;
}
