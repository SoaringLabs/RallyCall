import { serve } from '@hono/node-server';
import app from './routes.ts';

const hostname = process.env.HOST || '127.0.0.1';
serve({ fetch: app.fetch, hostname, port: Number(process.env.PORT || 4174) }, info => {
  console.log(`RallyCall listening on http://${hostname}:${info.port}`);
});
