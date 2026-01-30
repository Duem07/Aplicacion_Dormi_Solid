import bcrypt from 'bcryptjs';

export class AuthService {
    // INYECCIÓN: Recibimos el repositorio y el servicio externo
    constructor(authRepository, schoolService) {
        this.authRepository = authRepository;
        this.schoolService = schoolService;
    }

    // --- LOGIN ---
    async login(usuarioID, password) {
        const user = await this.authRepository.findUserById(usuarioID);
        
        // Regla de Negocio 1: El usuario debe existir
        if (!user) throw new Error('Usuario no encontrado');

        // Regla de Negocio 2: Seguridad de contraseña
        // Verificamos si la contraseña en BD es un hash de bcrypt (empieza con $2b$)
        if (!user.Password || !user.Password.startsWith('$2b$')) {
            // Nota: Podrías permitir texto plano temporalmente si estás migrando, 
            // pero por seguridad es mejor bloquearlo o forzar un reset.
            throw new Error('Error de seguridad: Contraseña no encriptada o inválida');
        }

        const isMatch = await bcrypt.compare(password, user.Password);
        if (!isMatch) throw new Error('Contraseña incorrecta');

        // Eliminamos el password del objeto antes de devolverlo al frontend
        delete user.Password;
        return user;
    }

    // --- REGISTER ---
    async register(userData) {
        // Regla 1: No duplicados
        const existingUser = await this.authRepository.findUserById(userData.usuarioID);
        if (existingUser) {
            throw new Error('El usuario ya está registrado');
        }

        // Regla 2: Validar con API externa
        if (userData.idRol === 3) {
            const student = await this.schoolService.getStudentData(userData.usuarioID);
            if (!student) throw new Error('Matrícula no encontrada en sistema escolar');
            
            const residencia = (student.RESIDENCIA || "").toUpperCase().trim();
            if (residencia !== 'INTERNO') throw new Error(`Acceso denegado: Eres ${residencia}`);
        } else if (userData.idRol === 1 || userData.idRol === 2) {
            const employee = await this.schoolService.getEmployeeData(userData.usuarioID);
            if (!employee) throw new Error('Empleado no encontrado');
        }

        // Regla 3: Encriptar Contraseña
        const salt = await bcrypt.genSalt(10);
        const hash = await bcrypt.hash(userData.password, salt);

        // Guardar usando el repositorio (enviamos el hash, no la pass plana)
        return await this.authRepository.createUser(userData, hash);
    }

    // --- MÉTODOS AUXILIARES ---

    // 1. BUSCAR EN API EXTERNA (Proxy)
    async searchInSchoolApi(id) {
        // Intenta buscar como estudiante
        let data = await this.schoolService.getStudentData(id);
        
        // Si no encuentra, intenta como empleado
        if (!data) {
            data = await this.schoolService.getEmployeeData(id);
        }
        
        return data; // Retorna null si no encuentra nada, o el objeto JSON si sí.
    }

    // 2. VALIDAR SI TIENE PERMISO PARA REGISTRARSE
    async checkAccess(id, rol) {
        // 1. Validar que NO exista ya en tu base de datos local (SQL Server)
        const existingUser = await this.authRepository.findUserById(id);
        if (existingUser) {
            throw new Error('Este usuario ya se encuentra registrado en la aplicación.');
        }

        // 2. VALIDACIÓN ESPECÍFICA PARA EMPLEADOS (Preceptores/Monitores)
        if (rol === 1 || rol === 2) { 
            // Buscamos datos frescos en la API de la Escuela para ver su departamento real
            const employee = await this.schoolService.getEmployeeData(id);
            
            if (!employee) {
                throw new Error('Empleado no encontrado en el sistema escolar.');
            }

            // Validación de departamento
            const depto = (employee.DEPARTAMENTO || '').toUpperCase().trim();
            const departamentosPermitidos = ['H.V.N.U', 'H.V.N.M', 'H.S.V.U', 'H.S.N.M'];

            if (!departamentosPermitidos.includes(depto)) {
                throw new Error(`Acceso denegado. Tu departamento (${depto}) no tiene acceso a esta App.`);
            }
        }

        // 3. VALIDACIÓN PARA ESTUDIANTES
        if (rol === 3) {
            const student = await this.schoolService.getStudentData(id);
            if (!student) throw new Error("Estudiante no encontrado"); // Por si acaso

            const residencia = (student.RESIDENCIA || '').toUpperCase().trim();
            
            if (residencia !== 'INTERNO') {
                 throw new Error(`Acceso denegado. Solo alumnos INTERNOS pueden registrarse (Tú eres: ${residencia}).`);
            }
        }

        return true;
    }
}