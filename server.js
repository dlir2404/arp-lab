const http = require('http');

const USERS = {
  'Bearer api-key-larry-2024': { name: 'larry', role: 'admin' },
  'Bearer api-key-guest-001':  { name: 'guest', role: 'viewer' },
};

const server = http.createServer((req, res) => {
  const auth  = req.headers['authorization'] || '';
  const user  = USERS[auth];
  const ts    = new Date().toISOString();

  console.log(`[${ts}] ${req.method} ${req.url}  auth="${auth}"`);

  res.setHeader('Content-Type', 'application/json');

  if (req.url === '/api/profile') {
    if (!user) {
      res.writeHead(401);
      return res.end(JSON.stringify({ error: 'Unauthorized' }));
    }
    res.writeHead(200);
    return res.end(JSON.stringify({
      user:    user.name,
      role:    user.role,
      token:   auth.replace('Bearer ', ''),
      balance: 99_000_000,
      secret:  'internal-signing-key-do-not-share',
    }));
  }

  if (req.url === '/health') {
    res.writeHead(200);
    return res.end(JSON.stringify({ status: 'ok', ts }));
  }

  res.writeHead(404);
  res.end(JSON.stringify({ error: 'Not found' }));
});

server.listen(3000, '0.0.0.0', () =>
  console.log('🟢  API server listening on :3000')
);
