// Importa el enrutador de Express
import { Router } from 'express';
// Importa el controlador de lugares
import { PlaceController } from '../controller/PlaceController';
// Importa middlewares de autenticación y autorización de roles
import { authMiddleware } from '../middleware/auth.middleware';
import { requireRoles } from '../middleware/role.middleware';

// Función para registrar y configurar las rutas CRUD de lugares del campus
export function createPlaceRoutes(placeController: PlaceController): Router {
  const router = Router();
  // Solo Administrador y Bienestar Universitario pueden crear, editar o eliminar espacios físicos
  const requireAdminOrBienestar = requireRoles('Admin', 'Bienestar');

  // Rutas en inglés (/places)
  router.get('/places', placeController.getAll);
  router.get('/places/:id', placeController.getById);
  router.post('/places', authMiddleware, requireAdminOrBienestar, placeController.create);
  router.put('/places/:id', authMiddleware, requireAdminOrBienestar, placeController.update);
  router.delete('/places/:id', authMiddleware, requireAdminOrBienestar, placeController.delete);

  // Alias en español (/lugares)
  router.get('/lugares', placeController.getAll);
  router.get('/lugares/:id', placeController.getById);
  router.post('/lugares', authMiddleware, requireAdminOrBienestar, placeController.create);
  router.put('/lugares/:id', authMiddleware, requireAdminOrBienestar, placeController.update);
  router.delete('/lugares/:id', authMiddleware, requireAdminOrBienestar, placeController.delete);

  return router;
}
