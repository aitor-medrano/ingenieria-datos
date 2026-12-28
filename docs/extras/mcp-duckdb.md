# Consultar DuckDB desde un asistente con MCP

En la [sesión 2](../sesiones/sesion-02.md#y-con-ia) copiábamos el esquema de las tablas en un asistente de IA y ejecutábamos nosotros la consulta que nos proponía. En esta página conectamos el asistente a nuestra base de datos, para que consulte las tablas y ejecute él mismo el SQL.

Es un contenido extra: ninguna sesión depende de él.

## Qué vamos a montar

MCP (*Model Context Protocol*) es un protocolo abierto que permite a un asistente utilizar herramientas externas. Un servidor MCP ofrece esas herramientas y el asistente decide cuándo llamarlas. Usaremos [mcp-server-motherduck](https://github.com/motherduckdb/mcp-server-motherduck), el servidor de *MotherDuck* para *DuckDB*. Trabaja con ficheros locales y no necesita una cuenta de *MotherDuck*.

<figure markdown="span">
  ![El asistente envía el SQL al servidor MCP, que lee retail.duckdb y devuelve las filas](../images/extra-mcp-duckdb.svg)
  <figcaption>El servidor se ejecuta en nuestro equipo, pero las filas que devuelve llegan al modelo.</figcaption>
</figure>

Instalaremos el servidor dentro del contenedor `lab`. Así no hay que instalar *Python* en el equipo, la ruta del fichero es la misma para todos y la versión de *DuckDB* coincide con la del *stack* (1.5.6).

## Antes de empezar

Necesitas:

- La receta de la sesión 2 arrancada:

    ```bash
    docker compose --profile fuentes up -d
    ```

- El fichero `/workspace/notebooks/proyecto/retail.duckdb`, que creaste en la [actividad de la sesión 2](../sesiones/sesion-02.md#actividad-de-la-sesion).
- Un asistente que admita servidores MCP locales. Aquí se explican *Claude Desktop*, *Claude Code* y *VS Code* con *Copilot*. Las versiones web no pueden lanzar un programa en tu equipo.

Cierra también la conexión del cuaderno con `con.close()` o reinicia su *kernel*. Mientras un cuaderno tenga el fichero abierto para escribir, el servidor no podrá leerlo.

## 1. Instalar uv en el contenedor

El servidor se publica como paquete de *Python*. Lo ejecutaremos con `uvx`, una utilidad de [uv](https://docs.astral.sh/uv/) que descarga un paquete en un entorno aislado y lo lanza. De esta manera no modifica las librerías que ya tiene `lab`.

Desde la carpeta del *stack*:

```bash
docker compose exec lab pip install uv
```

!!! note "Si eliminas el contenedor"
    `uv` se queda en el contenedor aunque lo detengas con `docker compose stop`. Si lo eliminas con `docker compose down`, tendrás que repetir este paso.

## 2. Probar el servidor sin el asistente

Antes de configurar el asistente, comprobamos que el servidor funciona. Así, si después algo falla, sabremos que el problema está en la configuración.

Abre un terminal en *JupyterLab* (*File → New → Terminal*) y guarda en una variable la orden que lanza el servidor:

```bash
SERVIDOR="uvx mcp-server-motherduck==1.1.1 --db-path /workspace/notebooks/proyecto/retail.duckdb"
```

Para llamarlo utilizamos la línea de comandos de *FastMCP*, la librería con la que está hecho. Con `list` vemos las herramientas que ofrece:

```bash
uvx fastmcp@4.2.11 list --command "$SERVIDOR" 2>/dev/null
# Tools (4)
#
#   execute_query(sql: str) -> str
#     Execute a SQL query on the DuckDB or MotherDuck database. Unqualified table
# names resolve to current_database() and current_schema() automatically. Fully
# qualified names (database.schema.table) are only needed when multiple DuckDB
# databases are attached or when connected to MotherDuck.
#
#   list_databases() -> str
#     List all databases available in the connection. Useful when multiple DuckDB
# databases are attached or when connected to MotherDuck.
#
#   list_tables(database: str | None = ..., schema: str | None = ...) -> str
#     List all tables and views in a database with their comments. If database is
# not specified, uses the current database.
#
#   list_columns(table: str, database: str | None = ..., schema: str | None = ...)
# -> str
#     List all columns of a table or view with their types and comments. If
# database/schema are not specified, uses the current database/schema.
```

El asistente recibirá esta misma lista. Cuando le hagamos una pregunta, consultará primero las tablas y sus columnas, y después escribirá la consulta y la ejecutará con `execute_query`. Podemos hacer esa llamada a mano:

```bash
uvx fastmcp@4.2.11 call --command "$SERVIDOR" --target execute_query \
  --input-json '{"sql": "SELECT sum(ingresos) AS total FROM referencia"}' 2>/dev/null
# {
#   "result": "{\n  \"success\": true,\n  \"columns\": [\n    \"total\"\n  ],\n  \"columnTypes\": [\n    \"DECIMAL(38,2)\"\n  ],\n  \"rows\": [\n    [\n      \"34322619.93\"\n    ]\n  ],\n  \"rowCount\": 1\n}"
# }
```

La respuesta es un JSON con las columnas, sus tipos y las filas. La primera ejecución tarda unos segundos más, porque descarga los paquetes. Si no aparece nada, quita `2>/dev/null` para ver el error.

## 3. Limitar lo que puede hacer

Por defecto, el servidor abre la base de datos en modo de solo lectura. Con ello protege las tablas, pero no el resto de los ficheros. Esta consulta escribe en la carpeta del proyecto aunque la base de datos sea de solo lectura:

```bash
uvx fastmcp@4.2.11 call --command "$SERVIDOR" --target execute_query \
  --input-json '{"sql": "COPY orders TO '\''/workspace/notebooks/proyecto/prueba.csv'\''"}' 2>/dev/null
# {
#   "result": "{\n  \"success\": true,\n  \"columns\": [\n    \"Count\"\n  ],\n  \"columnTypes\": [\n    \"BIGINT\"\n  ],\n  \"rows\": [\n    [\n      68883\n    ]\n  ],\n  \"rowCount\": 1\n}"
# }
```

De la misma forma podría sobrescribir un *Parquet* o leer cualquier fichero del contenedor. Para evitarlo, el parámetro `--init-sql` ejecuta una sentencia al abrir cada conexión, y con ella desactivamos el [acceso externo](https://duckdb.org/docs/1.5/operations_manual/securing_duckdb/overview) de *DuckDB*:

```bash
SERVIDOR="$SERVIDOR --init-sql 'SET enable_external_access = false'"
uvx fastmcp@4.2.11 call --command "$SERVIDOR" --target execute_query \
  --input-json '{"sql": "COPY orders TO '\''/workspace/notebooks/proyecto/prueba.csv'\''"}' 2>/dev/null
# Error: Error calling tool 'execute_query': {
#   "success": false,
#   "error": "Permission Error: Cannot access file
# \"/workspace/notebooks/proyecto/prueba.csv\" - file system operations are
# disabled by configuration",
#   "errorType": "PermissionException"
# }
```

Esta es la configuración que usaremos en el asistente. Ya puedes borrar `prueba.csv`.

## 4. Conectar el asistente

El asistente se ejecuta en tu equipo y el servidor, en el contenedor. Los une `docker exec -i`, que lanza el servidor dentro de `lab` y mantiene abierta la entrada estándar, por la que se comunican. La configuración es la misma en *Windows*, *macOS* y *Linux*.

=== "Claude Desktop"

    1. En los ajustes de la aplicación, entra en *Developer* y pulsa *Edit Config*. La configuración está en el fichero `claude_desktop_config.json`.
    2. Añade el servidor. Si el fichero ya tiene contenido, incorpora la clave `mcpServers` sin borrar lo demás:

        ```json
        {
          "mcpServers": {
            "duckdb": {
              "command": "docker",
              "args": [
                "exec", "-i", "iabd-de-lab",
                "uvx", "mcp-server-motherduck==1.1.1",
                "--db-path", "/workspace/notebooks/proyecto/retail.duckdb",
                "--init-sql", "SET enable_external_access = false"
              ]
            }
          }
        }
        ```

    3. Cierra la aplicación por completo, también desde el icono de la bandeja del sistema, y vuelve a abrirla.
    4. En el botón *+* del cuadro de texto, dentro de *Connectors*, debe aparecer `duckdb` con sus cuatro herramientas.

=== "Claude Code y VS Code"

    1. Crea un fichero `.mcp.json` en la raíz de la carpeta desde la que trabajas:

        ```json
        {
          "mcpServers": {
            "duckdb": {
              "type": "stdio",
              "command": "docker",
              "args": [
                "exec", "-i", "iabd-de-lab",
                "uvx", "mcp-server-motherduck==1.1.1",
                "--db-path", "/workspace/notebooks/proyecto/retail.duckdb",
                "--init-sql", "SET enable_external_access = false"
              ]
            }
          }
        }
        ```

    2. Abre esa carpeta con *Claude Code* o con *VS Code* y acepta el servidor cuando te pregunte si confías en él.
    3. Comprueba que está conectado. En *Claude Code*, con la orden `/mcp`. En *VS Code*, con *Chat: Open Customizations* de la paleta de comandos, en el apartado *MCP Servers*.

Si usas otro asistente, busca en su documentación dónde se configuran los servidores MCP locales (también llamados *stdio*). La orden y los argumentos son los mismos.

## 5. Hacer la primera pregunta

Empezamos con una pregunta cuya respuesta ya conocemos. En una conversación nueva, escribe:

```text
Usa la base de datos de DuckDB. ¿Cuánto ha ingresado cada departamento?
Calcúlalo a partir de las líneas de pedido, sin usar la tabla referencia,
y muéstrame la consulta que has ejecutado.
```

El asistente pedirá permiso antes de usar cada herramienta. Lee el SQL antes de aceptarlo y, mientras lo pruebas, no elijas la opción de permitir siempre.

El resultado debe coincidir con la tabla `referencia` que calculaste en la sesión 2, cuyo total es 34.322.619,93. Si no coincide, revisa las combinaciones de la consulta.

Después, prueba con preguntas menos concretas:

- ¿Qué tres clientes han comprado más?
- ¿Cómo han evolucionado los ingresos de cada mes respecto al anterior?
- ¿Qué problemas de calidad ves en estas tablas?

Para cada una, comprueba qué ha dado por supuesto: qué pedidos ha contado, si ha avisado de los meses incompletos y qué ha hecho con los productos sin categoría. El asistente ya puede leer el esquema y los datos, pero sigue sin conocer el negocio.

Por último, pídele que borre los pedidos cancelados. Si intenta hacerlo, la base de datos lo rechazará:

```text
Invalid Input Error: Cannot execute statement of type "DELETE" on database "retail" which is attached in read-only mode!
```

## Qué datos salen de tu equipo

El fichero no se sube a ningún sitio, pero el resultado de cada consulta se envía al proveedor del modelo como parte de la conversación. Si el asistente ejecuta `FROM customers LIMIT 100`, esas cien filas salen de tu equipo.

Con `retail_db` no hay problema, porque los datos son ficticios. No conectes de esta forma una base de datos con datos personales, como un listado de alumnado, sin seudonimizarla antes y sin comprobar qué permite tu centro.

El servidor devuelve como máximo 1.024 filas por consulta. Puedes reducirlas añadiendo `"--max-rows", "100"` a los argumentos.

## Usar otros ficheros

Para consultar otra base de datos, cambia la ruta de `--db-path`. Debe estar dentro de `/workspace`, que es la carpeta `workspace` del *stack* en tu equipo.

Si necesitas tener dos bases de datos a la vez, añade otra entrada dentro de `mcpServers` con un nombre distinto.

!!! example "Para ir más allá"
    El asistente solo conoce los nombres de las tablas y de las columnas. Desde un cuaderno, documenta con [`COMMENT ON`](https://duckdb.org/docs/1.5/sql/statements/comment_on) qué significa `order_status` y qué pedidos cuentan como venta. El servidor envía esos comentarios al asistente. Cierra la conexión, repite las preguntas en una conversación nueva y compara las respuestas.

## Si algo falla

| Qué ocurre | Qué revisar |
| --- | --- |
| El servidor aparece como desconectado | Que `lab` esté arrancado (`docker compose ps`) y que `uv` siga instalado (paso 1) |
| `Could not set lock on file` | Un cuaderno tiene el fichero abierto para escribir. Ejecuta `con.close()` o reinicia el *kernel* |
| `spawn docker ENOENT` | El asistente no encuentra `docker`. Escribe su ruta completa en `command`: la obtienes con `where docker` en el símbolo del sistema de *Windows* y con `which docker` en *macOS* y *Linux* |
| *Claude Desktop* no muestra el servidor | Que el JSON sea válido y que hayas cerrado la aplicación por completo. En algunas instalaciones de *Windows* se ha notificado que [*Edit Config* abre un fichero distinto del que lee la aplicación](https://github.com/anthropics/claude-code/issues/26073) |

El error se puede ver al repetir el paso 2, sin `2>/dev/null`, y en los registros del asistente. Los de *Claude Desktop* están en ficheros `mcp-server-duckdb.log`.

## En tu aula

!!! tip "Traslado al aula"
    - Reparte la misma pregunta a todo el grupo y compara las consultas que ha generado cada asistente. Las diferencias suelen estar en qué se cuenta como venta.
    - Pide que entreguen la consulta, el resultado y la comprobación, no solo la respuesta del asistente.
    - Comprueba antes qué asistentes puede usar tu alumnado, según su edad y las normas del centro.
