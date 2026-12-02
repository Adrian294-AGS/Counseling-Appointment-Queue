const db = require('../config/db');

async function fixStaffEndpoint() {
  console.log('Fixing staff dashboard endpoint...');
  
  try {
    // Check current pending appointments
    const [pending] = await db.execute('SELECT id, student_id, status, reason_category FROM appointments WHERE status = ?', ['pending']);
    console.log(`Found ${pending.length} pending appointments`);
    
    if (pending.length > 0) {
      console.log('Sample pending appointment:', pending[0]);
    }
    
    await db.end();
    console.log('Done!');
    process.exit(0);
  } catch (err) {
    console.error('Error:', err.message);
    try { await db.end(); } catch(_) {}
    process.exit(1);
  }
}

fixStaffEndpoint();