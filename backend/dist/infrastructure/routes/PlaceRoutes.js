"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.createPlaceRoutes = createPlaceRoutes;
// Importa el enrutador de Express
const express_1 = require("express");
// Importa middlewares de autenticación y autorización de roles
const auth_middleware_1 = require("../middleware/auth.middleware");
const role_middleware_1 = require("../middleware/role.middleware");
// Función para registrar y configurar las rutas CRUD de lugares del campus
function createPlaceRoutes(placeController) {
    const router = (0, express_1.Router)();
    // Solo Administrador y Bienestar Universitario pueden crear, editar o eliminar espacios físicos
    const requireAdminOrBienestar = (0, role_middleware_1.requireRoles)('Admin', 'Bienestar');
    // Rutas en inglés (/places)
    router.get('/places', placeController.getAll);
    router.get('/places/:id', placeController.getById);
    router.post('/places', auth_middleware_1.authMiddleware, requireAdminOrBienestar, placeController.create);
    router.put('/places/:id', auth_middleware_1.authMiddleware, requireAdminOrBienestar, placeController.update);
    router.delete('/places/:id', auth_middleware_1.authMiddleware, requireAdminOrBienestar, placeController.delete);
    // Alias en español (/lugares)
    router.get('/lugares', placeController.getAll);
    router.get('/lugares/:id', placeController.getById);
    router.post('/lugares', auth_middleware_1.authMiddleware, requireAdminOrBienestar, placeController.create);
    router.put('/lugares/:id', auth_middleware_1.authMiddleware, requireAdminOrBienestar, placeController.update);
    router.delete('/lugares/:id', auth_middleware_1.authMiddleware, requireAdminOrBienestar, placeController.delete);
    return router;
}
