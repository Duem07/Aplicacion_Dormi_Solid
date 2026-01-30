import { Router } from 'express';
const router = Router();

// Importamos las Clases
import { AuthRepository } from './auth.repository.js';
import { SchoolService } from './school.service.js';
import { AuthService } from './auth.service.js';
import { AuthController } from './auth.controller.js';


// INYECCIÓN DE DEPENDENCIAS (DIP) 
const repository = new AuthRepository();
const schoolService = new SchoolService();
const service = new AuthService(repository, schoolService);
const controller = new AuthController(service);

//Endpoints
router.post('/login', controller.login);
router.post('/register', controller.register);
router.get('/check-student/:id', controller.searchUser); // Para el paso "BUSCAR"
router.post('/check-access', controller.checkAccess);    // Para validar si ya existe
export default router;