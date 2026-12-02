const db = require('../config/db');
const { hashPassword } = require('../utils/crypto');

async function seed() {
  console.log('Seeding database...');
  const adminPassword = process.env.ADMIN_SEED_PASSWORD;
  if (!adminPassword || adminPassword.length < 12) {
    throw new Error('Set ADMIN_SEED_PASSWORD to a password of at least 12 characters before seeding.');
  }
  
  const users = [
    { username: 'student1', password: 'password123', role: 'student', studentId: 'S-12345' },
    { username: 'student2', password: 'password123', role: 'student', studentId: 'S-67890' },
    { username: 'counselor1', password: 'password123', role: 'counselor', studentId: null, counselingField: 'Academic' },
    { username: 'staff1', password: 'password123', role: 'intake_staff', studentId: null },
    { username: 'admin1', password: adminPassword, role: 'admin', studentId: null },
  ];

  for (const user of users) {
    const hash = await hashPassword(user.password);
    await db.execute(
      'INSERT INTO users (username, password_hash, role, student_id, counseling_field) VALUES (?, ?, ?, ?, ?) ON DUPLICATE KEY UPDATE password_hash = ?, counseling_field = VALUES(counseling_field)',
      [user.username, hash, user.role, user.studentId, user.counselingField || null, hash]
    );
    console.log(`Created user: ${user.username} (${user.role})`);
  }

  console.log('Seeding complete!');
  await db.end();
}

seed().catch(err => {
  console.error('Seed error:', err);
  process.exit(1);
});