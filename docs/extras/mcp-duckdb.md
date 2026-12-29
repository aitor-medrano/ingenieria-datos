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

También puedes usar *Claude Code*, que viene instalado en el mismo contenedor, o conectar *VS Code* o *Claude Desktop* desde tu equipo. El servidor es siempre el mismo. En los dos últimos casos, el asistente queda fuera del contenedor.

## Antes de empezar

Necesitas:

- El fichero `/workspace/notebooks/proyecto/retail.duckdb`, que creaste en la [actividad de la sesión 2](../sesiones/sesion-02.md#actividad-de-la-sesion).
- El contenedor `sdd` arrancado. La primera vez se construye la imagen, que tarda unos minutos:

    ```bash
    docker compose --profile sdd up -d
    ```

- Un asistente. Con *OpenCode* basta con [conectar un modelo](https://aitor-medrano.github.io/iabd/sdd/stack-docker-sdd.html#los-agentes), por ejemplo uno de los gratuitos que ofrece o uno de *Ollama* en tu equipo. *VS Code* necesita una cuenta de *GitHub*; *Claude Desktop*, una de *Claude*, y *Claude Code*, una cuenta de pago o una licencia del centro.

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

El servidor se ejecuta siempre en el contenedor `sdd`. Lo que cambia es desde dónde lo lanza el asistente:

| Asistente | Dónde se ejecuta | Cómo lanza el servidor | Configuración |
| --- | --- | --- | --- |
| *OpenCode* | En el contenedor | `uvx ...` | `opencode.json` |
| *VS Code* | En tu equipo | `docker exec -i iabd-de-sdd uvx ...` | `.mcp.json` |
| *Claude Desktop* | En tu equipo | `docker exec -i iabd-de-sdd uvx ...` | `claude_desktop_config.json` |
| *Claude Code* | En el contenedor | `uvx ...` | La crea `claude mcp add` |

`docker exec -i` lanza el servidor dentro de `sdd` y mantiene abierta la entrada estándar, por la que se comunican los dos programas. El contenedor tiene que estar arrancado antes de abrir el asistente.

Los asistentes que trabajan sobre una carpeta, que son todos menos *Claude Desktop*, usarán la misma. Créala en el terminal del contenedor:

```bash
mkdir -p /workspace/sdd/mcp-duckdb
cd /workspace/sdd/mcp-duckdb
```

En tu equipo es `workspace/sdd/mcp-duckdb`, dentro del *stack*, así que puedes crear los ficheros de configuración con tu editor.

Elige la pestaña del asistente que vayas a usar:

=== "OpenCode"

    1. Crea en la carpeta el fichero `opencode.json`:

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

    2. Comprueba que se conecta. Al principio puede responder `No MCP servers configured` o `pending`. Repite la orden a los pocos segundos:

        ```bash
        opencode mcp list
        # ✓ duckdb  connected
        ```

    3. Abre el agente con `opencode`, siempre desde esta carpeta, porque la configuración solo se aplica en ella.

    El apartado `permissions` es importante. *OpenCode* también puede ejecutar órdenes y modificar ficheros, y [por defecto lo hace sin preguntar](https://opencode.ai/docs/permissions/). Podría abrir la base de datos con *Python*, sin pasar por el servidor MCP y sin sus límites. Con estas reglas pide permiso antes de usar el terminal, de editar un fichero y de lanzar cada consulta.

=== "VS Code"

    El asistente de *VS Code* es *GitHub Copilot*. Abre *VS Code* de forma normal: no hace falta conectarlo al contenedor ni instalar una extensión de *DuckDB*.

    1. Actualiza *VS Code* e [inicia sesión en *Copilot*](https://code.visualstudio.com/docs/copilot/setup), desde *Sign In* en la barra de título. Si tu cuenta no tiene un plan, se activa el gratuito, que incluye una cantidad limitada de uso al mes.

    2. Abre la carpeta `mcp-duckdb` con *File → Open Folder*. Cuando pregunte si confías en los autores de los ficheros, responde que sí. No abras el *stack* completo, porque la configuración se busca en la raíz de la carpeta abierta.

    3. Crea en la carpeta el fichero `.mcp.json`, con el punto delante. La línea `tools` indica que el asistente puede usar todas las herramientas del servidor:

        ```json title=".mcp.json"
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

    4. Comprueba la conexión. Abre la paleta de comandos con ++ctrl+shift+p++ (++cmd+shift+p++ en *macOS*), ejecuta *Chat: Open Customizations* y entra en *MCP Servers*. Debe aparecer `duckdb` activado. Si no arranca, abre su menú *...* y elige *Show Output* para leer el error. Cuando lo corrijas, usa *Restart Server*.

        <figure markdown="span">
          ![Servidor MCP local en VSCode](../images/vscode-mcp-servers.png)
          <figcaption>Servidor MCP local en VSCode</figcaption>
        </figure>

    5. Abre el chat, crea una conversación con *New Chat* (*+*) y elige *Copilot* en el desplegable *Session Target*. Deja el selector de permisos en *Manual permissions*, que es el valor inicial, para que pregunte antes de actuar.

    Cuando quiera usar una herramienta de `duckdb`, revisa el SQL y pulsa *Allow Once* para permitir solo esa llamada, o *Skip* para rechazarla. Al desplegar la llamada verás la consulta y las filas que ha recibido. Si no hay ninguna, el asistente ha respondido sin consultar la base de datos.

    !!! note "Si encuentras ejemplos con .vscode/mcp.json"
        Es el formato anterior, que usa la clave `servers` en lugar de `mcpServers`. *Copilot* no lee ese fichero directamente, y *VS Code* prevé retirar en febrero de 2027 el modo que lo utiliza. Las diferencias están en su [referencia de configuración](https://code.visualstudio.com/docs/agents/reference/mcp-configuration).

=== "Claude Desktop"

    1. Abre los ajustes, entra en *Aplicación de escritorio*, abajo del todo, y después en *Extensiones*. En el apartado *Servidores MCP locales*, pulsa *Editar configuración*. La configuración está en el fichero `claude_desktop_config.json`.

    2. Añade el servidor. Si el fichero ya tiene contenido, incorpora la clave `mcpServers` sin borrar lo demás:

        ```json title="claude_desktop_config.json"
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

    3. Cierra la aplicación por completo, también desde el icono de la bandeja del sistema, y vuelve a abrirla. En el mismo apartado de los ajustes, `duckdb` debe aparecer *En ejecución*:

        <figure markdown="span">
          ![Ajustes de Claude Desktop, con el servidor duckdb en ejecución](../images/claude-desktop-duckdb.png)
          <figcaption>Servidor MCP local en Claude Desktop</figcaption>
        </figure>

    4. En una conversación nueva, pulsa el botón *+* del cuadro de texto y entra en *Plugins → Conectores*. Comprueba que `duckdb` está activado:

        <figure markdown="span">
          ![Menú de conectores de Claude Desktop, con duckdb activado](../images/claude-desktop-duckdb-connector.png)
          <figcaption>Conector de DuckDB en Claude Desktop</figcaption>
        </figure>

=== "Claude Code"

    Los pasos son casi los mismos que con *OpenCode*: también se maneja desde el terminal del contenedor y lanza el servidor directamente con `uvx`.

    1. Desde la carpeta, añade el servidor. Lo que va detrás de `--` es la orden que lo lanza:

        ```bash
        claude mcp add duckdb -- uvx mcp-server-motherduck==1.1.1 \
          --db-path /workspace/notebooks/proyecto/retail.duckdb \
          --init-sql "SET enable_external_access = false"
        ```

        Si también has configurado *VS Code*, avisará de que `duckdb` está definido dos veces (`Conflicting scopes`). Puedes ignorarlo, porque usa el que acabas de añadir.

    2. Crea en la carpeta el fichero `.claude/settings.json`, para que pida permiso antes de usar el terminal, de editar un fichero y de lanzar cada consulta:

        ```json title=".claude/settings.json"
        {
          "permissions": {
            "ask": ["Bash", "Edit", "mcp__duckdb__*"]
          }
        }
        ```

    3. Abre el agente con `claude`, siempre desde esta carpeta. La primera vez muestra una URL para iniciar sesión en el navegador de tu equipo. Después pregunta si confías en la carpeta. Responde que sí.

    4. Escribe `/mcp` y comprueba que `duckdb` está conectado.

    Las reglas de `ask` cumplen la misma función que el apartado `permissions` de *OpenCode*. Las versiones recientes de *Claude Code* empiezan en [modo automático](https://code.claude.com/docs/en/permission-modes), que ejecuta muchas acciones sin preguntar. Con estas reglas pregunta también en ese modo.

Si usas otro asistente, busca en su documentación dónde se configuran los servidores MCP locales (también llamados *stdio*). La orden y los argumentos son los mismos.

## 5. Hacer la primera pregunta

Empezamos con una pregunta cuya respuesta ya conocemos. En una conversación nueva, escribe:

```text
Usa la base de datos de DuckDB. ¿Cuánto ha ingresado cada departamento?
Calcúlalo a partir de las líneas de pedido, sin usar la tabla referencia,
y muéstrame la consulta que has ejecutado.
```

El asistente pedirá permiso antes de usar cada herramienta. Lee el SQL antes de aceptarlo y, mientras lo pruebas, no elijas la opción de permitir siempre. Es normal que pregunte varias veces, una por cada herramienta que usa. Si *OpenCode* o *Claude Code* te piden permiso para usar el terminal, recházalo y recuérdale que use las herramientas de `duckdb`.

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
| *Claude Code* no muestra `duckdb` | Que hayas abierto `claude` en la misma carpeta en la que lo añadiste. Compruébalo con `claude mcp list` |
| `spawn docker ENOENT` | *Claude Desktop* o *VS Code* no encuentran `docker`. Escribe su ruta completa en `command`: la obtienes con `where docker` en el símbolo del sistema de *Windows* y con `which docker` en *macOS* y *Linux* |
| *Claude Desktop* no muestra el servidor | Que el JSON sea válido y que hayas cerrado la aplicación por completo. En algunas instalaciones de *Windows* se ha notificado que [*Editar configuración* abre un fichero distinto del que lee la aplicación](https://github.com/anthropics/claude-code/issues/26073) |

El error se puede ver al repetir el paso 2, sin `2>/dev/null`, y en los registros del asistente. Los de *Claude Desktop* están en ficheros `mcp-server-duckdb.log`.

## En tu aula

!!! tip "Traslado al aula"
    - Reparte la misma pregunta a todo el grupo y compara las consultas que ha generado cada asistente. Las diferencias suelen estar en qué se cuenta como venta.
    - Pide que entreguen la consulta, el resultado y la comprobación, no solo la respuesta del asistente.
    - Comprueba antes qué asistentes puede usar tu alumnado, según su edad y las normas del centro.
