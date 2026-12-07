import { config } from './config.js';
import { createDb, migrate } from './db.js';
const db = await createDb(config.databaseUrl, config.allowMemoryDb);
console.log('applied:', await migrate(db));
await db.close();
