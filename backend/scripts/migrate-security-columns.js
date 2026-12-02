const db = require('../config/db');
const logger = require('../middleware/logger');

async function migrate() {
  console.log('Running security columns migration...');
  
  try {
    // Check if columns already exist
    const [columns] = await db.execute(`
      SELECT COLUMN_NAME 
      FROM INFORMATION_SCHEMA.COLUMNS 
      WHERE TABLE_SCHEMA = 'counseling_queue' 
      AND TABLE_NAME = 'users' 
      AND COLUMN_NAME IN ('is_active', 'token_version', 'failed_login_count', 'locked_until')
    `);
    
    if (columns.length === 4) {
      console.log('Migration already complete. All security columns exist.');
      process.exit(0);
    }
    
    // Add missing columns
    const [existingColumnNames] = await db.execute(`
      SELECT COLUMN_NAME 
      FROM INFORMATION_SCHEMA.COLUMNS 
      WHERE TABLE_SCHEMA = 'counseling_queue' 
      AND TABLE_NAME = 'users'
    `);
    
    const existingNames = existingColumnNames.map(c => c.COLUMN_NAME);
    
    if (!existingNames.includes('is_active')) {
      await db.execute('ALTER TABLE users ADD COLUMN is_active BOOLEAN DEFAULT TRUE');
      console.log('Added is_active column');
    }
    
    if (!existingNames.includes('token_version')) {
      await db.execute('ALTER TABLE users ADD COLUMN token_version INT DEFAULT 1');
      console.log('Added token_version column');
    }
    
    if (!existingNames.includes('failed_login_count')) {
      await db.execute('ALTER TABLE users ADD COLUMN failed_login_count INT DEFAULT 0');
      console.log('Added failed_login_count column');
    }
    
    if (!existingNames.includes('locked_until')) {
      await db.execute('ALTER TABLE users ADD COLUMN locked_until TIMESTAMP NULL');
      console.log('Added locked_until column');
    }
    
    // Add index for is_active
    const [indexes] = await db.execute(`
      SELECT INDEX_NAME 
      FROM INFORMATION_SCHEMA.STATISTICS 
      WHERE TABLE_SCHEMA = 'counseling_queue' 
      AND TABLE_NAME = 'users' 
      AND INDEX_NAME = 'idx_is_active'
    `);
    
    if (indexes.length === 0) {
      await db.execute('ALTER TABLE users ADD INDEX idx_is_active (is_active)');
      console.log('Added idx_is_active index');
    }
    
    console.log('Migration complete!');
    process.exit(0);
  } catch (err) {
    console.error('Migration failed:', err.message);
    logger.error('Migration error', { error: err.message, stack: err.stack });
    process.exit(1);
  }
}

migrate();