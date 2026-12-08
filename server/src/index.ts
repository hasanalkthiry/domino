import { config } from './config.js';
import { createDb, migrate } from './db.js';
import { startApp } from './app.js';
const db = await createDb(config.databaseUrl, config.allowMemoryDb);
console.log('migrations applied:', await migrate(db));
const app = await startApp(db, config.port);
console.log('listening on', app.port);
