const db = require('../config/db');
const logger = require('../middleware/logger');

const UserModel = {
  async findByUsername(username) {
    const [rows] = await db.execute(
      'SELECT id, username, password_hash, role, student_id, counseling_field, is_active, failed_login_count, locked_until, token_version FROM users WHERE username = ?',
      [username]
    );
    return rows[0] || null;
  },

  async findById(id) {
    const [rows] = await db.execute(
      'SELECT id, username, role, student_id, counseling_field, is_active, token_version FROM users WHERE id = ?',
      [id]
    );
    return rows[0] || null;
  },

  async updateLoginState(id, { failedLoginCount, lockedUntil }) {
    await db.execute(
      'UPDATE users SET failed_login_count = ?, locked_until = ? WHERE id = ?',
      [failedLoginCount, lockedUntil, id]
    );
  },

  async incrementTokenVersion(id) {
    await db.execute(
      'UPDATE users SET token_version = token_version + 1 WHERE id = ?',
      [id]
    );
  },

  async create({ username, passwordHash, role, studentId, counselingField }) {
    const [result] = await db.execute(
      'INSERT INTO users (username, password_hash, role, student_id, counseling_field) VALUES (?, ?, ?, ?, ?)',
      [username, passwordHash, role, studentId || null, counselingField || null]
    );
    logger.info('User created', { userId: result.insertId, role });
    return result.insertId;
  },
};

module.exports = UserModel;