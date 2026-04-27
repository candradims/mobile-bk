// JWT Configuration
export const jwtConfig = {
  // Secret key untuk sign JWT token - di production gunakan environment variable
  secret: process.env.JWT_SECRET || "sibk_jwt_secret_key_2026_very_secure",

  // Token expiry time
  expiresIn: "24h", // Token valid selama 24 jam

  // Refresh token expiry
  refreshExpiresIn: "7d", // Refresh token valid selama 7 hari
};
