"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.PlaceController = void 0;
// Controlador HTTP para las rutas del catálogo de lugares del campus
class PlaceController {
    getPlacesUseCase;
    createPlaceUseCase;
    updatePlaceUseCase;
    deletePlaceUseCase;
    constructor(getPlacesUseCase, createPlaceUseCase, updatePlaceUseCase, deletePlaceUseCase) {
        this.getPlacesUseCase = getPlacesUseCase;
        this.createPlaceUseCase = createPlaceUseCase;
        this.updatePlaceUseCase = updatePlaceUseCase;
        this.deletePlaceUseCase = deletePlaceUseCase;
    }
    // Manejador GET para listar todos los lugares disponibles
    getAll = async (req, res) => {
        try {
            const places = await this.getPlacesUseCase.execute();
            return res.json(places);
        }
        catch (error) {
            return res.status(500).json({ error: error.message || 'Error al obtener lugares' });
        }
    };
    // Manejador GET para consultar un lugar por su identificador
    getById = async (req, res) => {
        try {
            const id = parseInt(req.params.id, 10);
            const places = await this.getPlacesUseCase.execute();
            const place = places.find(p => Number(p.id_lugar) === id);
            if (!place) {
                return res.status(404).json({ error: 'Lugar no encontrado' });
            }
            return res.json(place);
        }
        catch (error) {
            return res.status(500).json({ error: error.message || 'Error al obtener el lugar' });
        }
    };
    // Manejador POST para registrar un nuevo lugar en el campus
    create = async (req, res) => {
        try {
            const { nombre, direccion, edificio, aula } = req.body;
            if (!nombre || !nombre.trim()) {
                return res.status(400).json({ error: 'El nombre del lugar es obligatorio' });
            }
            if (!this.createPlaceUseCase) {
                return res.status(501).json({ error: 'Operación no implementada' });
            }
            const created = await this.createPlaceUseCase.execute({
                nombre: nombre.trim(),
                direccion: direccion ? direccion.trim() : '',
                edificio: edificio ? edificio.trim() : '',
                aula: aula ? aula.trim() : ''
            });
            return res.status(201).json({ success: true, data: created });
        }
        catch (error) {
            return res.status(500).json({ error: error.message || 'Error al crear el lugar' });
        }
    };
    // Manejador PUT para actualizar un lugar existente
    update = async (req, res) => {
        try {
            const id = parseInt(req.params.id, 10);
            const { nombre, direccion, edificio, aula } = req.body;
            if (!this.updatePlaceUseCase) {
                return res.status(501).json({ error: 'Operación no implementada' });
            }
            const updated = await this.updatePlaceUseCase.execute(id, {
                nombre: nombre ? nombre.trim() : undefined,
                direccion: direccion !== undefined ? direccion.trim() : undefined,
                edificio: edificio !== undefined ? edificio.trim() : undefined,
                aula: aula !== undefined ? aula.trim() : undefined
            });
            if (!updated) {
                return res.status(404).json({ error: 'Lugar no encontrado para actualizar' });
            }
            return res.json({ success: true, data: updated });
        }
        catch (error) {
            return res.status(500).json({ error: error.message || 'Error al actualizar el lugar' });
        }
    };
    // Manejador DELETE para eliminar un lugar del campus
    delete = async (req, res) => {
        try {
            const id = parseInt(req.params.id, 10);
            if (!this.deletePlaceUseCase) {
                return res.status(501).json({ error: 'Operación no implementada' });
            }
            const success = await this.deletePlaceUseCase.execute(id);
            if (!success) {
                return res.status(404).json({ error: 'No se pudo eliminar el lugar o no existe' });
            }
            return res.json({ success: true, message: 'Lugar eliminado correctamente' });
        }
        catch (error) {
            return res.status(500).json({ error: error.message || 'Error al eliminar el lugar' });
        }
    };
}
exports.PlaceController = PlaceController;
