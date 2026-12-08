import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export interface Db {
  query(text: string, params?: any[]): Promise<{ rows: any[] }>;
  exec(text: string): Promise<void>;
  close(): Promise<void>;
}

export async function createDb(url: string, allowMemory: boolean): Promise<Db> {
  if (url) {
    const pg = await import('pg');
    const pool = new pg.default.Pool({ connectionString: url, max: 8, ssl: /localhost|127\.0\.0\.1/.test(url) ? false : { rejectUnauthorized: true } });
    return {
      query: (t, p) => pool.query(t, p),
      exec: async (t) => { await pool.query(t); },
      close: () => pool.end(),
    };
  }
  if (!allowMemory) throw new Error('DATABASE_URL مطلوب (قاعدة الذاكرة للاختبارات فقط: ALLOW_MEMORY_DB=1)');
  const { PGlite } = await import('@electric-sql/pglite');
  const db = new PGlite(process.env.PGLITE_DIR || undefined); // PGLITE_DIR: للاختبارات فقط (محاكاة إعادة التشغيل بقاعدة مستمرة)
  return {
    query: async (t, p) => ({ rows: (await db.query(t, p)).rows as any[] }),
    exec: async (t) => { await db.exec(t); },
    close: () => db.close(),
  };
}

const here = path.dirname(fileURLToPath(import.meta.url));
function migrationsDir() {
  for (const c of [path.resolve(here, '../migrations'), path.resolve(here, '../../../../migrations'), path.resolve(process.cwd(), 'migrations')])
    if (fs.existsSync(c)) return c;
  throw new Error('migrations dir not found');
}

export async function migrate(db: Db): Promise<string[]> {
  await db.exec('CREATE TABLE IF NOT EXISTS schema_migrations (name TEXT PRIMARY KEY, applied_at TIMESTAMPTZ NOT NULL DEFAULT now())');
  const dir = migrationsDir();
  const done = new Set((await db.query('SELECT name FROM schema_migrations')).rows.map(r => r.name));
  const applied: string[] = [];
  for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.sql')).sort()) {
    if (done.has(f)) continue;
    await db.exec(fs.readFileSync(path.join(dir, f), 'utf8'));
    await db.query('INSERT INTO schema_migrations(name) VALUES ($1)', [f]);
    applied.push(f);
  }
  return applied;
}
