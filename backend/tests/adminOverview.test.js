jest.mock('../config/db', () => ({
  execute: jest.fn(),
}));

jest.mock('../models/user', () => ({
  findById: jest.fn(),
  create: jest.fn(),
}));

const request = require('supertest');
const jwt = require('jsonwebtoken');
const app = require('../server');
const db = require('../config/db');
const UserModel = require('../models/user');
const config = require('../config/app');

function tokenFor(role) {
  return jwt.sign(
    { id: 42, role, token_version: 1 },
    config.jwtSecret,
  );
}

function overviewResponses() {
  return [
    [[{ total: 5 }]],
    [[
      { status: 'pending', count: '2' },
      { status: 'transient_failure', count: '1' },
    ]],
    [[{ reason_category: 'Academic', count: '5' }]],
    [[{ date: '2026-12-01', count: '2' }]],
    [[
      { role: 'counselor', is_active: 1, count: '2' },
      { role: 'intake_staff', is_active: 0, count: '1' },
    ]],
    [[
      {
        id: 7,
        username: 'Counselor One',
        role: 'counselor',
        counseling_field: 'Academic',
        is_active: 1,
        active_assignments: '2',
      },
    ]],
    [[
      {
        id: 11,
        reason_category: 'Academic',
        requested_time: '2026-12-03T10:00:00.000Z',
        status: 'pending',
        created_at: '2026-12-01T10:00:00.000Z',
        counselor_username: null,
      },
    ]],
    [[
      {
        id: 19,
        action: 'CREATE',
        resource_type: 'appointment',
        created_at: '2026-12-01T10:00:00.000Z',
        username: 'Staff One',
      },
    ]],
  ];
}

describe('Admin overview API', () => {
  beforeEach(() => {
    jest.clearAllMocks();
  });

  test('returns complete overview data to admins', async () => {
    UserModel.findById.mockResolvedValue({
      id: 42,
      role: 'admin',
      is_active: 1,
      token_version: 1,
    });
    for (const response of overviewResponses()) {
      db.execute.mockResolvedValueOnce(response);
    }

    const response = await request(app)
      .get('/api/admin/overview')
      .set('Authorization', `Bearer ${tokenFor('admin')}`);

    expect(response.statusCode).toBe(200);
    expect(response.body.appointments.total).toBe(5);
    expect(response.body.appointments.needingReview).toBe(1);
    expect(response.body.users).toContainEqual({
      role: 'intake_staff',
      is_active: false,
      count: 1,
    });
    expect(response.body.team[0].active_assignments).toBe(2);
    expect(response.body.recentAppointments).toHaveLength(1);
    expect(response.body.recentAudit).toHaveLength(1);
    expect(db.execute).toHaveBeenCalledTimes(8);
  });

  test('denies non-admin users', async () => {
    UserModel.findById.mockResolvedValue({
      id: 42,
      role: 'counselor',
      is_active: 1,
      token_version: 1,
    });

    const response = await request(app)
      .get('/api/admin/overview')
      .set('Authorization', `Bearer ${tokenFor('counselor')}`);

    expect(response.statusCode).toBe(403);
    expect(db.execute).not.toHaveBeenCalled();
  });

  test('allows admins to create intake staff accounts', async () => {
    UserModel.findById.mockResolvedValue({
      id: 42,
      role: 'admin',
      is_active: 1,
      token_version: 1,
    });
    UserModel.create.mockResolvedValue(81);

    const response = await request(app)
      .post('/api/auth/accounts/staff')
      .set('Authorization', `Bearer ${tokenFor('admin')}`)
      .send({
        username: 'newintake',
        password: 'securepassword',
      });

    expect(response.statusCode).toBe(201);
    expect(response.body).toMatchObject({
      id: 81,
      username: 'newintake',
      role: 'intake_staff',
    });
  });
});
