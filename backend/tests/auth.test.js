const request = require('supertest');
const app = require('../server');
const db = require('../config/db');
const { hashPassword } = require('../utils/crypto');

describe('Auth API', () => {
  let counselorToken;
  let adminToken;

  beforeAll(async () => {
    await db.execute(
      'DELETE FROM users WHERE username IN (?, ?, ?, ?, ?)',
      ['teststudent', 'testcounselor', 'testadmin', 'registeredstudent', 'createdstaff']
    );
    await db.execute('DELETE FROM users WHERE student_id = ?', ['S-12345']);
    await db.execute('DELETE FROM users WHERE student_id = ?', ['S-88888']);
    const hash = await hashPassword('password123');
    await db.execute(
      'INSERT INTO users (username, password_hash, role, student_id) VALUES (?, ?, ?, ?)',
      ['teststudent', hash, 'student', 'S-12345']
    );
    await db.execute(
      'INSERT INTO users (username, password_hash, role) VALUES (?, ?, ?)',
      ['testcounselor', hash, 'counselor']
    );
    await db.execute(
      'INSERT INTO users (username, password_hash, role) VALUES (?, ?, ?)',
      ['testadmin', hash, 'admin']
    );

    const counselorLogin = await request(app)
      .post('/api/auth/login')
      .send({ username: 'testcounselor', password: 'password123' });
    counselorToken = counselorLogin.body.token;
    const adminLogin = await request(app)
      .post('/api/auth/login')
      .send({ username: 'testadmin', password: 'password123' });
    adminToken = adminLogin.body.token;
  });

  afterAll(async () => {
    await db.execute(
      'DELETE FROM users WHERE username IN (?, ?, ?, ?, ?)',
      ['teststudent', 'testcounselor', 'testadmin', 'registeredstudent', 'createdstaff']
    );
    await db.execute('DELETE FROM users WHERE student_id = ?', ['S-12345']);
    await db.execute('DELETE FROM users WHERE student_id = ?', ['S-88888']);
    await db.end();
  });

  test('POST /api/auth/register - always creates a student account', async () => {
    const res = await request(app)
      .post('/api/auth/register')
      .send({
        username: 'registeredstudent',
        password: 'password123',
        studentId: 'S-88888',
        role: 'admin',
      });

    expect(res.statusCode).toBe(201);
    expect(res.body).toMatchObject({
      username: 'registeredstudent',
      role: 'student',
      studentId: 'S-88888',
    });
  });

  test('counselor can create staff but cannot create counselors', async () => {
    const staffRes = await request(app)
      .post('/api/auth/accounts/staff')
      .set('Authorization', `Bearer ${counselorToken}`)
      .send({ username: 'createdstaff', password: 'password123' });
    expect(staffRes.statusCode).toBe(201);
    expect(staffRes.body.role).toBe('intake_staff');

    const counselorRes = await request(app)
      .post('/api/auth/accounts/counselors')
      .set('Authorization', `Bearer ${counselorToken}`)
      .send({
        username: 'othercounselor',
        password: 'password123',
        counselingField: 'Academic',
      });
    expect(counselorRes.statusCode).toBe(403);
  });

  test('admin creates a counselor with a counseling field', async () => {
    const res = await request(app)
      .post('/api/auth/accounts/counselors')
      .set('Authorization', `Bearer ${adminToken}`)
      .send({
        username: 'othercounselor',
        password: 'password123',
        counselingField: 'Career',
      });

    expect(res.statusCode).toBe(201);
    expect(res.body).toMatchObject({
      username: 'othercounselor',
      role: 'counselor',
      counselingField: 'Career',
    });
    await db.execute('DELETE FROM users WHERE username = ?', ['othercounselor']);
  });

  test('POST /api/auth/login - success', async () => {
    const res = await request(app)
      .post('/api/auth/login')
      .send({ username: 'teststudent', password: 'password123' });
    
    expect(res.statusCode).toBe(200);
    expect(res.body).toHaveProperty('token');
    expect(res.body.user).toHaveProperty('role', 'student');
  });

  test('POST /api/auth/login - invalid credentials', async () => {
    const res = await request(app)
      .post('/api/auth/login')
      .send({ username: 'teststudent', password: 'wrongpassword' });
    
    expect(res.statusCode).toBe(401);
  });

  test('POST /api/auth/login - missing fields', async () => {
    const res = await request(app)
      .post('/api/auth/login')
      .send({ username: 'teststudent' });
    
    expect(res.statusCode).toBe(400);
  });

  test('GET /api/auth/me - authenticated', async () => {
    const loginRes = await request(app)
      .post('/api/auth/login')
      .send({ username: 'teststudent', password: 'password123' });
    
    const res = await request(app)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${loginRes.body.token}`);
    
    expect(res.statusCode).toBe(200);
    expect(res.body).toHaveProperty('username', 'teststudent');
  });

  test('GET /api/auth/me - unauthenticated', async () => {
    const res = await request(app).get('/api/auth/me');
    expect(res.statusCode).toBe(401);
  });
});