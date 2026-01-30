export class AuthController {
    constructor(authService) {
        this.authService = authService;
    }

    login = async (req, res) => {
        try {
            console.log(`[Controller] Login para: ${req.body.usuarioID}`);
            const user = await this.authService.login(req.body.usuarioID, req.body.password);
            res.json({ success: true, data: user });
        } catch (error) {
            // Manejo de errores HTTP
            const status = error.message.includes('encontrado') || error.message.includes('incorrecta') ? 401 : 500;
            res.status(status).json({ success: false, message: error.message });
        }
    };

    register = async (req, res) => {
        try {
            console.log(`[Controller] Registro para: ${req.body.usuarioID}`);
            await this.authService.register(req.body);
            res.status(201).json({ success: true, message: 'Registro exitoso' });
        } catch (error) {
            res.status(400).json({ success: false, message: error.message });
        }
    };

    searchUser = async (req, res) => {
        try {
            const { id } = req.params;
            const data = await this.authService.searchInSchoolApi(id);
            
            if (!data) {
                return res.status(404).json({ success: false, message: 'Usuario no encontrado en la API escolar.' });
            }
            res.json({ success: true, data: data });
        } catch (error) {
            res.status(500).json({ success: false, message: error.message });
        }
    };

    checkAccess = async (req, res) => {
        try {
            const { id, rol } = req.body;
            await this.authService.checkAccess(id, rol);
            res.json({ success: true, message: 'Acceso permitido' });
        } catch (error) {
            // Si el servicio lanza error (ej. ya registrado), devolvemos success: false
            res.json({ success: false, message: error.message });
        }
    };
}
