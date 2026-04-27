import nodemailer from "nodemailer";
import dotenv from "dotenv";

dotenv.config();

// Gmail SMTP Configuration
// Sender: bksekandri@gmail.com
// Requires Gmail App Password (NOT regular password)
const transporter = nodemailer.createTransport({
  service: "gmail",
  auth: {
    user: process.env.EMAIL_USER || "bksekandri@gmail.com",
    pass: process.env.EMAIL_PASSWORD || "",
  },
});

// Verify connection on startup
transporter.verify((error) => {
  if (error) {
    console.error("❌ Email transporter error:", error.message);
  } else {
    console.log("✅ Email transporter siap mengirim email");
  }
});

export const sendEmail = async ({ to, subject, html }) => {
  const mailOptions = {
    from: `"SIBK - Sistem Bimbingan Konseling" <${process.env.EMAIL_USER || "bksekandri@gmail.com"}>`,
    to,
    subject,
    html,
  };

  const info = await transporter.sendMail(mailOptions);
  console.log("📧 Email terkirim:", info.messageId);
  return info;
};

export default transporter;
