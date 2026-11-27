export interface StoreLocation {
  id: number;
  name: string;
  latitude: number | string;
  longitude: number | string;
  radius_meter: number;
  is_active: number | boolean;
}

export interface LocationFilters {
  is_active?: boolean;
}

export function isLocationActive(loc: StoreLocation): boolean {
  return loc.is_active === true || loc.is_active === 1;
}
