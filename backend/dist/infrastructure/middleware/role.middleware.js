"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.requireAuthorizedOrganizers = exports.requireAdmin = void 0;
exports.requireRoles = requireRoles;
// Fábrica de middleware que restringe el acceso según roles permitidos
function requireRoles(...allowedRoles) {
    // Retorna la función middleware de Express
    return (req, res, next) => {
        try {
            // Si no hay usuario en la petición, no está autenticado
            if (!req.user) {
                res.status(401).json({ error: 'No autenticado. Por favor inicia sesión.' });
                return;
            }
            // Obtiene el rol del usuario autenticado de forma segura (soporta rol o role)
            const userRole = req.user.rol || req.user.role || '';
            if (!userRole) {
                res.status(403).json({ error: 'Acceso denegado: El token no contiene un rol válido.' });
                return;
            }
            // Comprueba si el rol del usuario coincide con alguno de los permitidos
            const hasPermission = allowedRoles.some(role => role.toLowerCase() === String(userRole).toLowerCase());
            // Si el usuario no tiene los permisos requeridos
            if (!hasPermission) {
                // Retorna error 403 Forbidden con mensaje detallado
                res.status(403).json({
                    error: `Acceso restringido: Esta acción requiere uno de los siguientes roles: [${allowedRoles.join(', ')}]. Tu rol actual es: ${userRole}.`
                });
                return;
            }
            // Continúa con el siguiente middleware o controlador
            next();
        }
        catch (err) {
            console.error('[RoleMiddleware Error]', err);
            res.status(500).json({ error: 'Error interno al validar permisos.' });
        }
    };
}
// Middleware preconfigurado para requerir rol de Administrador
exports.requireAdmin = requireRoles('Admin');
// Middleware preconfigurado para requerir roles autorizados a crear/editar eventos
exports.requireAuthorizedOrganizers = requireRoles('Admin', 'Bienestar', 'Lider');
