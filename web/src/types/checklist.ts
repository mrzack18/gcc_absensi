export interface ChecklistItem {
  id: number;
  title: string;
  /** MySQL mengembalikan 0/1 — normalisasi di UI. */
  is_active: number | boolean;
  order_index: number;
}

export interface CreateChecklistPayload {
  title: string;
  order_index?: number;
  is_active?: boolean;
}

export interface UpdateChecklistPayload {
  title?: string;
  order_index?: number;
  is_active?: boolean;
}

export function isChecklistActive(item: ChecklistItem): boolean {
  return item.is_active === true || item.is_active === 1;
}
