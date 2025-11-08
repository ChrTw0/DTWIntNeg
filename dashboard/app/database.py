"""
Gestión de conexión a la base de datos PostgreSQL
"""
import asyncpg
from typing import Optional
from app.config import settings

class Database:
    """Clase para gestionar la conexión a PostgreSQL"""

    def __init__(self):
        self.pool: Optional[asyncpg.Pool] = None

    async def connect(self):
        """Crear pool de conexiones"""
        if self.pool is None:
            try:
                self.pool = await asyncpg.create_pool(
                    host=settings.DB_HOST,
                    port=settings.DB_PORT,
                    database=settings.DB_NAME,
                    user=settings.DB_USER,
                    password=settings.DB_PASSWORD,
                    min_size=2,
                    max_size=10,
                    command_timeout=60
                )
                print(f"✅ Conectado a PostgreSQL: {settings.DB_NAME}")
            except Exception as e:
                print(f"❌ Error al conectar a PostgreSQL: {e}")
                raise

    async def disconnect(self):
        """Cerrar pool de conexiones"""
        if self.pool:
            await self.pool.close()
            print("🔌 Conexión a PostgreSQL cerrada")

    async def fetch_all(self, query: str, *args):
        """
        Ejecutar query y retornar todos los resultados

        Args:
            query: Query SQL a ejecutar
            *args: Parámetros de la query

        Returns:
            Lista de registros (cada registro es un dict)
        """
        async with self.pool.acquire() as connection:
            # Establecer search_path al schema correcto
            await connection.execute(f"SET search_path TO {settings.DB_SCHEMA}")

            rows = await connection.fetch(query, *args)
            # Convertir Record a dict
            return [dict(row) for row in rows]

    async def fetch_one(self, query: str, *args):
        """
        Ejecutar query y retornar un solo resultado

        Args:
            query: Query SQL a ejecutar
            *args: Parámetros de la query

        Returns:
            Un registro (dict) o None
        """
        async with self.pool.acquire() as connection:
            await connection.execute(f"SET search_path TO {settings.DB_SCHEMA}")

            row = await connection.fetchrow(query, *args)
            return dict(row) if row else None

    async def execute(self, query: str, *args):
        """
        Ejecutar query sin retornar resultados (INSERT, UPDATE, DELETE)

        Args:
            query: Query SQL a ejecutar
            *args: Parámetros de la query

        Returns:
            Status de ejecución
        """
        async with self.pool.acquire() as connection:
            await connection.execute(f"SET search_path TO {settings.DB_SCHEMA}")
            return await connection.execute(query, *args)

# Instancia global de la base de datos
db = Database()
