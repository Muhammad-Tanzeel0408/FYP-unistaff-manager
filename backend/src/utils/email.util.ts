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

  console.log('SMTP Config:', {
    host: smtpHost,
    port: smtpPort,
    user: smtpUser,
    passLength: smtpPass?.length || 0
  });

  if (smtpHost && smtpUser && smtpPass) {
    const port = parseInt(smtpPort || '587');
    transporter = nodemailer.createTransport({
      host: smtpHost,
      port: port,
      secure: port === 465, // true for 465, false for other ports
      auth: {
        user: smtpUser,
        pass: smtpPass,
      },
      tls: {
        rejectUnauthorized: false
      },
      // Add debug logging
      debug: process.env.NODE_ENV === 'development',
      logger: process.env.NODE_ENV === 'development'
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
      // Verify connection before sending
      await emailTransporter.verify();
      
      await emailTransporter.sendMail({
        from: process.env.SMTP_USER,
        to: email,
        subject,
        text,
        html,
      });
      
      console.log(`OTP email sent successfully to ${email}`);
    } catch (error) {
      console.error('Failed to send email:', error);
      throw error;
    }
  } else {
    console.log('Email would be sent:', { to: email, subject, text });
  }
};

