import { Router } from 'express';
import { authMiddleware, requireRole } from '../middleware/auth.js';

const router = Router();

// In-memory settings (can be moved to DB later)
let appSettings = {
  companyName: 'Cabinet SecDiarra',
  companyEmail: 'contact@secdiarra.com',
  companyPhone: '',
  companyAddress: '',
  currency: 'XOF',
  language: 'fr',
  timezone: 'Africa/Dakar',
};

router.use(authMiddleware);

router.get('/', (req, res) => {
  res.json({ settings: appSettings });
});

router.patch('/', requireRole('admin'), (req, res) => {
  appSettings = { ...appSettings, ...req.body };
  res.json({ settings: appSettings });
});

export default router;
