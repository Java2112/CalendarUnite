// Importa los pools de conexiones de PostgreSQL y MySQL
import { Pool as PgPool } from 'pg';
import mysql, { Pool as MysqlPool } from 'mysql2/promise';
// Importa las variables de entorno validadas
import envs from './environment-vars';

// Determina el motor de base de datos según el puerto o variable DB_TYPE
const isMysql = Number(envs.DB_PORT) === 3306 || Number(envs.DB_PORT) === 3307 || process.env.DB_TYPE === 'mysql';

let pgPool: PgPool | null = null;
let mysqlPool: MysqlPool | null = null;

if (isMysql) {
  mysqlPool = mysql.createPool({
    host: envs.DB_HOST,
    port: Number(envs.DB_PORT) || 3307,
    user: envs.DB_USER,
    password: envs.DB_PASSWORD,
    database: envs.DB_NAME,
    waitForConnections: true,
    connectionLimit: 25,
    queueLimit: 0,
    connectTimeout: 10000,
    enableKeepAlive: true,
    keepAliveInitialDelay: 10000
  });
} else {
  pgPool = new PgPool({
    host: envs.DB_HOST,
    port: Number(envs.DB_PORT) || 5432,
    user: envs.DB_USER,
    password: envs.DB_PASSWORD,
    database: envs.DB_NAME,
    max: 10,
    idleTimeoutMillis: 30000,
    connectionTimeoutMillis: 3000
  });
}

// Adaptador unificado para consultas a base de datos (PostgreSQL o MySQL)
export const pool = {
  async query(sqlText: string, params: any[] = []): Promise<{ rows: any[]; rowCount: number }> {
    if (isMysql && mysqlPool) {
      // 1. Reemplaza parámetros posicionales $1, $2 por ?
      let formattedSql = sqlText.replace(/\$\d+/g, '?');
      // 2. Reemplaza comillas dobles de "user" por backticks de MySQL `user`
      formattedSql = formattedSql.replace(/"user"/g, '`user`');
      // 3. Remueve casteo de tipos PostgreSQL (ej. ::text)
      formattedSql = formattedSql.replace(/::text/g, '');
      // 4. Remueve cláusula RETURNING no compatible con MySQL estándar
      formattedSql = formattedSql.replace(/RETURNING\s+\w+/gi, '');

      // 5. Normaliza parámetros para MySQL: convierte Arrays en strings JSON para evitar errores de sintaxis
      const formattedParams = params.map(p => {
        if (Array.isArray(p)) {
          return JSON.stringify(p);
        }
        return p;
      });

      const [res] = await mysqlPool.query(formattedSql, formattedParams);

      if (Array.isArray(res)) {
        return { rows: res, rowCount: res.length };
      } else if (res && typeof res === 'object') {
        const insertRes = res as any;
        const count = insertRes.affectedRows !== undefined ? Number(insertRes.affectedRows) : 1;
        const idVal = insertRes.insertId;
        return {
          rows: idVal ? [{
            id_event: idVal,
            id_site: idVal,
            id_user: idVal,
            id_registration: idVal,
            id: idVal
          }] : [],
          rowCount: count
        };
      }
      return { rows: [], rowCount: 0 };
    } else if (pgPool) {
      const res = await pgPool.query(sqlText, params);
      return { rows: res.rows || [], rowCount: res.rowCount ?? (res.rows ? res.rows.length : 0) };
    }
    return { rows: [], rowCount: 0 };
  }
};

// Función para probar la conectividad a la base de datos
export async function testDbConnection(): Promise<boolean> {
  try {
    if (isMysql && mysqlPool) {
      const conn = await mysqlPool.getConnection();
      console.log(`[Database] Conexión exitosa a MySQL/MariaDB en ${envs.DB_HOST}:${envs.DB_PORT || 3306} (Base de datos: ${envs.DB_NAME})`);
      conn.release();
      return true;
    } else if (pgPool) {
      const client = await pgPool.connect();
      console.log(`[Database] Conexión exitosa a PostgreSQL en ${envs.DB_HOST}:${envs.DB_PORT} (Base de datos: ${envs.DB_NAME})`);
      client.release();
      return true;
    }
    return false;
  } catch (error: any) {
    console.error(`[Database Error] No se pudo conectar a la base de datos:`, error.message);
    return false;
  }
}
