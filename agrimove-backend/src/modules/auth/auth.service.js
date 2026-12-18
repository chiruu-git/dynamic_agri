'use strict';

/**
 * Auth Service â€” PostgreSQL implementation (Step 5C)
 *
 * All authentication business logic is preserved exactly.
 * MongoDB/Mongoose User model replaced with UserRepository (parameterized SQL).
 *
 * Methods:
 *   register()          -> Create an active account, send welcome email, issue token pair
 *   login()             â†’ Validate credentials, issue token pair
 *   refreshTokens()     â†’ Rotate refresh token, issue new token pair
 *   logout()            â†’ Invalidate single session refresh token
 *   logoutAll()         â†’ Invalidate all refresh tokens (all devices)
 *   getCurrentUser()    â†’ Return sanitized current user document
 *   forgotPassword()    -> Generate and send password reset OTP
 *   resetPassword()     â†’ Verify OTP, update password, invalidate all tokens
 *   changePassword()    â†’ Verify current password, update to new password
 */

const bcrypt   = require('bcryptjs');
const UserRepo = require('../../db/repositories/user.repository');
const ApiError = require('../../utils/ApiError');
const { HTTP_STATUS }  = require('../../constants/httpStatus.constants');
const { generateTokenPair, verifyToken } = require('../../utils/generateTokens');
const { generateOTP, hashOTP, verifyOTP, getOTPExpiry, isOTPExpired } = require('../../utils/generateOTP');
const {
  sendPasswordResetEmail,
  sendWelcomeEmail,
} = require('../../utils/sendEmail');
const logger = require('../../config/logger');
const config  = require('../../config/env');

// â”€â”€â”€ OTP helpers â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

const isOTPLocked = (otpLockedUntil) =>
  otpLockedUntil !== null &&
  otpLockedUntil !== undefined &&
  new Date() < new Date(otpLockedUntil);

// â”€â”€â”€ register â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

const register = async ({ fullName, email, phone, password, role }) => {
  // Duplicate checks
  if (await UserRepo.findByEmail(email)) {
    throw new ApiError(HTTP_STATUS.CONFLICT, 'An account with this email already exists.');
  }
  if (await UserRepo.existsByPhone(phone)) {
    throw new ApiError(HTTP_STATUS.CONFLICT, 'An account with this phone number already exists.');
  }

  const passwordHash = await bcrypt.hash(password, config.bcrypt.saltRounds);

  // No OTP / email verification step: the account is active immediately.
  const user = await UserRepo.create({
    fullName,
    email,
    phone,
    passwordHash,
    role,
    status:          'ACTIVE',
    isEmailVerified: true,
  });

  // Sign the user in straight away
  const { accessToken, refreshToken } = generateTokenPair(user);
  const hashedRefresh = await bcrypt.hash(refreshToken, 4);
  await UserRepo.addRefreshToken(user._id, hashedRefresh);
  await UserRepo.recordLogin(user._id);

  // Welcome email is best-effort and must never block registration
  sendWelcomeEmail(email, fullName, role).catch((err) => {
    logger.error(`Welcome email failed for ${email}: ${err.message}`);
  });

  logger.info(`New user registered: ${email} | Role: ${role}`);

  return {
    user:         user.toSafeObject(),
    accessToken,
    refreshToken,
  };
};

// â”€â”€â”€ login â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

const login = async ({ email, phone, password }) => {
  const INVALID_CREDENTIALS_MSG = 'Invalid email or password.';

  let user = phone
    ? await UserRepo.findByPhone(phone.replace(/^\+91/, ''), { withPassword: true })
    : await UserRepo.findByEmail(email, { withPassword: true });
  if (!user) {
    throw new ApiError(HTTP_STATUS.UNAUTHORIZED, INVALID_CREDENTIALS_MSG);
  }

  if (user.status === 'SUSPENDED') {
    throw new ApiError(HTTP_STATUS.FORBIDDEN, 'Your account has been suspended. Please contact support.');
  }
  if (user.status === 'INACTIVE') {
    throw new ApiError(HTTP_STATUS.FORBIDDEN, 'Your account is inactive. Please contact support.');
  }

  const isPasswordValid = await user.comparePassword(password);
  if (!isPasswordValid) {
    throw new ApiError(HTTP_STATUS.UNAUTHORIZED, INVALID_CREDENTIALS_MSG);
  }

  // Accounts created before OTP verification was removed may still be flagged
  // as unverified. A correct password is enough now, so activate them here.
  if (!user.isEmailVerified) {
    await UserRepo.activateAccount(user._id);
    user = (await UserRepo.findById(user._id)) || user;
  }

  // Issue tokens
  const { accessToken, refreshToken } = generateTokenPair(user);
  const hashedRefresh = await bcrypt.hash(refreshToken, 4);

  await UserRepo.addRefreshToken(user._id, hashedRefresh);
  await UserRepo.recordLogin(user._id);

  logger.info(`User logged in: ${email} | Role: ${user.role}`);

  return {
    user:         user.toSafeObject(),
    accessToken,
    refreshToken,
  };
};

// â”€â”€â”€ refreshTokens â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

const refreshTokens = async (incomingRefreshToken) => {
  if (!incomingRefreshToken) {
    throw new ApiError(HTTP_STATUS.UNAUTHORIZED, 'Refresh token not provided.');
  }

  let decoded;
  try {
    decoded = verifyToken(incomingRefreshToken, 'refresh');
  } catch {
    throw new ApiError(HTTP_STATUS.UNAUTHORIZED, 'Invalid or expired refresh token. Please log in again.');
  }

  const user = await UserRepo.findById(decoded.sub);
  if (!user) {
    throw new ApiError(HTTP_STATUS.UNAUTHORIZED, 'User not found. Please log in again.');
  }

  // Find matching hash
  const tokenRows = await UserRepo.getRefreshTokens(user._id);
  let matchRow = null;
  for (const row of tokenRows) {
    const matches = await bcrypt.compare(incomingRefreshToken, row.token_hash);
    if (matches) { matchRow = row; break; }
  }

  if (!matchRow) {
    // Token reuse detected â€” clear all sessions
    logger.warn(`[SECURITY] Refresh token reuse detected for user ${user._id}. Clearing all sessions.`);
    await UserRepo.clearAllRefreshTokens(user._id);
    throw new ApiError(
      HTTP_STATUS.UNAUTHORIZED,
      'Session invalid. All active sessions have been terminated for security. Please log in again.'
    );
  }

  // Rotate: remove old, add new
  const { accessToken, refreshToken: newRefreshToken } = generateTokenPair(user);
  const newHashedRefresh = await bcrypt.hash(newRefreshToken, 4);

  await UserRepo.removeRefreshTokenById(matchRow.id);
  await UserRepo.addRefreshToken(user._id, newHashedRefresh);

  logger.info(`Tokens rotated for user: ${user._id}`);

  return { accessToken, refreshToken: newRefreshToken };
};

// â”€â”€â”€ logout â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

const logout = async (userId, incomingRefreshToken) => {
  if (!incomingRefreshToken) {
    // No cookie â€” nothing to revoke, still succeeds
    logger.info(`User logged out (no cookie): ${userId}`);
    return;
  }

  const tokenRows = await UserRepo.getRefreshTokens(userId);
  for (const row of tokenRows) {
    const matches = await bcrypt.compare(incomingRefreshToken, row.token_hash);
    if (matches) {
      await UserRepo.removeRefreshTokenById(row.id);
      break;
    }
  }

  logger.info(`User logged out: ${userId}`);
};

// â”€â”€â”€ logoutAll â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

const logoutAll = async (userId) => {
  await UserRepo.clearAllRefreshTokens(userId);
  logger.info(`All sessions terminated for user: ${userId}`);
};

// â”€â”€â”€ getCurrentUser â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

const getCurrentUser = (user) => {
  const { toSafeUser } = require('../../utils/safeUser');
  return toSafeUser(user);
};

// â”€â”€â”€ forgotPassword â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

const forgotPassword = async ({ email }) => {
  const user = await UserRepo.findByEmail(email, { withPasswordOTP: true });

  // Return silently if not found
  if (!user) {return;}

  // Anti-spam: only allow new OTP if existing one has expired
  if (user.passwordResetOTP && !isOTPExpired(user.passwordResetOTPExpiry)) {
    const remainingMs  = new Date(user.passwordResetOTPExpiry) - new Date();
    const remainingMin = Math.ceil(remainingMs / 60000);
    throw new ApiError(
      HTTP_STATUS.TOO_MANY_REQUESTS,
      `A reset code was already sent. Please wait ${remainingMin} minute(s) before requesting a new one.`
    );
  }

  const otp       = generateOTP();
  const hashedOTP = await hashOTP(otp);

  await UserRepo.setPasswordResetOTP(user._id, {
    otpHash:   hashedOTP,
    otpExpiry: getOTPExpiry(),
  });

  const emailResult = await sendPasswordResetEmail(email, user.fullName, otp);
  if (!emailResult.success) {
    throw new ApiError(
      HTTP_STATUS.SERVICE_UNAVAILABLE,
      'Could not send password reset code. Check SMTP configuration and try again.'
    );
  }

  logger.info(`Password reset OTP sent to: ${email}`);
};

// â”€â”€â”€ resetPassword â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

const resetPassword = async ({ email, otp, newPassword }) => {
  const user = await UserRepo.findByEmail(email, { withPasswordOTP: true });

  if (!user) {
    throw new ApiError(HTTP_STATUS.BAD_REQUEST, 'Password reset failed. Please check your code and try again.');
  }
  if (!user.passwordResetOTP) {
    throw new ApiError(HTTP_STATUS.BAD_REQUEST, 'No password reset was requested. Please start the process again.');
  }

  if (isOTPLocked(user.otpLockedUntil)) {
    const remainingMs  = new Date(user.otpLockedUntil) - new Date();
    const remainingMin = Math.ceil(remainingMs / 60000);
    logger.warn(`[SECURITY] Password reset OTP blocked â€” account locked | user: ${user._id} | remaining: ${remainingMin}m`);
    throw new ApiError(
      HTTP_STATUS.TOO_MANY_REQUESTS,
      `Too many failed attempts. Please wait ${remainingMin} minute(s) before trying again.`
    );
  }

  if (isOTPExpired(user.passwordResetOTPExpiry)) {
    throw new ApiError(HTTP_STATUS.UNPROCESSABLE_ENTITY, 'Reset code has expired. Please request a new one.');
  }

  const isValid = await verifyOTP(otp, user.passwordResetOTP);

  if (!isValid) {
    const newAttempts = await UserRepo.incrementOTPAttempts(user._id, 'password_otp_attempts');
    const maxAttempts = config.otp.maxAttempts;

    if (newAttempts >= maxAttempts) {
      logger.warn(`[SECURITY] Password reset OTP brute-force threshold reached â€” account locked | user: ${user._id}`);
      throw new ApiError(
        HTTP_STATUS.TOO_MANY_REQUESTS,
        `Too many failed attempts. Your account is temporarily locked for ${config.otp.lockMinutes} minute(s).`
      );
    }
    throw new ApiError(
      HTTP_STATUS.BAD_REQUEST,
      `Invalid reset code. ${maxAttempts - newAttempts} attempt(s) remaining before temporary lockout.`
    );
  }

  // Valid â€” update password, clear everything, revoke all sessions
  const newPasswordHash = await bcrypt.hash(newPassword, config.bcrypt.saltRounds);
  await UserRepo.setNewPassword(user._id, newPasswordHash);

  logger.info(`Password reset successful for: ${email}`);
};

// â”€â”€â”€ changePassword â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

const changePassword = async (userId, { currentPassword, newPassword }) => {
  const user = await UserRepo.findById(userId, { withPassword: true });

  if (!user) {
    throw new ApiError(HTTP_STATUS.NOT_FOUND, 'User not found.');
  }

  const isCurrentValid = await user.comparePassword(currentPassword);
  if (!isCurrentValid) {
    throw new ApiError(HTTP_STATUS.BAD_REQUEST, 'Current password is incorrect.');
  }

  const newPasswordHash = await bcrypt.hash(newPassword, config.bcrypt.saltRounds);
  await UserRepo.setNewPassword(userId, newPasswordHash);

  logger.info(`Password changed for user: ${userId}`);
};

module.exports = {
  register,
  login,
  refreshTokens,
  logout,
  logoutAll,
  getCurrentUser,
  forgotPassword,
  resetPassword,
  changePassword,
  // Exported for testing â€” internal helpers still usable
  _isOTPLocked: isOTPLocked,
};

