"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.PlaceAdapter = void 0;
// Importa el pool de conexiones a la base de datos
const database_1 = require("../config/database");
// Adaptador de infraestructura para persistencia de lugares en la base de datos
class PlaceAdapter {
    // Constructor que siembra lugares iniciales si la tabla está vacía
    constructor() {
        this.ensureInitialSites();
    }
    // Método privado para garantizar la existencia de lugares por defecto en la BD
    async ensureInitialSites() {
        try {
            // Consulta cuántos sitios existen actualmente
            const res = await database_1.pool.query('SELECT COUNT(*) as count FROM site');
            const count = parseInt(res.rows[0]?.count || '0', 10);
            // Si la tabla está vacía, inserta los lugares predeterminados
            if (count === 0) {
                const initialPlaces = [
                    ['Auditorio Principal', 'Campus Principal Cra 15 # 45-20', 'Edificio A - Fundadores', 'Auditorio 1'],
                    ['Salón de Cultura y Expresión Artística', 'Campus Principal Cra 15 # 45-20', 'Casa U Bienestar', 'Salón 201'],
                    ['Canchas Sintéticas Múltiples', 'Campus Norte - Sector Deportivo', 'Complejo Deportivo', 'Cancha Principal'],
                    ['Taller de Artes B-204', 'Campus Principal Cra 15 # 45-20', 'Edificio B - Artes Integradas', 'Taller 204'],
                    ['Espacio Virtual Institucional', 'Plataforma Digital', 'Campus Virtual', 'Sala Digital']
                ];
                // Inserta cada lugar en la tabla site
                for (const p of initialPlaces) {
                    await database_1.pool.query('INSERT INTO site (name, address, building, classroom) VALUES ($1, $2, $3, $4)', p);
                }
                console.log('[PlaceAdapter] Lugares/Sitios iniciales sembrados en la base de datos con éxito.');
            }
        }
        catch (err) {
            // Registra advertencia si falla la inicialización
            console.warn('[PlaceAdapter] Advertencia al verificar/sembrar sitios en la base de datos:', err.message);
        }
    }
    // Mapea una fila de la tabla site a la entidad Place del dominio
    mapRowToPlace(row) {
        return {
            id_lugar: row.id_site,
            nombre: row.name,
            direccion: row.address || '',
            edificio: row.building || '',
            aula: row.classroom || ''
        };
    }
    // Consulta todos los lugares ordenados por ID ascendente
    async findAll() {
        const res = await database_1.pool.query('SELECT * FROM site ORDER BY id_site ASC');
        return res.rows.map((r) => this.mapRowToPlace(r));
    }
    // Busca un lugar por su ID
    async findById(id) {
        const res = await database_1.pool.query('SELECT * FROM site WHERE id_site = $1 LIMIT 1', [Number(id)]);
        if (!res.rows || res.rows.length === 0)
            return null;
        return this.mapRowToPlace(res.rows[0]);
    }
    // Crea un nuevo registro de lugar en la base de datos
    async create(placeData) {
        const res = await database_1.pool.query('INSERT INTO site (name, address, building, classroom) VALUES ($1, $2, $3, $4) RETURNING id_site', [placeData.nombre, placeData.direccion || null, placeData.edificio || null, placeData.aula || null]);
        const newId = res.rows[0]?.id_site || res.rows[0]?.id;
        const created = await this.findById(Number(newId));
        if (!created) {
            throw new Error('Error al recuperar el sitio creado');
        }
        return created;
    }
    // Actualiza los datos de un lugar existente
    async update(id, placeData) {
        const existing = await this.findById(id);
        if (!existing)
            return null;
        const name = placeData.nombre !== undefined ? placeData.nombre : existing.nombre;
        const address = placeData.direccion !== undefined ? placeData.direccion : existing.direccion;
        const building = placeData.edificio !== undefined ? placeData.edificio : existing.edificio;
        const classroom = placeData.aula !== undefined ? placeData.aula : existing.aula;
        await database_1.pool.query('UPDATE site SET name = $1, address = $2, building = $3, classroom = $4 WHERE id_site = $5', [name, address, building, classroom, Number(id)]);
        return this.findById(id);
    }
    // Elimina un lugar por su identificador
    async delete(id) {
        const res = await database_1.pool.query('DELETE FROM site WHERE id_site = $1', [Number(id)]);
        return (res.rowCount ?? 0) > 0;
    }
}
exports.PlaceAdapter = PlaceAdapter;
