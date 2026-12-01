// Importa express y el tipo Application
import express, { Application } from 'express';
// Importa middleware cors para permitir peticiones cross-origin
import cors from 'cors';
// Importa las variables de entorno validadas
import envs from '../config/environment-vars';

// Importa el adaptador de usuarios para PostgreSQL
import { UserAdapter } from '../adapter/UserAdapter';
// Importa el adaptador de lugares para PostgreSQL
import { PlaceAdapter } from '../adapter/PlaceAdapter';
// Importa el adaptador de archivos adjuntos
import { AttachmentAdapter } from '../adapter/AttachmentAdapter';
// Importa el adaptador de eventos para PostgreSQL
import { EventAdapter } from '../adapter/EventAdapter';
// Importa el adaptador de recursos públicos
import { ResourceAdapter } from '../adapter/ResourceAdapter';

// Importa el caso de uso para obtener todos los eventos
import { GetEventsUseCase } from '../../application/use-cases/events/GetEventsUseCase';
// Importa el caso de uso para consultar un evento por ID
import { GetEventByIdUseCase } from '../../application/use-cases/events/GetEventByIdUseCase';
// Importa el caso de uso para crear eventos
import { CreateEventUseCase } from '../../application/use-cases/events/CreateEventUseCase';
// Importa el caso de uso para actualizar eventos
import { UpdateEventUseCase } from '../../application/use-cases/events/UpdateEventUseCase';
// Importa el caso de uso para eliminar eventos
import { DeleteEventUseCase } from '../../application/use-cases/events/DeleteEventUseCase';

// Importa el caso de uso para listar usuarios
import { ListUsersUseCase } from '../../application/use-cases/users/ListUsersUseCase';
// Importa el caso de uso para registrar usuarios
import { CreateUserUseCase } from '../../application/use-cases/users/CreateUserUseCase';
// Importa el caso de uso para actualizar usuarios
import { UpdateUserUseCase } from '../../application/use-cases/users/UpdateUserUseCase';
// Importa el caso de uso para cambiar estado de usuario
import { ToggleUserStatusUseCase } from '../../application/use-cases/users/ToggleUserStatusUseCase';

import path from 'path';
// Importa los casos de uso para catálogo de lugares
import { GetPlacesUseCase } from '../../application/use-cases/places/GetPlacesUseCase';
import { CreatePlaceUseCase } from '../../application/use-cases/places/CreatePlaceUseCase';
import { UpdatePlaceUseCase } from '../../application/use-cases/places/UpdatePlaceUseCase';
import { DeletePlaceUseCase } from '../../application/use-cases/places/DeletePlaceUseCase';
// Importa el caso de uso para consultar recursos públicos
import { GetResourcesUseCase } from '../../application/use-cases/resources/GetResourcesUseCase';
// Importa el caso de uso para crear recursos públicos
import { CreateResourceUseCase } from '../../application/use-cases/resources/CreateResourceUseCase';

// Importa el controlador HTTP de usuarios
import { UserController } from '../controller/UserController';
// Importa el controlador HTTP de eventos
import { EventController } from '../controller/EventController';
// Importa el controlador HTTP de lugares
import { PlaceController } from '../controller/PlaceController';
// Importa el controlador HTTP de recursos públicos
import { ResourceController } from '../controller/ResourceController';

// Importa la función constructora de rutas de usuarios
import { createUserRoutes } from '../routes/UserRoutes';
// Importa la función constructora de rutas de eventos
import { createEventRoutes } from '../routes/EventRoutes';
// Importa la función constructora de rutas de lugares
import { createPlaceRoutes } from '../routes/PlaceRoutes';
// Importa la función constructora de rutas de recursos públicos
import { createResourceRoutes } from '../routes/ResourceRoutes';
// Importa el adaptador de citas de atención psicológica
import { PsychologyAdapter } from '../adapter/PsychologyAdapter';
// Importa los casos de uso del módulo de psicología
import { GetPsychologyMeetingsUseCase } from '../../application/use-cases/psychology/GetPsychologyMeetingsUseCase';
import { GetPsychologyMeetingByIdUseCase } from '../../application/use-cases/psychology/GetPsychologyMeetingByIdUseCase';
import { BookPsychologyMeetingUseCase } from '../../application/use-cases/psychology/BookPsychologyMeetingUseCase';
import { UpdatePsychologyMeetingUseCase } from '../../application/use-cases/psychology/UpdatePsychologyMeetingUseCase';
import { DeletePsychologyMeetingUseCase } from '../../application/use-cases/psychology/DeletePsychologyMeetingUseCase';
import { GetPsychologistsUseCase } from '../../application/use-cases/psychology/GetPsychologistsUseCase';
// Importa el controlador de psicología
import { PsychologyController } from '../controller/PsychologyController';
// Importa las rutas del módulo de psicología
import { createPsychologyRoutes } from '../routes/PsychologyRoutes';

// Función principal que ensambla y configura la aplicación Express
export function createApp(): Application {
  // Crea la instancia de la aplicación Express
  const app: Application = express();

  // Configura el middleware CORS con origen permitido y credenciales
  app.use(cors({
    origin: envs.CORS_ORIGIN || '*',
    credentials: true
  }));
  // Configura el parser para interpretar cuerpos de petición en formato JSON
  app.use(express.json());

  // Sirve la carpeta de archivos subidos localmente de forma estática
  app.use('/uploads', express.static(path.resolve(process.cwd(), 'uploads')));

  // Instancia el adaptador de persistencia de usuarios
  const userAdapter = new UserAdapter();
  // Instancia el adaptador de persistencia de lugares
  const placeAdapter = new PlaceAdapter();
  // Instancia el adaptador de archivos adjuntos
  const attachmentAdapter = new AttachmentAdapter();
  // Instancia el adaptador de eventos con sus dependencias
  const eventAdapter = new EventAdapter(placeAdapter, userAdapter, attachmentAdapter);
  // Instancia el adaptador de recursos públicos
  const resourceAdapter = new ResourceAdapter();

  // Instancia el caso de uso de obtención de eventos
  const getEventsUseCase = new GetEventsUseCase(eventAdapter);
  // Instancia el caso de uso de consulta de evento por ID
  const getEventByIdUseCase = new GetEventByIdUseCase(eventAdapter);
  // Instancia el caso de uso de creación de eventos
  const createEventUseCase = new CreateEventUseCase(eventAdapter);
  // Instancia el caso de uso de actualización de eventos
  const updateEventUseCase = new UpdateEventUseCase(eventAdapter);
  // Instancia el caso de uso de eliminación de eventos
  const deleteEventUseCase = new DeleteEventUseCase(eventAdapter);

  // Instancia el caso de uso de listado de usuarios
  const listUsersUseCase = new ListUsersUseCase(userAdapter);
  // Instancia el caso de uso de creación de usuarios
  const createUserUseCase = new CreateUserUseCase(userAdapter);
  // Instancia el caso de uso de actualización de usuarios
  const updateUserUseCase = new UpdateUserUseCase(userAdapter);
  // Instancia el caso de uso de alternar estado de usuario
  const toggleUserStatusUseCase = new ToggleUserStatusUseCase(userAdapter);

  // Instancia los casos de uso para gestión completa de lugares (CRUD)
  const getPlacesUseCase = new GetPlacesUseCase(placeAdapter);
  const createPlaceUseCase = new CreatePlaceUseCase(placeAdapter);
  const updatePlaceUseCase = new UpdatePlaceUseCase(placeAdapter);
  const deletePlaceUseCase = new DeletePlaceUseCase(placeAdapter);
  // Instancia el caso de uso para consultar recursos públicos
  const getResourcesUseCase = new GetResourcesUseCase(resourceAdapter);
  // Instancia el caso de uso para crear y subir recursos públicos
  const createResourceUseCase = new CreateResourceUseCase(resourceAdapter);

  // Instancia el controlador de usuarios con sus casos de uso
  const userController = new UserController(
    userAdapter,
    listUsersUseCase,
    createUserUseCase,
    updateUserUseCase,
    toggleUserStatusUseCase
  );

  // Instancia el controlador de eventos con sus casos de uso
  const eventController = new EventController(
    eventAdapter,
    getEventsUseCase,
    getEventByIdUseCase,
    createEventUseCase,
    updateEventUseCase,
    deleteEventUseCase
  );

  // Instancia el controlador de lugares con soporte CRUD completo
  const placeController = new PlaceController(
    getPlacesUseCase,
    createPlaceUseCase,
    updatePlaceUseCase,
    deletePlaceUseCase
  );

  // Instancia el controlador de recursos públicos con sus casos de uso
  const resourceController = new ResourceController(getResourcesUseCase, createResourceUseCase);

  // Instancia el adaptador de citas de psicología vinculado a los usuarios de la base de datos
  const psychologyAdapter = new PsychologyAdapter(userAdapter);
  // Instancia los casos de uso de psicología
  const getPsychologyMeetingsUseCase = new GetPsychologyMeetingsUseCase(psychologyAdapter);
  const getPsychologyMeetingByIdUseCase = new GetPsychologyMeetingByIdUseCase(psychologyAdapter);
  const bookPsychologyMeetingUseCase = new BookPsychologyMeetingUseCase(psychologyAdapter);
  const updatePsychologyMeetingUseCase = new UpdatePsychologyMeetingUseCase(psychologyAdapter);
  const deletePsychologyMeetingUseCase = new DeletePsychologyMeetingUseCase(psychologyAdapter);
  const getPsychologistsUseCase = new GetPsychologistsUseCase(psychologyAdapter);

  // Instancia el controlador de psicología
  const psychologyController = new PsychologyController(
    getPsychologyMeetingsUseCase,
    getPsychologyMeetingByIdUseCase,
    bookPsychologyMeetingUseCase,
    updatePsychologyMeetingUseCase,
    deletePsychologyMeetingUseCase,
    getPsychologistsUseCase
  );

  // Registra las rutas de autenticación bajo /api/auth
  app.use('/api/auth', createUserRoutes(userController));
  // Registra las rutas de gestión de usuarios bajo /api
  app.use('/api', createUserRoutes(userController));
  // Registra las rutas de eventos bajo /api
  app.use('/api', createEventRoutes(eventController));
  // Registra las rutas de catálogo de lugares bajo /api
  app.use('/api', createPlaceRoutes(placeController));
  // Registra las rutas de recursos públicos bajo /api
  app.use('/api', createResourceRoutes(resourceController));
  // Registra las rutas de atención y citas de psicología bajo /api
  app.use('/api', createPsychologyRoutes(psychologyController));

  // Ruta de comprobación de salud del servicio backend
  app.get('/api/health', (req, res) => {
    // Retorna estado OK, hora actual y nombre del servicio
    res.json({
      status: 'OK',
      timestamp: new Date().toISOString(),
      service: 'CalendarUnite Backend'
    });
  });

  // Retorna la aplicación completamente configurada
  return app;
}
