"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.UserDomainRule = void 0;
// Clase de reglas de negocio para el dominio de usuarios
class UserDomainRule {
    // Comprueba si un usuario o rol corresponde al perfil Administrador
    static isAdmin(roleOrUser) {
        // Normaliza la extracción del rol de forma segura
        const role = typeof roleOrUser === 'string' ? roleOrUser : (roleOrUser?.rol || roleOrUser?.role || '');
        // Compara en minúsculas para evitar discrepancias
        return String(role).toLowerCase() === 'admin';
    }
    // Verifica si un usuario tiene autorización para modificar o eliminar un evento
    static isAuthorizedToManageEvent(user, event) {
        // El Administrador tiene permiso universal sobre cualquier evento
        if (this.isAdmin(user.rol || user.role || 'Lider')) {
            return true;
        }
        // Otros roles solo pueden gestionar eventos donde sean el responsable
        const currentUserId = user?.id_usuario || user?.id;
        return Number(event.id_responsable) === Number(currentUserId);
    }
}
exports.UserDomainRule = UserDomainRule;
