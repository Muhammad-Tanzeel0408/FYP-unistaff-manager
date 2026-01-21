import jwt, { SignOptions } from 'jsonwebtoken';

export interface TokenPayload {
  sub: number;
  role: string;
}

export const generateAccessToken = (payload: TokenPayload): string => {
  const secret = process.env.JWT_ACCESS_TOKEN_SECRET;
  const expiresIn = process.env.JWT_ACCESS_TOKEN_EXPIRES || '30d';

  if (!secret) {
    throw new Error('JWT_ACCESS_TOKEN_SECRET not configured');
  }

  return jwt.sign(payload, secret, { expiresIn: expiresIn as SignOptions['expiresIn'] });
};

export const generateRefreshToken = (payload: TokenPayload): string => {
  const secret = process.env.JWT_REFRESH_TOKEN_SECRET;
  const expiresIn = process.env.JWT_REFRESH_EXPIRES || '30d';

  if (!secret) {
    throw new Error('JWT_REFRESH_TOKEN_SECRET not configured');
  }

  return jwt.sign(payload, secret, { expiresIn: expiresIn as SignOptions['expiresIn'] });
};

export const verifyToken = (
  token: string,
  secret: string,
): TokenPayload => {
  const decoded = jwt.verify(token, secret);
  if (typeof decoded === 'string' || !decoded || typeof decoded !== 'object') {
    throw new Error('Invalid token payload');
  }
  const payload = decoded as jwt.JwtPayload & TokenPayload;
  if (!payload.sub || !payload.role || typeof payload.sub !== 'number') {
    throw new Error('Invalid token payload');
  }
  return payload;
};

