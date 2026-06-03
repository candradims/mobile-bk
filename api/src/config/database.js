import { createClient } from "@supabase/supabase-js";
import dotenv from "dotenv";

dotenv.config();

const supabaseUrl = process.env.SUPABASE_URL;
const supabaseAnonKey = process.env.SUPABASE_ANON_KEY;

if (!supabaseUrl || !supabaseAnonKey) {
  throw new Error(
    "Missing Supabase environment variables. Please check your .env file."
  );
}

const supabase = createClient(supabaseUrl, supabaseAnonKey, {
  auth: {
    autoRefreshToken: true,
    persistSession: true,
    detectSessionInUrl: false,
  },
  global: {
    fetch: (url, options = {}) => {
      // Timeout 20 detik untuk setiap request ke Supabase
      const controller = new AbortController();
      const timeoutId = setTimeout(() => controller.abort(), 20000);
      return fetch(url, {
        ...options,
        signal: controller.signal,
      }).finally(() => clearTimeout(timeoutId));
    },
  },
});

// ─── Retry Helper ────────────────────────────────────────────────────
// Retry otomatis dengan exponential backoff untuk menangani:
// - Supabase cold start
// - Network blip sementara
// - Rate limit sesaat
const delay = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

export const withRetry = async (operation, maxRetries = 4) => {
  let lastError;
  for (let attempt = 1; attempt <= maxRetries; attempt++) {
    try {
      const result = await operation();

      // Jika Supabase mengembalikan error (bukan network error)
      if (result.error) {
        // Jangan retry untuk error validasi / client error
        const code = result.error.code;
        const message = result.error.message || "";
        if (
          code === "PGRST116" || // not found (single row expected)
          code === "23505" || // unique violation
          code === "23503" || // foreign key violation
          code === "42P01" || // undefined table
          message.includes("JWT") ||
          message.includes("auth")
        ) {
          return result; // Return as-is, jangan retry
        }

        // Retry untuk error server / transient
        lastError = result.error;
        if (attempt < maxRetries) {
          const backoff = 400 * Math.pow(2, attempt - 1); // 400ms, 800ms, 1.6s, 3.2s
          console.warn(
            `⚠️ DB operation failed (attempt ${attempt}/${maxRetries}), retrying in ${backoff}ms...`,
            result.error.message
          );
          await delay(backoff);
          continue;
        }
      }

      return result;
    } catch (error) {
      lastError = error;

      // Network timeout / abort — retry
      if (attempt < maxRetries) {
        const backoff = 400 * Math.pow(2, attempt - 1);
        console.warn(
          `⚠️ DB request error (attempt ${attempt}/${maxRetries}), retrying in ${backoff}ms...`,
          error.message
        );
        await delay(backoff);
        continue;
      }
    }
  }

  // Semua retry gagal
  throw lastError || new Error("Database operation failed after retries");
};

// ─── Test Connection ─────────────────────────────────────────────────
export const testConnection = async () => {
  try {
    const { error } = await supabase.auth.getSession();
    if (error) {
      throw error;
    }
    console.log("✅ Supabase connection successful");
    return true;
  } catch (error) {
    console.error("❌ Supabase connection failed:", error.message);
    return false;
  }
};

// ─── Database Utility Functions (dengan Retry) ───────────────────────
export const db = {
  select: (table) =>
    withRetry(() => supabase.from(table).select("*")),

  selectColumns: (table, columns, condition = null) =>
    withRetry(() => {
      const query = supabase.from(table).select(columns);
      if (condition) {
        return query.match(condition);
      }
      return query;
    }),

  insert: (table, data) =>
    withRetry(() => supabase.from(table).insert(data).select()),

  update: async (table, data, condition) => {
    console.log(`📊 DB Update on table ${table}:`, { data, condition });
    return withRetry(() =>
      supabase.from(table).update(data).match(condition).select()
    );
  },

  delete: (table, condition) =>
    withRetry(() =>
      supabase.from(table).delete().match(condition).select()
    ),

  findOne: (table, condition) =>
    withRetry(() =>
      supabase.from(table).select("*").match(condition).single()
    ),

  count: (table, condition = {}) =>
    withRetry(() =>
      supabase
        .from(table)
        .select("*", { count: "exact", head: true })
        .match(condition)
    ),
};

export { supabase };
export default supabase;
