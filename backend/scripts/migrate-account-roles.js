const db = require('../config/db');

async function migrate() {
  try {
    const [usersTable] = await db.execute(`
      SELECT TABLE_NAME
      FROM INFORMATION_SCHEMA.TABLES
      WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'users'
    `);
    if (usersTable.length === 0) {
      throw new Error('The users table does not exist. Create the database schema first.');
    }

    await db.execute(
      "ALTER TABLE users MODIFY role ENUM('student', 'counselor', 'intake_staff', 'admin') NOT NULL",
    );

    const [columns] = await db.execute(`
      SELECT COLUMN_NAME
      FROM INFORMATION_SCHEMA.COLUMNS
      WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'users'
    `);
    const columnNames = columns.map(({ COLUMN_NAME }) => COLUMN_NAME);
    if (!columnNames.includes('counseling_field')) {
      await db.execute('ALTER TABLE users ADD COLUMN counseling_field VARCHAR(50) NULL');
    }

    const [indexes] = await db.execute(`
      SELECT INDEX_NAME
      FROM INFORMATION_SCHEMA.STATISTICS
      WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'users'
        AND INDEX_NAME = 'idx_counseling_field'
    `);
    if (indexes.length === 0) {
      await db.execute('ALTER TABLE users ADD INDEX idx_counseling_field (counseling_field)');
    }

    console.log('Account roles migration complete.');
    await db.end();
  } catch (err) {
    console.error('Account roles migration failed:', err.message);
    await db.end();
    process.exitCode = 1;
  }
}

migrate();
