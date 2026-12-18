'use strict';

/**
 * Password-Reset OTP Brute-Force Protection — Integration Tests (PostgreSQL)
 *
 * Verifies that the password-reset OTP attempt tracking and lockout mechanism works.
 * (Signup no longer uses an OTP, so only the password-reset flow is covered here.)
 * All DB operations use PostgreSQL repositories — no Mongoose.
 */

const request  = require('supertest');
const path     = require('path');
require('dotenv').config({ path: path.join(__dirname, '../../.env.test') });

const app      = require('../../src/app');
const UserRepo = require('../../src/db/repositories/user.repository');
const config   = require('../../src/config/env');
const { validUserPayload } = require('../helpers/fixtures');
const { hashOTP, getOTPExpiry } = require('../../src/utils/generateOTP');

// ─── Helpers ──────────────────────────────────────────────────────────────────

/**
 * Retrieve a user from PG with OTP fields included.
 */
const getTestUser = async (email) =>
  UserRepo.findByEmail(email, { withOTP: true });

/**
 * Plants a known password-reset OTP for a verified user in PG.
 */
const plantPasswordResetOTP = async (email, knownOTP) => {
  const hashedOTP = await hashOTP(knownOTP);
  const expiry    = getOTPExpiry();

  const pgUser = await UserRepo.findByEmail(email);
  if (pgUser) {
    await UserRepo.updateById(pgUser.id, {
      password_reset_otp_hash:   hashedOTP,
      password_reset_otp_expiry: expiry,
      password_otp_attempts:     0,
      otp_locked_until:          null,
    });
  }
};

// ─── Password Reset OTP Tests ─────────────────────────────────────────────────

describe('Password Reset — OTP Brute-Force Protection', () => {

  const createVerifiedUser = async () => {
    const payload = validUserPayload();
    await request(app).post('/api/v1/auth/register').send(payload);
    const pgUser = await UserRepo.findByEmail(payload.email);
    if (pgUser) {
      await UserRepo.activateAccount(pgUser.id);
    }
    return payload;
  };

  it('resets password with correct OTP on first attempt', async () => {
    const { email } = await createVerifiedUser();
    const CORRECT_OTP = '112233';
    await plantPasswordResetOTP(email, CORRECT_OTP);

    const res = await request(app)
      .post('/api/v1/auth/reset-password')
      .send({
        email,
        otp:             CORRECT_OTP,
        newPassword:     'NewSecurePass1',
        confirmPassword: 'NewSecurePass1',
      });

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
  });

  it('wrong password-reset OTP increments passwordOTPAttempts', async () => {
    const { email } = await createVerifiedUser();
    await plantPasswordResetOTP(email, '998877');

    const res = await request(app)
      .post('/api/v1/auth/reset-password')
      .send({
        email,
        otp:             '000001',
        newPassword:     'NewSecurePass1',
        confirmPassword: 'NewSecurePass1',
      });

    expect(res.status).toBe(400);
    expect(res.body.message).toMatch(/attempt|remaining/i);

    const user = await getTestUser(email);
    expect(user.passwordOTPAttempts).toBe(1);
  });

  it('password reset OTP locks account after max attempts', async () => {
    const WRONG_OTP   = '000002';
    const VALID_PASS  = 'NewSecurePass1';
    const maxAttempts = config.otp.maxAttempts;
    const { email }   = await createVerifiedUser();
    await plantPasswordResetOTP(email, '998877');

    for (let i = 0; i < maxAttempts; i++) {
      await request(app)
        .post('/api/v1/auth/reset-password')
        .send({ email, otp: WRONG_OTP, newPassword: VALID_PASS, confirmPassword: VALID_PASS });
    }

    const lockedRes = await request(app)
      .post('/api/v1/auth/reset-password')
      .send({ email, otp: WRONG_OTP, newPassword: VALID_PASS, confirmPassword: VALID_PASS });

    expect(lockedRes.status).toBe(429);
    expect(lockedRes.body.message).toMatch(/locked|wait/i);
  });

  it('forgot-password clears lock and resets passwordOTPAttempts', async () => {
    const WRONG_OTP   = '000003';
    const VALID_PASS  = 'NewSecurePass1';
    const maxAttempts = config.otp.maxAttempts;
    const { email }   = await createVerifiedUser();
    await plantPasswordResetOTP(email, '998877');

    for (let i = 0; i < maxAttempts; i++) {
      await request(app)
        .post('/api/v1/auth/reset-password')
        .send({ email, otp: WRONG_OTP, newPassword: VALID_PASS, confirmPassword: VALID_PASS });
    }

    // Expire the existing OTP so forgot-password allows a new one
    const pgUser = await UserRepo.findByEmail(email);
    if (pgUser) {
      await UserRepo.updateById(pgUser.id, {
        password_reset_otp_expiry: new Date(Date.now() - 1000),
      });
    }

    const forgotRes = await request(app)
      .post('/api/v1/auth/forgot-password')
      .send({ email });
    expect(forgotRes.status).toBe(200);

    const user = await getTestUser(email);
    expect(user.passwordOTPAttempts).toBe(0);
    expect(user.otpLockedUntil).toBeNull();
  });
});
