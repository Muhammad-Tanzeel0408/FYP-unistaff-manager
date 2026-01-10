import * as nodemailer from 'nodemailer';

let transporter: nodemailer.Transporter | null = null;

const getTransporter = (): nodemailer.Transporter | null => {
  if (transporter) {
    return transporter;
  }

  const smtpHost = process.env.SMTP_HOST;
  const smtpPort = process.env.SMTP_PORT;
  const smtpUser = process.env.SMTP_USER;
  const smtpPass = process.env.SMTP_PASS;

  if (smtpHost && smtpUser && smtpPass) {
    transporter = nodemailer.createTransport({
      host: smtpHost,
      port: parseInt(smtpPort || '587'),
      secure: false,
      auth: {
        user: smtpUser,
        pass: smtpPass,
      },
    });
  } else {
    console.warn('SMTP not configured. Email sending will be logged to console.');
  }

  return transporter;
};

export const sendOtpEmail = async (email: string, otp: string): Promise<void> => {
  const emailTransporter = getTransporter();
  const subject = 'Password Reset OTP';
  const text = `Your OTP for password reset is: ${otp}\n\nThis OTP will expire in 10 minutes.`;
  const html = `
    <div>
      <h2>Password Reset OTP</h2>
      <p>Your OTP for password reset is: <strong>${otp}</strong></p>
      <p>This OTP will expire in 10 minutes.</p>
    </div>
  `;

  if (emailTransporter) {
    try {
      await emailTransporter.sendMail({
        from: process.env.SMTP_USER,
        to: email,
        subject,
        text,
        html,
      });
    } catch (error) {
      console.error('Failed to send email:', error);
      throw error;
    }
  } else {
    console.log('Email would be sent:', { to: email, subject, text });
  }
};

