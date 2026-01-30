import sql from 'mssql';
import { getConnection } from '../db/db.js'; // Asegúrate de que la ruta a tu db.js sea correcta

export class AuthRepository {
    
    // Buscar usuario (SELECT)
    async findUserById(usuarioID) {
        const pool = await getConnection();
        const result = await pool.request()
            .input('UsuarioID', sql.VarChar(20), usuarioID)
            .query(`
                SELECT U.UsuarioID, U.Password, U.IdRol,
                       COALESCE(E.NombreCompleto, P.NombreCompleto) AS NombreCompleto,
                       COALESCE(E.Correo, P.Correo) AS Correo,
                       E.Carrera,
                       ISNULL(E.IdCuarto, 0) AS IdCuarto,
                       ISNULL(E.IdPasillo, 0) AS IdPasillo,
                       ISNULL(COALESCE(E.IdDormitorio, P.IdDormitorio), 0) AS IdDormitorio
                FROM Usuarios U
                LEFT JOIN Estudiantes E ON U.UsuarioID = E.Matricula 
                LEFT JOIN Preceptores P ON U.UsuarioID = P.ClaveEmpleado
                WHERE U.UsuarioID = @UsuarioID
            `);
        return result.recordset[0];
    }

    // Crear usuario (INSERT CON TRANSACCIÓN)
    async createUser(user, hash) {
        const pool = await getConnection();
        const transaction = new sql.Transaction(pool);
        
        try {
            await transaction.begin(); // Iniciamos transacción

            // 1. Insertar en tabla Usuarios (Credenciales)
            await transaction.request()
                .input('UsuarioID', sql.VarChar(20), user.usuarioID)
                .input('Password', sql.VarChar(255), hash) // Guardamos el HASH
                .input('IdRol', sql.Int, user.idRol)
                .query(`
                    INSERT INTO Usuarios (UsuarioID, Password, IdRol, FechaRegistro) 
                    VALUES (@UsuarioID, @Password, @IdRol, GETDATE())
                `);

            // 2. Insertar en tabla de Perfil (Estudiantes o Preceptores)
            if (user.idRol === 3) { // Estudiante
                await transaction.request()
                    .input('Matricula', sql.VarChar(20), user.usuarioID)
                    .input('Nombre', sql.VarChar(150), user.nombreCompleto)
                    .input('Carrera', sql.VarChar(100), user.carrera)
                    .input('Correo', sql.VarChar(100), user.correo)
                    .query(`
                        IF NOT EXISTS (SELECT * FROM Estudiantes WHERE Matricula = @Matricula) 
                        INSERT INTO Estudiantes (Matricula, NombreCompleto, Carrera, Correo) 
                        VALUES (@Matricula, @Nombre, @Carrera, @Correo)
                    `);
            } else if (user.idRol === 1 || user.idRol === 2) { // Preceptor o Monitor
                await transaction.request()
                    .input('Clave', sql.VarChar(20), user.usuarioID)
                    .input('Nombre', sql.VarChar(150), user.nombreCompleto)
                    .input('Correo', sql.VarChar(100), user.correo)
                    // Nota: Asumimos que Preceptores y Monitores van a la misma tabla o ajusta según tu BD
                    .query(`
                        IF NOT EXISTS (SELECT * FROM Preceptores WHERE ClaveEmpleado = @Clave) 
                        INSERT INTO Preceptores (ClaveEmpleado, NombreCompleto, Correo) 
                        VALUES (@Clave, @Nombre, @Correo)
                    `);
            }

            await transaction.commit(); // Confirmamos cambios
            return { success: true };
            
        } catch (error) {
            await transaction.rollback(); // Si falla algo, deshacemos todo
            console.error("Error en createUser transaction:", error);
            throw error; // Re-lanzamos el error para que lo atrape el controller
        }
    }
}