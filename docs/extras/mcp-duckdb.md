# Consultar DuckDB desde un asistente con MCP

En la cápsula [¿Y con IA? de la sesión 2](../ia/sesion-02.md) copiábamos el esquema de las tablas en un asistente de IA y ejecutábamos nosotros la consulta que nos proponía. En esta página conectamos el asistente a nuestra base de datos, para que consulte las tablas y ejecute él mismo el SQL.

Es un contenido extra: ninguna sesión depende de él.

## Qué vamos a montar

MCP (*Model Context Protocol*) es un protocolo abierto que permite a un asistente utilizar herramientas externas. Un servidor MCP ofrece esas herramientas y el asistente decide cuándo llamarlas. Usaremos [mcp-server-motherduck](https://github.com/motherduckdb/mcp-server-motherduck), el servidor de *MotherDuck* para *DuckDB*. Trabaja con ficheros locales y no necesita una cuenta de *MotherDuck*.

<figure markdown="span">
  ![El asistente envía el SQL al servidor MCP, que lee retail.duckdb y devuelve las filas](../images/extra-mcp-duckdb.svg)
  <figcaption>OpenCode y el servidor se ejecutan en nuestro equipo, pero las filas que devuelve llegan al modelo.</figcaption>
</figure>

Trabajaremos en el [contenedor `sdd`](https://aitor-medrano.github.io/iabd/sdd/stack-docker-sdd.html#el-nodo-sdd) del *stack*, que ya incluye *OpenCode*, un agente que se maneja desde el terminal. El servidor se ejecutará en ese mismo contenedor. Así no hay que instalar nada en el equipo, y el agente trabaja con un usuario sin privilegios que solo ve la carpeta `workspace`. El fichero está en la misma ruta que en `lab` y la versión de *DuckDB* también coincide (1.5.6).

Si prefieres usar *Claude Desktop*, *Claude Code* o *VS Code* desde tu equipo, el servidor es el mismo. En ese caso, el asistente queda fuera del contenedor.

## Antes de empezar

Necesitas:

- El fichero `/workspace/notebooks/proyecto/retail.duckdb`, que creaste en la [actividad de la sesión 2](../sesiones/sesion-02.md#actividad-de-la-sesion).
- El contenedor `sdd` arrancado. La primera vez se construye la imagen, que tarda unos minutos:

    ```bash
    docker compose --profile sdd up -d
    ```

- Un modelo configurado en *OpenCode*. En los apuntes se explica [cómo conectarlo](https://aitor-medrano.github.io/iabd/sdd/stack-docker-sdd.html#los-agentes), con los modelos gratuitos que ofrece o con *Ollama* en tu equipo.

No hace falta que `lab` esté en marcha. Si lo tienes abierto, cierra la conexión del cuaderno con `con.close()` o reinicia su *kernel*. Mientras un cuaderno tenga el fichero abierto para escribir, el servidor no podrá leerlo.

## 1. Comprobar que uv está instalado

El servidor se publica como paquete de *Python*. Lo ejecutaremos con `uvx`, una utilidad de [uv](https://docs.astral.sh/uv/) que descarga un paquete en un entorno aislado y lo lanza. De esta manera no modifica las librerías que ya tiene el contenedor.

La imagen de `sdd` ya incluye `uv`. Entramos en el contenedor desde la carpeta del *stack* y lo comprobamos:

```bash
docker compose exec sdd bash
uv --version
# uv 0.14.0 (x86_64-unknown-linux-gnu)
```

Tu versión puede ser posterior. Las órdenes de los dos apartados siguientes se ejecutan en este mismo terminal, dentro del contenedor.

## 2. Probar el servidor sin el asistente

Antes de configurar el asistente, comprobamos que el servidor funciona. Así, si después algo falla, sabremos que el problema está en la configuración.

Guarda en una variable la orden que lanza el servidor:

```bash
SERVIDOR="uvx mcp-server-motherduck==1.1.1 --db-path /workspace/notebooks/proyecto/retail.duckdb"
```

Para llamarlo utilizamos la línea de comandos de *FastMCP*, la librería con la que está hecho.

Con `list` vemos las herramientas que ofrece:

```bash linenums="1" hl_lines="4 10 14 18"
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

!!! info "Paciencia..."
    La primera ejecución tarda unos segundos más, porque descarga los paquetes, así que necesita conexión a internet. Después quedan guardados en el volumen del contenedor y se conservan aunque lo elimines con `docker compose down`. Si no aparece nada, quita `2>/dev/null` para ver el error.

El asistente recibirá esta misma lista. Cuando le hagamos una pregunta, consultará primero las tablas y sus columnas, y después escribirá la consulta y la ejecutará con `execute_query`. Podemos hacer esa llamada a mano:

```bash
uvx fastmcp@4.2.11 call --command "$SERVIDOR" --target execute_query \
  --input-json '{"sql": "SELECT sum(ingresos) AS total FROM referencia"}' 2>/dev/null
# {
#   "result": "{\n  \"success\": true,\n  \"columns\": [\n    \"total\"\n  ],\n  \"columnTypes\": [\n    \"DECIMAL(38,2)\"\n  ],\n  \"rows\": [\n    [\n      \"34322619.93\"\n    ]\n  ],\n  \"rowCount\": 1\n}"
# }
```

La respuesta es un JSON con las columnas, sus tipos y las filas. 

## 3. Limitar lo que puede hacer

Por defecto, el servidor abre la base de datos en modo de solo lectura. Con ello protege las tablas, pero no el resto de los ficheros. Esta consulta crea un fichero en `/workspace/sdd` aunque la base de datos sea de solo lectura:

```bash
uvx fastmcp@4.2.11 call --command "$SERVIDOR" --target execute_query \
  --input-json '{"sql": "COPY orders TO '\''/workspace/sdd/prueba.csv'\''"}' 2>/dev/null
# {
#   "result": "{\n  \"success\": true,\n  \"columns\": [\n    \"Count\"\n  ],\n  \"columnTypes\": [\n    \"BIGINT\"\n  ],\n  \"rows\": [\n    [\n      68883\n    ]\n  ],\n  \"rowCount\": 1\n}"
# }
```

De la misma forma podría sobrescribir un *Parquet* o leer cualquier fichero del contenedor.

Para evitarlo, el parámetro `--init-sql` ejecuta una sentencia al abrir cada conexión, y con ella desactivamos el [acceso externo](https://duckdb.org/docs/1.5/operations_manual/securing_duckdb/overview) de *DuckDB*:

```bash
SERVIDOR="$SERVIDOR --init-sql 'SET enable_external_access = false'"
uvx fastmcp@4.2.11 call --command "$SERVIDOR" --target execute_query \
  --input-json '{"sql": "COPY orders TO '\''/workspace/sdd/prueba.csv'\''"}' 2>/dev/null
# Error: Error calling tool 'execute_query': {
#   "success": false,
#   "error": "Permission Error: Cannot access file \"/workspace/sdd/prueba.csv\" -
# file system operations are disabled by configuration",
#   "errorType": "PermissionException"
# }
```

Esta es la configuración que usaremos en el asistente. Ya puedes borrar `prueba.csv`.

## 4. Conectar el asistente

Elige la pestaña del asistente que vayas a usar. Con *OpenCode* todo queda dentro del contenedor.

=== "OpenCode"

    1. En el terminal del contenedor, crea una carpeta para trabajar con la base de datos:

        ```bash
        mkdir -p /workspace/sdd/mcp-duckdb
        cd /workspace/sdd/mcp-duckdb
        ```

    2. Crea en ella el fichero `opencode.json`. En tu equipo, la carpeta es `workspace/sdd/mcp-duckdb` dentro del *stack*, así que puedes hacerlo con tu editor:

        ```json title="opencode.json"
        {
          "$schema": "https://opencode.ai/config.json",
          "permissions": [
            { "action": "shell", "resource": "*", "effect": "ask" },
            { "action": "edit", "resource": "*", "effect": "ask" },
            { "action": "duckdb_*", "resource": "*", "effect": "ask" }
          ],
          "mcp": {
            "servers": {
              "duckdb": {
                "type": "local",
                "command": [
                  "uvx", "mcp-server-motherduck==1.1.1",
                  "--db-path", "/workspace/notebooks/proyecto/retail.duckdb",
                  "--init-sql", "SET enable_external_access = false"
                ]
              }
            }
          }
        }
        ```

    3. Comprueba que se conecta. Al principio puede responder `No MCP servers configured` o `pending`. Repite la orden a los pocos segundos:

        ```bash
        opencode mcp list
        # ✓ duckdb  connected
        ```

    4. Abre el agente con `opencode`, siempre desde esta carpeta, porque la configuración solo se aplica en ella.

    El apartado `permissions` es importante. *OpenCode* también puede ejecutar órdenes y modificar ficheros, y [por defecto lo hace sin preguntar](https://opencode.ai/docs/permissions/). Podría abrir la base de datos con *Python*, sin pasar por el servidor MCP y sin sus límites. Con estas reglas pide permiso antes de usar el terminal, de editar un fichero y de lanzar cada consulta.

=== "Claude Desktop"

    El asistente se ejecuta en tu equipo y el servidor, en el contenedor. Los une `docker exec -i`, que lanza el servidor dentro de `sdd` y mantiene abierta la entrada estándar, por la que se comunican.

    1. En los ajustes de la aplicación, entra en *Aplicación de escritorio", abajo del todo, tras entrar en "Extensiones"y en "Servidores MCP locales" y pulsa en *Editar configuración*. La configuración está en el fichero `claude_desktop_config.json`.
    2. Añade el servidor. Si el fichero ya tiene contenido, incorpora la clave `mcpServers` sin borrar lo demás:

        ```json
        {
          "mcpServers": {
            "duckdb": {
              "command": "docker",
              "args": [
                "exec", "-i", "iabd-de-sdd",
                "uvx", "mcp-server-motherduck==1.1.1",
                "--db-path", "/workspace/notebooks/proyecto/retail.duckdb",
                "--init-sql", "SET enable_external_access = false"
              ]
            }
          }
        }
        ```

    3. Cierra la aplicación por completo, también desde el icono de la bandeja del sistema, y vuelve a abrirla. Si vuelves a entrar en *Gestionar extensiones*, verás que ya aparece `duckdb` en *Servidores MCP locales*:

      <figure markdown="span">
        ![Servidor MCP local en Claude Desktop](../images/claude-desktop-duckdb.png)
        <figcaption>Servidor MCP local en Claude Desktop</figcaption>
      </figure>

    4. En el botón *+* del cuadro de texto, dentro de *Connectors*, debe aparecer `duckdb` con sus cuatro herramientas.

      <figure markdown="span">
        ![Connector DuckDB en Claude Desktop](../images/claude-desktop-duckdb-connector.png)
        <figcaption>Connector DuckDB en Claude Desktop</figcaption>
      </figure>

=== "VS Code"

    En *VS Code* el asistente es *GitHub Copilot*. Se ejecuta en tu equipo y lanza el servidor en el contenedor con `docker exec -i`. Por eso *VS Code* se abre de forma normal: no hace falta conectarlo al contenedor ni instalar una extensión de *DuckDB*.

    Necesitas *VS Code* actualizado y haber [iniciado sesión en *Copilot*](https://code.visualstudio.com/docs/copilot/setup), desde *Sign In* en la barra de título. Si tu cuenta no tiene un plan, se activa el gratuito, que incluye una cantidad limitada de uso al mes.

    **Crear la configuración**

    1. En la carpeta del *stack*, crea `workspace/sdd/mcp-duckdb` y ábrela en *VS Code* con *File → Open Folder*. Abre esa carpeta y no el *stack* completo, porque la configuración se busca en la raíz de la carpeta abierta.
    2. Cuando pregunte si confías en los autores de los ficheros, responde que sí. En el modo restringido, el servidor no arranca.
    3. Crea en esa carpeta el fichero `.mcp.json`, con el punto delante:

        ```json
        {
          "mcpServers": {
            "duckdb": {
              "type": "stdio",
              "command": "docker",
              "args": [
                "exec", "-i", "iabd-de-sdd",
                "uvx", "mcp-server-motherduck==1.1.1",
                "--db-path", "/workspace/notebooks/proyecto/retail.duckdb",
                "--init-sql", "SET enable_external_access = false"
              ],
              "tools": ["*"]
            }
          }
        }
        ```

        La línea `tools` indica que el asistente puede usar todas las herramientas del servidor.

    **Comprobar la conexión**

    1. Abre la paleta de comandos con ++ctrl+shift+p++ (++cmd+shift+p++ en *macOS*) y ejecuta *Chat: Open Customizations*.
    2. Entra en *MCP Servers*. Debe aparecer `duckdb` y estar activado.
    3. Si no arranca, abre su menú *...* y elige *Show Output* para leer el error. Cuando lo corrijas, usa *Restart Server* en ese mismo menú.

    **Preguntar**

    1. Abre el chat y crea una conversación con *New Chat* (*+*).
    2. En el desplegable *Session Target*, elige *Copilot*.
    3. Comprueba que el selector de permisos del cuadro de texto está en *Manual permissions*, que es el valor inicial. Así te preguntará antes de actuar.
    4. Escribe la pregunta del paso 5. Cuando quiera usar una herramienta de `duckdb`, revisa el SQL y pulsa *Allow Once* para permitir solo esa llamada, o *Skip* para rechazarla.
    5. Despliega la llamada en la conversación para ver la consulta y las filas que ha recibido. Si no hay ninguna llamada a `duckdb`, el asistente ha respondido sin consultar la base de datos.

    !!! note "Si encuentras ejemplos con .vscode/mcp.json"
        Es el formato anterior de *VS Code*, que usa la clave `servers` en lugar de `mcpServers`. *Copilot* no lee ese fichero directamente, así que usa `.mcp.json`. Las diferencias están en su [referencia de configuración](https://code.visualstudio.com/docs/agents/reference/mcp-configuration).

=== "Claude Code"

    Aquí también se ejecuta el asistente en tu equipo y el servidor en el contenedor, unidos por `docker exec -i`.

    1. Crea un fichero `.mcp.json` en la raíz de la carpeta desde la que trabajas:

        ```json
        {
          "mcpServers": {
            "duckdb": {
              "type": "stdio",
              "command": "docker",
              "args": [
                "exec", "-i", "iabd-de-sdd",
                "uvx", "mcp-server-motherduck==1.1.1",
                "--db-path", "/workspace/notebooks/proyecto/retail.duckdb",
                "--init-sql", "SET enable_external_access = false"
              ]
            }
          }
        }
        ```

    2. Abre *Claude Code* en esa carpeta y acepta el servidor cuando te pregunte si confías en él.
    3. Comprueba con la orden `/mcp` que está conectado.

Si usas otro asistente, busca en su documentación dónde se configuran los servidores MCP locales (también llamados *stdio*). La orden y los argumentos son los mismos.

## 5. Hacer la primera pregunta

Empezamos con una pregunta cuya respuesta ya conocemos. En una conversación nueva, escribe:

```text
Usa la base de datos de DuckDB. ¿Cuánto ha ingresado cada departamento?
Calcúlalo a partir de las líneas de pedido, sin usar la tabla referencia,
y muéstrame la consulta que has ejecutado.
```

El asistente pedirá permiso antes de usar cada herramienta. Lee el SQL antes de aceptarlo y, mientras lo pruebas, no elijas la opción de permitir siempre (lo hará cada vez que vaya a ejecutar alguna *tool*). Si *OpenCode* te pide permiso para usar el terminal, recházalo y recuérdale que use las herramientas de `duckdb`.

El resultado debe coincidir con la tabla `referencia` que calculaste en la sesión 2, cuyo total es 34.322.619,93. Si no coincide, revisa las combinaciones de la consulta.

<figure markdown="span">
  ![Prompt en OpenCode y resultado del MCP de DuckDB](../images/opencode-duckdb.png)
  <figcaption>Prompt en OpenCode y resultado del MCP de DuckDB</figcaption>
</figure>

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

El fichero no se sube a ningún sitio, pero el resultado de cada consulta se envía al proveedor del modelo como parte de la conversación. Si el asistente ejecuta `FROM customers LIMIT 100`, esas cien filas salen de tu equipo. Ocurre igual con los modelos gratuitos de *OpenCode*, así que revisa sus condiciones de uso. En el plan gratuito de *Copilot*, el uso de tus datos para mejorar el producto está activado por defecto y se cambia en *Copilot Settings*, en *GitHub*. Los resultados solo se quedan en tu equipo si el modelo también está en él, por ejemplo con *Ollama*.

Con `retail_db` no hay problema, porque los datos son ficticios. No conectes de esta forma una base de datos con datos personales, como un listado de alumnado, sin seudonimizarla antes y sin comprobar qué permite tu centro.

El servidor devuelve como máximo 1.024 filas por consulta. Puedes reducirlas añadiendo `"--max-rows", "100"` a los argumentos.

## Usar otros ficheros

Para consultar otra base de datos, cambia la ruta de `--db-path`. Debe estar dentro de `/workspace`, que es la carpeta `workspace` del *stack* en tu equipo.

Si necesitas tener dos bases de datos a la vez, añade otra entrada con un nombre distinto junto a `duckdb`. En *OpenCode*, añade también su regla en `permissions`.

!!! abstract "Para ir más allá"
    El asistente solo conoce los nombres de las tablas y de las columnas. Desde un cuaderno, documenta con [`COMMENT ON`](https://duckdb.org/docs/1.5/sql/statements/comment_on) qué significa `order_status` y qué pedidos cuentan como venta. El servidor envía esos comentarios al asistente. Cierra la conexión, repite las preguntas en una conversación nueva y compara las respuestas.

## Si algo falla

| Qué ocurre | Qué revisar |
| --- | --- |
| El servidor aparece como desconectado | Que `sdd` esté arrancado (`docker compose ps`) y que `uv` esté instalado (paso 1). Si es la primera vez, repite el paso 2 para que descargue los paquetes antes de abrir el asistente |
| *OpenCode* sigue mostrando `No MCP servers configured` | Que estés en la carpeta de `opencode.json` y que el servidor esté dentro de `mcp.servers`. En la versión 1 de *OpenCode* iba directamente en `mcp`, y muchos ejemplos de internet siguen así |
| `Could not set lock on file` | Un cuaderno tiene el fichero abierto para escribir. Ejecuta `con.close()` o reinicia el *kernel* |
| `spawn docker ENOENT` | *Claude Desktop* o *VS Code* no encuentran `docker`. Escribe su ruta completa en `command`: la obtienes con `where docker` en el símbolo del sistema de *Windows* y con `which docker` en *macOS* y *Linux* |
| *Claude Desktop* no muestra el servidor | Que el JSON sea válido y que hayas cerrado la aplicación por completo. En algunas instalaciones de *Windows* se ha notificado que [*Edit Config* abre un fichero distinto del que lee la aplicación](https://github.com/anthropics/claude-code/issues/26073) |

El error se puede ver al repetir el paso 2, sin `2>/dev/null`, y en los registros del asistente. Los de *Claude Desktop* están en ficheros `mcp-server-duckdb.log`.

## En tu aula

!!! tip "Traslado al aula"
    - Reparte la misma pregunta a todo el grupo y compara las consultas que ha generado cada asistente. Las diferencias suelen estar en qué se cuenta como venta.
    - Pide que entreguen la consulta, el resultado y la comprobación, no solo la respuesta del asistente.
    - Comprueba antes qué asistentes puede usar tu alumnado, según su edad y las normas del centro.
