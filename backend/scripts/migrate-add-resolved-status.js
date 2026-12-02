const db = require('../config/db');
const logger = require('../middleware/logger');

async function migrate() {
  console.log('Running resolved status migration...');
  
  try {
    // Check if 'resolved' status already exists
    const [columns] = await db.execute(`
      SELECT COLUMN_TYPE 
      FROM INFORMATION_SCHEMA.COLUMNS 
      WHERE TABLE_SCHEMA = 'counseling_queue' 
      AND TABLE_NAME = 'appointments' 
      AND COLUMN_NAME = 'status'
    `);
    
    if (columns.length === 0) {
      console.log('Column not found. Migration skipped.');
      process.exit(0);
    }
    
    const columnType = columns[0].COLUMN_TYPE;
    if (columnType.includes('resolved')) {
      console.log('Migration already complete. Status enum includes resolved.');
      process.exit(0);
    }
    
    // Alter the status enum to include 'resolved'
    await db.execute(`
      ALTER TABLE appointments 
      MODIFY COLUMN status ENUM(
        'pending',
        'confirmed',
        'rescheduled',
        'cancelled',
        'resolved',
        'transient_failure',
        'permanent_failure_manual_review'
      ) DEFAULT 'pending'
    `);
    console.log('Added resolved status to appointments table');
    
    // Check if notes column exists
    const [notesColumns] = await db.execute(`
      SELECT COLUMN_NAME 
      FROM INFORMATION_SCHEMA.COLUMNS 
      WHERE TABLE_SCHEMA = 'counseling_queue' 
      AND TABLE_NAME = 'appointments' 
      AND COLUMN_NAME = 'notes'
    `);
    
    if (notesColumns.length === 0) {
      await db.execute('ALTER TABLE appointments ADD COLUMN notes TEXT');
      console.log('Added notes column');
    }
    
    // Add index for counselor_id if it doesn't exist
    const [indexes] = await db.execute(`
      SELECT INDEX_NAME 
      FROM INFORMATION_SCHEMA.STATISTICS 
      WHERE TABLE_SCHEMA = 'counseling_queue' 
      AND TABLE_NAME = 'appointments' 
      AND INDEX_NAME = 'idx_counselor_id'
    `);
    
    if (indexes.length === 0) {
      await db.execute('ALTER TABLE appointments ADD INDEX idx_counselor_id (counselor_id)');
      console.log('Added idx_counselor_id index');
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