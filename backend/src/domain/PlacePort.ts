// Importa la entidad Place del dominio
import { Place } from './Place';

// Puerto secundario (interfaz) para operaciones de persistencia de lugares
export interface PlacePort {
  // Obtiene la lista completa de lugares del campus
  findAll(): Promise<Place[]>;
  // Busca un lugar específico por su ID
  findById(id: number): Promise<Place | null>;
  // Registra un nuevo lugar en la base de datos
  create(place: Omit<Place, 'id_lugar'>): Promise<Place>;
  // Actualiza los datos de un lugar existente
  update(id: number, place: Partial<Place>): Promise<Place | null>;
  // Elimina un lugar por su identificador
  delete(id: number): Promise<boolean>;
}
