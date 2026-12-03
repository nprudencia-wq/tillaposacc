import Dexie, { type Table } from 'dexie';

export interface QueuedSale {
  saleId: string;
  payload: any;
  status: 'pending' | 'syncing' | 'synced' | 'failed';
  retryCount: number;
  lastError?: string;
  createdAt: string;
}

class TillaOfflineDB extends Dexie {
  products!: Table<any>;
  salesQueue!: Table<QueuedSale>;

  constructor() {
    super('TillaPosOfflineDB');
    this.version(2).stores({
      products: 'id, barcode, name',
      salesQueue: 'saleId, status, createdAt',
    });
  }
}

export const offlineDb = new TillaOfflineDB();

// Call this when cashier clicks "Complete Sale"
export async function queueOfflineSale(salePayload: any) {
  const saleId = salePayload.saleId || crypto.randomUUID();
  await offlineDb.salesQueue.put({
    saleId,
    payload: { ...salePayload, saleId },
    status: 'pending',
    retryCount: 0,
    createdAt: new Date().toISOString(),
  });
  return saleId;
}

// Background sync worker that skips bad sales without blocking good ones
export async function processSalesQueue(apiBaseUrl: string, authToken?: string) {
  if (!navigator.onLine) return;

  const pendingSales = await offlineDb.salesQueue
    .where('status')
    .equals('pending')
    .sortBy('createdAt');

  for (const item of pendingSales) {
    try {
      await offlineDb.salesQueue.update(item.saleId, { status: 'syncing' });

      const response = await fetch(`${apiBaseUrl}/api/sales`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          ...(authToken ? { Authorization: `Bearer ${authToken}` } : {}),
        },
        body: JSON.stringify(item.payload),
      });

      if (response.ok) {
        await offlineDb.salesQueue.update(item.saleId, {
          status: 'synced',
          lastError: undefined,
        });
        continue;
      }

      // If Cloud SQL is stopped/unavailable (502/503/504), pause and retry later
      if ([502, 503, 504].includes(response.status)) {
        await offlineDb.salesQueue.update(item.saleId, {
          status: 'pending',
          lastError: `Database offline (${response.status})`,
        });
        break;
      }

      // If sale data has an error (400/422), quarantine ONLY this sale and continue
      const errorText = await response.text();
      const nextRetry = item.retryCount + 1;
      await offlineDb.salesQueue.update(item.saleId, {
        status: nextRetry >= 3 ? 'failed' : 'pending',
        retryCount: nextRetry,
        lastError: errorText || `HTTP ${response.status}`,
      });
    } catch {
      // Internet dropped mid-sync -> revert to pending and stop loop
      await offlineDb.salesQueue.update(item.saleId, {
        status: 'pending',
        lastError: 'Network disconnected',
      });
      break;
    }
  }
}
