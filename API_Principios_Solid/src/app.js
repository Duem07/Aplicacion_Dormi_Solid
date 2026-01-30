import express from 'express';
import cors from 'cors';

import authRoutes from './auth/auth.routes.js';
import limpiezaRoutes from './routes/limpieza.routes.js';
import estudiatesRoutes from './routes/estudiantes.routes.js';
import cultosRoutes from './routes/cultos.routes.js';
import reportesRoutes from './routes/reportes.routes.js';
import amonestacionesRoutes from './routes/amonestaciones.routes.js';
import asistenciaRoutes from './routes/asistencia.routes.js';
import usuariosRoutes from './routes/usuarios.routes.js';
import dormitoriosRoutes from './routes/dormitorios.routes.js';
import configuracionRoutes from './routes/configuracion.routes.js'
 const app = express();

 //Middelwares
 app.use(cors());
 app.use(express.json());

 //Rutas
 app.use('/api/auth', authRoutes);
app.use('/api/limpieza', limpiezaRoutes);
app.use('/api/estudiantes', estudiatesRoutes);
app.use('/api/dormitorios', dormitoriosRoutes);
app.use('/api/cultos', cultosRoutes);
app.use('/api/reportes', reportesRoutes);   
app.use('/api/amonestaciones', amonestacionesRoutes);
app.use('/api/asistencia', asistenciaRoutes);
app.use('/api/usuarios', usuariosRoutes);
app.use('/api/configuracion', configuracionRoutes);

export default app;
