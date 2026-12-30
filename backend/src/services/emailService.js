import nodemailer from 'nodemailer';
import config from '../config/index.js';

let transporter = null;

const getTransporter = () => {
  if (!transporter && config.email.host && config.email.user && config.email.pass) {
    transporter = nodemailer.createTransport({
      host: config.email.host,
      port: config.email.port,
      secure: config.email.port === 465,
      auth: {
        user: config.email.user,
        pass: config.email.pass,
      },
    });
  }
  return transporter;
};

export const sendTrainingNotificationEmail = async (employeeEmail, employeeName, trainingData) => {
  const transporterInstance = getTransporter();

  if (!transporterInstance) {
    console.warn('Email service not configured. Skipping email notification.');
    return { success: false, reason: 'Email service not configured' };
  }

  const { intitule, date, organisme, dureeJours } = trainingData;
  const formattedDate = new Date(date).toLocaleDateString('fr-FR', {
    weekday: 'long',
    year: 'numeric',
    month: 'long',
    day: 'numeric',
  });

  const htmlContent = `
    <!DOCTYPE html>
    <html>
    <head>
      <meta charset="utf-8">
      <style>
        body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; }
        .container { max-width: 600px; margin: 0 auto; padding: 20px; }
        .header { background-color: #580000; color: white; padding: 20px; text-align: center; border-radius: 8px 8px 0 0; }
        .content { background-color: #f9f9f9; padding: 20px; border-radius: 0 0 8px 8px; }
        .details { background-color: white; padding: 15px; border-radius: 8px; margin: 15px 0; }
        .detail-row { display: flex; margin-bottom: 8px; }
        .detail-label { font-weight: bold; width: 150px; color: #580000; }
        .detail-value { flex: 1; }
        .footer { text-align: center; margin-top: 20px; color: #666; font-size: 12px; }
      </style>
    </head>
    <body>
      <div class="container">
        <div class="header">
          <h1>Nouvelle formation programmée</h1>
        </div>
        <div class="content">
          <p>Bonjour <strong>${employeeName}</strong>,</p>
          <p>Vous avez été inscrit(e) à une nouvelle formation. Voici les détails :</p>

          <div class="details">
            <div class="detail-row">
              <span class="detail-label">Formation :</span>
              <span class="detail-value">${intitule}</span>
            </div>
            <div class="detail-row">
              <span class="detail-label">Date :</span>
              <span class="detail-value">${formattedDate}</span>
            </div>
            <div class="detail-row">
              <span class="detail-label">Organisme/Lieu :</span>
              <span class="detail-value">${organisme}</span>
            </div>
            <div class="detail-row">
              <span class="detail-label">Durée :</span>
              <span class="detail-value">${dureeJours} jour(s)</span>
            </div>
          </div>

          <p>Merci de vous présenter à l'heure indiquée. Pour toute question, contactez votre responsable ou le service RH.</p>

          <div class="footer">
            <p>Ceci est un email automatique, merci de ne pas y répondre.<br>
            SGE Secdiarra - Système de Gestion des Employés</p>
          </div>
        </div>
      </div>
    </body>
    </html>
  `;

  const textContent = `
    Nouvelle formation programmée

    Bonjour ${employeeName},

    Vous avez été inscrit(e) à une nouvelle formation :

    Formation : ${intitule}
    Date : ${formattedDate}
    Organisme/Lieu : ${organisme}
    Durée : ${dureeJours} jour(s)

    Merci de vous présenter à l'heure indiquée.

    ---
    SGE Secdiarra - Système de Gestion des Employés
  `;

  try {
    const info = await transporterInstance.sendMail({
      from: config.email.from,
      to: employeeEmail,
      subject: `Nouvelle formation : ${intitule}`,
      text: textContent,
      html: htmlContent,
    });

    console.log(`Training notification email sent to ${employeeEmail}: ${info.messageId}`);
    return { success: true, messageId: info.messageId };
  } catch (error) {
    console.error(`Failed to send training notification email to ${employeeEmail}:`, error);
    return { success: false, error: error.message };
  }
};

export const sendTrainingUpdateNotificationEmail = async (employeeEmail, employeeName, trainingData, isCancellation = false) => {
  const transporterInstance = getTransporter();

  if (!transporterInstance) {
    console.warn('Email service not configured. Skipping email notification.');
    return { success: false, reason: 'Email service not configured' };
  }

  const { intitule, date, organisme, dureeJours, statut } = trainingData;
  const formattedDate = new Date(date).toLocaleDateString('fr-FR', {
    weekday: 'long',
    year: 'numeric',
    month: 'long',
    day: 'numeric',
  });

  const subject = isCancellation
    ? `Annulation de formation : ${intitule}`
    : `Mise à jour de formation : ${intitule}`;

  const statusText = isCancellation
    ? 'annulée'
    : (statut === 'annulée' ? 'annulée' : 'modifiée');

  const htmlContent = `
    <!DOCTYPE html>
    <html>
    <head>
      <meta charset="utf-8">
      <style>
        body { font-family: Arial, sans-serif; line-height: 1.6; color: #333; }
        .container { max-width: 600px; margin: 0 auto; padding: 20px; }
        .header { background-color: ${isCancellation ? '#dc3545' : '#580000'}; color: white; padding: 20px; text-align: center; border-radius: 8px 8px 0 0; }
        .content { background-color: #f9f9f9; padding: 20px; border-radius: 0 0 8px 8px; }
        .details { background-color: white; padding: 15px; border-radius: 8px; margin: 15px 0; }
        .detail-row { display: flex; margin-bottom: 8px; }
        .detail-label { font-weight: bold; width: 150px; color: ${isCancellation ? '#dc3545' : '#580000'}; }
        .detail-value { flex: 1; }
        .status-badge { display: inline-block; padding: 4px 12px; border-radius: 20px; background-color: ${isCancellation ? '#dc3545' : '#ffc107'}; color: ${isCancellation ? 'white' : '#333'}; font-weight: bold; }
        .footer { text-align: center; margin-top: 20px; color: #666; font-size: 12px; }
      </style>
    </head>
    <body>
      <div class="container">
        <div class="header">
          <h1>${isCancellation ? 'Formation annulée' : 'Formation modifiée'}</h1>
        </div>
        <div class="content">
          <p>Bonjour <strong>${employeeName}</strong>,</p>
          <p>La formation ci-dessous a été <span class="status-badge">${statusText}</span> :</p>

          <div class="details">
            <div class="detail-row">
              <span class="detail-label">Formation :</span>
              <span class="detail-value">${intitule}</span>
            </div>
            <div class="detail-row">
              <span class="detail-label">Date :</span>
              <span class="detail-value">${formattedDate}</span>
            </div>
            <div class="detail-row">
              <span class="detail-label">Organisme/Lieu :</span>
              <span class="detail-value">${organisme}</span>
            </div>
            <div class="detail-row">
              <span class="detail-label">Durée :</span>
              <span class="detail-value">${dureeJours} jour(s)</span>
            </div>
            <div class="detail-row">
              <span class="detail-label">Statut :</span>
              <span class="detail-value"><span class="status-badge">${statut || 'programmée'}</span></span>
            </div>
          </div>

          <p>${isCancellation ? 'Cette formation a été annulée.' : 'Merci de prendre note de ces changements.'}</p>

          <div class="footer">
            <p>Ceci est un email automatique, merci de ne pas y répondre.<br>
            SGE Secdiarra - Système de Gestion des Employés</p>
          </div>
        </div>
      </div>
    </body>
    </html>
  `;

  const textContent = `
    ${isCancellation ? 'Annulation' : 'Mise à jour'} de formation : ${intitule}

    Bonjour ${employeeName},

    La formation ci-dessous a été ${statusText} :

    Formation : ${intitule}
    Date : ${formattedDate}
    Organisme/Lieu : ${organisme}
    Durée : ${dureeJours} jour(s)
    Statut : ${statut || 'programmée'}

    ${isCancellation ? 'Cette formation a été annulée.' : 'Merci de prendre note de ces changements.'}

    ---
    SGE Secdiarra - Système de Gestion des Employés
  `;

  try {
    const info = await transporterInstance.sendMail({
      from: config.email.from,
      to: employeeEmail,
      subject,
      text: textContent,
      html: htmlContent,
    });

    console.log(`${isCancellation ? 'Cancellation' : 'Update'} training notification email sent to ${employeeEmail}: ${info.messageId}`);
    return { success: true, messageId: info.messageId };
  } catch (error) {
    console.error(`Failed to send ${isCancellation ? 'cancellation' : 'update'} training notification email to ${employeeEmail}:`, error);
    return { success: false, error: error.message };
  }
};

export default {
  sendTrainingNotificationEmail,
  sendTrainingUpdateNotificationEmail,
};