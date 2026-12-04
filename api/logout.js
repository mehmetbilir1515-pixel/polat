'use strict';
const { makeCore } = require('./_lib/core');
const { getStore } = require('./_lib/store');

module.exports = async (req, res) => {
  res.setHeader('Cache-Control', 'no-store');
  if (req.method !== 'POST') { res.status(405).json({ error: 'Yalnızca POST.' }); return; }
  try {
    const body = typeof req.body === 'string' ? JSON.parse(req.body || '{}') : (req.body || {});
    const ip = String(req.headers['x-forwarded-for'] || req.socket?.remoteAddress || '?').split(',')[0].trim();
    const core = makeCore({ store: getStore() });
    const r = await core.logout({ ...body, ip });
    res.status(r.status).json(r.body);
  } catch (e) {
    res.status(500).json({ error: 'Sunucu hatası.' });
  }
};
