const express = require('express');
const app = express();
const port = process.env.APP_PORT || 3000;
app.get('/', (_req, res) => res.send('Node.js Sample — Air-Gap Platform'));
app.get('/healthz', (_req, res) => res.status(200).send('ok'));
app.listen(port, () => console.log(`listening on ${port}`));
