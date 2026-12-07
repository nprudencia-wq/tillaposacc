import { useState, useEffect, useCallback } from 'react';
import { Session } from '@supabase/supabase-js';
import { supabase } from '@/integrations/supabase/client';

export interface ActiveCashier {
  userId: string;
  fullName: string;
  role: string;
  authenticatedAt: string;
  isOfflineSession: boolean;
}

interface CachedPinEntry {
  userId: string;
  fullName: string;
  role: string;
  pinHash: string; // SHA-256 hex of `${storeId}:${pin}`
}

const STORAGE_KEYS = {
  STORE_ID: 'tilla_terminal_store_id',
  ACTIVE_CASHIER: 'tilla_active_cashier',
  OFFLINE_PINS: 'tilla_offline_pin_cache',
};

// Safe storage helpers to prevent DOMException on locked-down tablets/webviews
const safeStorage = {
  get: (key: string): string | null => {
    try {
      return window.localStorage.getItem(key);
    } catch {
      return null;
    }
  },
  set: (key: string, value: string): void => {
    try {
      window.localStorage.setItem(key, value);
    } catch (err) {
      console.warn('Storage write skipped:', err);
    }
  },
  remove: (key: string): void => {
    try {
      window.localStorage.removeItem(key);
    } catch {
      // Ignore
    }
  },
};

// Deterministic SHA-256 hash using native browser Web Crypto API
async function hashPinForCache(storeId: string, pin: string): Promise<string> {
  const encoder = new TextEncoder();
  const data = encoder.encode(`${storeId}:${pin.trim()}`);
  const hashBuffer = await crypto.subtle.digest('SHA-256', data);
  return Array.from(new Uint8Array(hashBuffer))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
}

export function useTerminalAuth() {
  const [terminalSession, setTerminalSession] = useState<Session | null>(null);
  const [storeId, setStoreId] = useState<string | null>(() =>
    safeStorage.get(STORAGE_KEYS.STORE_ID)
  );
  const [activeCashier, setActiveCashier] = useState<ActiveCashier | null>(() => {
    const saved = safeStorage.get(STORAGE_KEYS.ACTIVE_CASHIER);
    if (!saved) return null;
    try {
      return JSON.parse(saved) as ActiveCashier;
    } catch {
      return null;
    }
  });

  const [isInitializing, setIsInitializing] = useState(true);
  const [isAuthenticating, setIsAuthenticating] = useState(false);
  const [error, setError] = useState<string | null>(null);

  // 1. Restore & listen to the persistent terminal-level Supabase session
  useEffect(() => {
    let mounted = true;

    const initTerminal = async () => {
      try {
        const { data, error: sessionError } = await supabase.auth.getSession();
        if (sessionError) throw sessionError;
        if (mounted) {
          setTerminalSession(data.session);
        }
      } catch (err) {
        console.warn('Terminal session check failed (may be offline):', err);
      } finally {
        if (mounted) setIsInitializing(false);
      }
    };

    initTerminal();

    const { data: authListener } = supabase.auth.onAuthStateChange(
      (_event, session) => {
        if (mounted) {
          setTerminalSession(session);
        }
      }
    );

    return () => {
      mounted = false;
      authListener.subscription.unsubscribe();
    };
  }, []);

  // 2. Tier 1: Manager provisions the register once with Email & Password
  const provisionTerminal = useCallback(
    async (email: string, password: string) => {
      setIsAuthenticating(true);
      setError(null);

      try {
        const { data: authData, error: signInError } =
          await supabase.auth.signInWithPassword({
            email: email.trim(),
            password,
          });

        if (signInError) throw signInError;
        if (!authData.user) throw new Error('No user returned from login.');

        // Use .maybeSingle() to avoid fatal PGRST116 crashes on multi-store users
        const { data: membership, error: memberError } = await supabase
          .from('store_memberships')
          .select('store_id')
          .eq('user_id', authData.user.id)
          .eq('is_active', true)
          .limit(1)
          .maybeSingle();

        if (memberError) throw memberError;
        if (!membership?.store_id) {
          throw new Error('No active store assigned to this manager account.');
        }

        safeStorage.set(STORAGE_KEYS.STORE_ID, membership.store_id);
        setStoreId(membership.store_id);
        setTerminalSession(authData.session);
        return true;
      } catch (err: unknown) {
        const message =
          err instanceof Error ? err.message : 'Failed to provision terminal.';
        setError(message);
        return false;
      } finally {
        setIsAuthenticating(false);
      }
    },
    []
  );

  // Cache a verified PIN locally so future offline logins work seamlessly
  const updateOfflinePinCache = useCallback(
    async (targetStoreId: string, pin: string, cashier: Omit<ActiveCashier, 'authenticatedAt' | 'isOfflineSession'>) => {
      try {
        const pinHash = await hashPinForCache(targetStoreId, pin);
        const existingRaw = safeStorage.get(STORAGE_KEYS.OFFLINE_PINS);
        const existing: CachedPinEntry[] = existingRaw ? JSON.parse(existingRaw) : [];

        const filtered = existing.filter((entry) => entry.userId !== cashier.userId);
        filtered.push({
          userId: cashier.userId,
          fullName: cashier.fullName,
          role: cashier.role,
          pinHash,
        });

        safeStorage.set(STORAGE_KEYS.OFFLINE_PINS, JSON.stringify(filtered));
      } catch (err) {
        console.warn('Could not update offline PIN cache:', err);
      }
    },
    []
  );

  // 3. Tier 2: Fast Cashier PIN Login (Online RPC with automatic Offline Fallback)
  const unlockWithPin = useCallback(
    async (pin: string) => {
      if (!storeId) {
        setError('Terminal is not linked to a store. Manager sign-in required.');
        return false;
      }

      const cleanPin = pin.trim();
      if (!cleanPin) {
        setError('Please enter your PIN.');
        return false;
      }

      setIsAuthenticating(true);
      setError(null);

      // Helper to verify against local encrypted cache
      const verifyOffline = async (): Promise<boolean> => {
        const cachedRaw = safeStorage.get(STORAGE_KEYS.OFFLINE_PINS);
        if (!cachedRaw) return false;

        const cachedList: CachedPinEntry[] = JSON.parse(cachedRaw);
        const inputHash = await hashPinForCache(storeId, cleanPin);
        const match = cachedList.find((item) => item.pinHash === inputHash);

        if (!match) return false;

        const offlineCashier: ActiveCashier = {
          userId: match.userId,
          fullName: match.fullName,
          role: match.role,
          authenticatedAt: new Date().toISOString(),
          isOfflineSession: true,
        };

        safeStorage.set(STORAGE_KEYS.ACTIVE_CASHIER, JSON.stringify(offlineCashier));
        setActiveCashier(offlineCashier);
        return true;
      };

      try {
        // Attempt online RPC verification if browser reports connectivity
        if (navigator.onLine) {
          const { data, error: rpcError } = await supabase.rpc('verify_cashier_pin', {
            p_store_id: storeId,
            p_pin: cleanPin,
          });

          if (rpcError) throw rpcError;

          const row = Array.isArray(data) ? data[0] : data;

          if (!row || !row.user_id) {
            setError('Invalid PIN or inactive staff account.');
            return false;
          }

          const onlineCashier: ActiveCashier = {
            userId: row.user_id,
            fullName: row.full_name || 'Cashier',
            role: row.role || 'cashier',
            authenticatedAt: new Date().toISOString(),
            isOfflineSession: false,
          };

          // Refresh offline cache on every successful online PIN login
          await updateOfflinePinCache(storeId, cleanPin, {
            userId: onlineCashier.userId,
            fullName: onlineCashier.fullName,
            role: onlineCashier.role,
          });

          safeStorage.set(STORAGE_KEYS.ACTIVE_CASHIER, JSON.stringify(onlineCashier));
          setActiveCashier(onlineCashier);
          return true;
        }

        // Browser is explicitly offline -> use local PIN cache
        const offlineSuccess = await verifyOffline();
        if (!offlineSuccess) {
          setError('Offline mode: PIN not recognized on this terminal.');
        }
        return offlineSuccess;
      } catch (err) {
        // Network timeout or Supabase unreachable -> seamlessly fall back to offline cache
        console.warn('Online PIN check failed, falling back to offline cache:', err);
        const offlineSuccess = await verifyOffline();
        if (!offlineSuccess) {
          setError('Could not verify PIN online or in local terminal cache.');
        }
        return offlineSuccess;
      } finally {
        setIsAuthenticating(false);
      }
    },
    [storeId, updateOfflinePinCache]
  );

  // 4. Lock register between shifts (keeps terminal provisioned, clears active cashier)
  const lockRegister = useCallback(() => {
    safeStorage.remove(STORAGE_KEYS.ACTIVE_CASHIER);
    setActiveCashier(null);
    setError(null);
  }, []);

  // 5. Full terminal sign-out (Manager unlinks device)
  const deprovisionTerminal = useCallback(async () => {
    safeStorage.remove(STORAGE_KEYS.ACTIVE_CASHIER);
    safeStorage.remove(STORAGE_KEYS.STORE_ID);
    safeStorage.remove(STORAGE_KEYS.OFFLINE_PINS);
    setActiveCashier(null);
    setStoreId(null);
    await supabase.auth.signOut();
  }, []);

  return {
    // State
    isInitializing,
    isAuthenticating,
    error,
    clearError: () => setError(null),

    // Tier 1: Device / Store Provisioning
    isTerminalProvisioned: Boolean(terminalSession && storeId),
    storeId,
    provisionTerminal,
    deprovisionTerminal,

    // Tier 2: Active Cashier Shift
    activeCashier,
    isRegisterUnlocked: Boolean(activeCashier),
    unlockWithPin,
