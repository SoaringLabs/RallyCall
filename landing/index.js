// Vercel traces this entry after tsc has compiled the JSX components.
import { Hono } from 'hono';
import routes from './dist/src/routes.js';

export default new Hono().route('/', routes);
