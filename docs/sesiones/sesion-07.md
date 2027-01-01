---
title: "Sesión 7. Calidad y orquestación con Airflow"
description: "Perfilar los datos, decidir qué problemas detienen el pipeline y programarlo con un DAG de Airflow"
---

# Sesión 7. Calidad y orquestación con Airflow

El informe del proyecto depende de varias órdenes que lanzamos a mano, y en la sesión 6 vimos que una venta errónea puede llegar hasta él sin que falle ninguna prueba. En esta sesión decidimos qué problemas de los datos deben detener el *pipeline* y dejamos que *Airflow* lo ejecute, en orden, cada día.

## Objetivos

Al terminar la sesión, serás capaz de:

- Perfilar una tabla y decidir qué hacer con cada problema que encuentres.
- Escribir pruebas de calidad con la severidad adecuada.
- Definir un DAG con sus tareas, dependencias y reintentos.
- Comprobar en la interfaz de *Airflow* qué ha fallado y qué no se ha llegado a ejecutar.

## Dónde estamos

<figure markdown="1">
  <picture>
    <source media="(max-width: 600px)" srcset="../images/07ciclo-dato-movil.svg">
    <img src="../images/07ciclo-dato.svg" alt="Ciclo del dato del curso, con la parte de esta sesión resaltada: Calidad y orquestación">
  </picture>
  <figcaption>En color, lo que trabajamos hoy. En tono suave, lo que ya hemos visto. En gris, lo que veremos más adelante.</figcaption>
</figure>

## Plan de la sesión

Igual que en las sesiones anteriores, hay un bloque de teoría, una actividad y un bloque de traslado al aula. La actividad continúa el proyecto del curso. Las consultas se hacen en un cuaderno, y el DAG es un fichero *Python* que se guarda en la carpeta del *stack*.

La sesión está planificada para 3h de duración, con tiempo para la lectura y la propuesta de actividad. Los bloques suman 2 h y 45 min, y el resto queda de margen.

| Tiempo | Qué hacemos |
| --- | --- |
| 35 min | Calidad del dato: perfilar, decidir y probar |
| 35 min | Conceptos de *Airflow* y primer DAG |
| 25 min | Orquestar la carga, la transformación y las pruebas |
| 70 min | Actividad |

La cápsula [¿Y con IA?](../ia/sesion-07.md) es opcional y no cuenta en las 3 h.

## Antes de empezar

Si tienes otra receta en marcha, detenla. Después arranca `elt`, que incluye *Airflow*, el nodo `lab`, *MySQL* y *MinIO*. La primera vez tarda bastante más, porque hay que construir la imagen de *Airflow*, así que conviene hacerlo antes de la sesión:

```bash
docker compose --profile elt up -d --build
```

Cuando `airflow-apiserver` aparezca como `healthy` en `docker compose ps`, entra en <http://localhost:8082> con el usuario `admin` y la contraseña `admin`.

Para la actividad necesitas `carga.py`, de la [sesión 5](sesion-05.md#actividad-de-la-sesion), el proyecto `proyecto_retail` de *dbt*, de la [sesión 6](sesion-06.md#actividad-de-la-sesion), y `referencia.parquet`.

??? tip "Si trabajas en *Linux*"
    *Airflow* se ejecuta con un usuario distinto del de `lab` y no puede modificar los ficheros que has creado desde allí. Dale permiso antes de empezar la actividad, y repítelo si vuelves a crear alguno:

    ```bash
    docker compose exec lab chmod -R a+rwX /workspace/notebooks/proyecto /workspace/dbt
    ```

## Orden de lectura

Igual que en las sesiones anteriores, la columna "En la sesión" indica los apartados que se van a leer y comentar, y la columna "Para profundizar", los que conviene leer después.

Comenzaremos por la calidad: qué dimensiones tiene, cómo se perfila una tabla y cómo se pasa de un hallazgo a una prueba, con su severidad. A continuación, veremos los conceptos de *Airflow* y los pondremos en marcha con un DAG de una sola tarea. Finalmente, seguiremos los casos 2 y 3, que encadenan *dlt* y *dbt* y añaden una puerta de calidad antes de publicar.

El único código que hay que ejecutar durante la lectura es el del primer DAG. El resto se lee sin crear los ficheros, porque en la actividad lo aplicarás a tu proyecto.

Las lecturas de la sesión están en dos páginas de los apuntes: [Calidad del dato](https://aitor-medrano.github.io/iabd/de/calidad.html) y [Orquestación con Airflow](https://aitor-medrano.github.io/iabd/de/airflow.html). Cada fila de la tabla es uno de los bloques del [plan de la sesión](#plan-de-la-sesion), con la página y los apartados que le corresponden:

| Bloque | En la sesión | Para profundizar |
| --- | --- | --- |
| Calidad del dato: perfilar, decidir y probar (35 min) | Calidad del dato: [qué es la calidad del dato](https://aitor-medrano.github.io/iabd/de/calidad.html#que-es-la-calidad-del-dato)<br>[Caso 1: perfilar antes de exigir](https://aitor-medrano.github.io/iabd/de/calidad.html#caso-1-perfilar-antes-de-exigir), completo<br>[Caso 2: probar las fuentes](https://aitor-medrano.github.io/iabd/de/calidad.html#caso-2-probar-las-fuentes): [severidad y umbrales](https://aitor-medrano.github.io/iabd/de/calidad.html#severidad-y-umbrales)<br>[Caso 3: reglas de negocio](https://aitor-medrano.github.io/iabd/de/calidad.html#caso-3-reglas-de-negocio): [pruebas singulares](https://aitor-medrano.github.io/iabd/de/calidad.html#pruebas-singulares) | [Frescura](https://aitor-medrano.github.io/iabd/de/calidad.html#frescura), [caso 4: probar la lógica de los modelos](https://aitor-medrano.github.io/iabd/de/calidad.html#caso-4-probar-la-logica-de-los-modelos), [caso 5: la puerta de calidad](https://aitor-medrano.github.io/iabd/de/calidad.html#caso-5-la-puerta-de-calidad) y [caso 6: calidad fuera de dbt](https://aitor-medrano.github.io/iabd/de/calidad.html#caso-6-calidad-fuera-de-dbt) |
| Conceptos de *Airflow* y primer DAG (35 min) | Orquestación con Airflow: [conceptos](https://aitor-medrano.github.io/iabd/de/airflow.html#conceptos): [DAG](https://aitor-medrano.github.io/iabd/de/airflow.html#dag), [tareas y operadores](https://aitor-medrano.github.io/iabd/de/airflow.html#tareas-y-operadores), [ejecuciones y estados](https://aitor-medrano.github.io/iabd/de/airflow.html#ejecuciones-y-estados), [programación y fecha lógica](https://aitor-medrano.github.io/iabd/de/airflow.html#programacion-y-fecha-logica) e [idempotencia](https://aitor-medrano.github.io/iabd/de/airflow.html#idempotencia)<br>[Caso 1: hola Airflow](https://aitor-medrano.github.io/iabd/de/airflow.html#caso-1-hola-airflow): [un DAG con una tarea](https://aitor-medrano.github.io/iabd/de/airflow.html#un-dag-con-una-tarea), [viéndolo en la interfaz](https://aitor-medrano.github.io/iabd/de/airflow.html#viendolo-en-la-interfaz) y [ejecutando el DAG](https://aitor-medrano.github.io/iabd/de/airflow.html#ejecutando-el-dag) | [Arquitectura](https://aitor-medrano.github.io/iabd/de/airflow.html#arquitectura), [momentos e intervalos](https://aitor-medrano.github.io/iabd/de/airflow.html#momentos-e-intervalos), [añadiendo una segunda tarea](https://aitor-medrano.github.io/iabd/de/airflow.html#anadiendo-una-segunda-tarea), [probando sin el *scheduler*](https://aitor-medrano.github.io/iabd/de/airflow.html#probando-sin-el-scheduler) y [*backfill*](https://aitor-medrano.github.io/iabd/de/airflow.html#backfill) |
| Orquestar la carga, la transformación y las pruebas (25 min) | Orquestación con Airflow: [caso 2, orquestando el *pipeline* ELT](https://aitor-medrano.github.io/iabd/de/airflow.html#caso-2-orquestando-el-pipeline-elt): [el DAG](https://aitor-medrano.github.io/iabd/de/airflow.html#el-dag), [una sola escritura a la vez](https://aitor-medrano.github.io/iabd/de/airflow.html#una-sola-escritura-a-la-vez) y [cuando algo falla](https://aitor-medrano.github.io/iabd/de/airflow.html#cuando-algo-falla)<br>[Caso 3: el *quality gate*](https://aitor-medrano.github.io/iabd/de/airflow.html#caso-3-el-quality-gate): [publicando en MinIO](https://aitor-medrano.github.io/iabd/de/airflow.html#publicando-en-minio) | [Caso extra: programación orientada a datos con *assets*](https://aitor-medrano.github.io/iabd/de/airflow.html#caso-extra-programacion-orientada-a-datos-con-assets) |

Los elementos más importantes vienen resumidos en las [diapositivas de la sesión](../slides/slides-07.pdf). Conviene leerlas después de la sesión para repasar los conceptos.

<iframe src="../slides/slides-07.pdf#navpanes=0&view=FitH"
        title="Diapositivas de la sesión 7" loading="lazy"
        style="width: 100%; aspect-ratio: 16 / 10; border: 0;"></iframe>

## Ideas clave

1. Primero se perfila y después se exige. Una prueba escrita sin mirar los datos suele fallar por un motivo que ya se conocía.
2. No todos los problemas merecen detener el *pipeline*. Con `warn` queda constancia y con `error` se para.
3. Una prueba singular es una consulta que devuelve las filas que incumplen una regla. Si no devuelve ninguna, pasa.
4. *Airflow* no transforma los datos. Lanza las herramientas que lo hacen, en orden, y guarda el resultado de cada ejecución.
5. Reintentar sirve para los fallos pasajeros. Una prueba que falla volverá a fallar con los mismos datos.
6. Una tarea idempotente se puede repetir sin duplicar ni perder nada. Sin eso, los reintentos son peligrosos.
7. Quien consume los datos debe leer lo publicado, no la base de datos de trabajo. Así, cuando algo falla, sigue viendo la última versión buena.

## Actividad de la sesión

En la sesión 6 una venta de un producto inexistente acabó en el informe, dentro de `(desconocido)`, y ninguna prueba avisó. Vamos a evitar que vuelva a ocurrir: decidiremos qué se comprueba, publicaremos el informe solo cuando sea correcto y dejaremos que *Airflow* haga todo el recorrido.

Si un paso te lleva más de cinco minutos, abre su pista. Lo importante es entender el resultado, no escribir todo el código.

Crea el cuaderno `/workspace/notebooks/sesion-07.ipynb`:

```python
import duckdb

PROYECTO = "/workspace/notebooks/proyecto"
con = duckdb.connect(f"{PROYECTO}/retail_elt.duckdb", read_only=True)
```

1. Perfila los datos antes de escribir ninguna prueba.

    1. Empieza por los productos. ¿Qué te llama la atención?

        ```python
        con.sql("SUMMARIZE raw.products").show(max_width=200)
        ```

    1. Cuenta los problemas de integridad del catálogo:

        ```python
        con.sql("""
            SELECT count(*) AS productos_sin_categoria
            FROM raw.products
            ANTI JOIN raw.categories ON product_category_id = category_id
        """).show()

        con.sql("""
            SELECT count(*) AS categorias_sin_departamento
            FROM raw.categories
            ANTI JOIN raw.departments ON category_department_id = department_id
        """).show()
        ```

    1. ¿Se ha vendido alguno de esos productos? Escribe la consulta que lo averigua. La respuesta cambia lo que harás después.

        ??? tip "Pista"
            ```python
            con.sql("""
                SELECT count(DISTINCT p.product_id) AS productos_con_problemas,
                       count(i.order_item_id)       AS lineas_vendidas
                FROM raw.products p
                LEFT JOIN raw.categories c  ON c.category_id = p.product_category_id
                LEFT JOIN raw.departments d ON d.department_id = c.category_department_id
                LEFT JOIN raw.order_items i ON i.order_item_product_id = p.product_id
                WHERE d.department_id IS NULL OR p.product_price = 0
            """).show()
            ```

    1. Cuenta los pedidos que no tienen líneas y los productos con precio 0:

        ```python
        con.sql("""
            SELECT (SELECT count(*) FROM raw.orders
                    ANTI JOIN raw.order_items ON order_item_order_id = order_id) AS pedidos_sin_lineas,
                   (SELECT count(*) FROM raw.products WHERE product_price = 0)   AS productos_precio_0
        """).show()
        ```

        Un pedido sin líneas, ¿dirías que es un error de los datos o un comportamiento normal de la tienda? ¿A quién se lo preguntarías?

2. Decide qué hacer con cada hallazgo y completa la tabla en una celda *Markdown*. Hay tres opciones: no hacer nada, avisar o detener el *pipeline*. Justifica cada una por el efecto que tendría en el informe.

    | Hallazgo | Filas | ¿Cambia los ingresos? | Decisión |
    | --- | --- | --- | --- |
    | Productos sin categoría | | | |
    | Categorías sin departamento | | | |
    | Productos con precio 0 | | | |
    | Pedidos sin líneas | | | |
    | Venta de un producto que no existe | | | |

    Cierra la conexión con `con.close()` antes de continuar, para que *dbt* pueda escribir.

3. Convierte las decisiones en pruebas de *dbt*.

    1. En `models/staging/_retail_sources.yml`, añade una prueba `relationships` a cada una de las dos relaciones del catálogo, con la severidad que has decidido. Esta es la de los productos:

        ```yaml
              - name: products
                columns:
                  - name: product_category_id
                    data_tests:
                      - relationships:
                          arguments:
                            to: source('src_retail_db', 'categories')
                            field: category_id
                          config:
                            severity: ...
        ```

        La de las categorías es igual, sobre `category_department_id` y con `departments` como destino.

        ??? tip "Pista"
            Así queda la lista de tablas del fichero:

            ```yaml
                  - name: departments
                  - name: categories
                    columns:
                      - name: category_department_id
                        data_tests:
                          - relationships:
                              arguments:
                                to: source('src_retail_db', 'departments')
                                field: department_id
                              config:
                                severity: ...
                  - name: products
                    columns:
                      - name: product_category_id
                        data_tests:
                          - relationships:
                              arguments:
                                to: source('src_retail_db', 'categories')
                                field: category_id
                              config:
                                severity: ...
                  - name: customers
                  - name: orders
                  - name: order_items
            ```

            La severidad puede ser `warn` o `error`.

    1. Crea la carpeta `tests` y, dentro, la prueba singular `ventas_con_departamento.sql`. Debe devolver las líneas de `fact_ventas` cuyo producto está en el departamento `(sin asignar)` o `(desconocido)`:

        ```sql
        select v.linea_id, v.pedido_id, p.nombre, p.departamento, v.importe
        from {{ ref('fact_ventas') }} v
        ...
        ```

        ??? tip "Pista"
            ```sql
            join {{ ref('dim_producto') }} p on ...
            where p.departamento in (...)
            ```

    1. Ejecuta las pruebas y mira con qué código termina la orden. ¿Por qué será importante ese número para *Airflow*?

        ```bash
        cd /workspace/dbt/proyecto_retail
        dbt test --profiles-dir /workspace/dbt/iabd
        echo $?
        ```

4. Publica el informe fuera de la base de datos de trabajo.

    1. Copia el *script* [`publicar.py` de los apuntes](https://aitor-medrano.github.io/iabd/de/airflow.html#publicando-en-minio) en `/workspace/notebooks/proyecto/publicar.py` y adáptalo: la base de datos es `retail_elt.duckdb`, el destino es `s3://warehouse/proyecto` y solo hay que publicar `ingresos_por_departamento`.

        ??? tip "Pista"
            Solo cambian las tres constantes del principio:

            ```python
            BD = "/workspace/notebooks/proyecto/retail_elt.duckdb"
            DESTINO = "s3://warehouse/proyecto"
            MARTS = ["ingresos_por_departamento"]
            ```

    1. Ejecútalo desde un terminal de `lab` y comprueba que el fichero está en *MinIO*:

        ```bash
        python /workspace/notebooks/proyecto/publicar.py
        mc ls local/warehouse/proyecto/
        ```

    1. ¿Qué pasa con la versión anterior del informe si lo vuelves a ejecutar? ¿Es idempotente?

5. Escribe el DAG. Crea el fichero `airflow/dags/proyecto_retail.py` en la carpeta del *stack*, desde tu equipo.

    1. Este DAG es el [de los apuntes](https://aitor-medrano.github.io/iabd/de/airflow.html#el-dag), con las rutas del proyecto. `carga.py` busca sus credenciales y su base de datos en la carpeta desde la que se ejecuta, y por eso cada tarea indica la suya en `cwd`. Completa `probar`, `publicar` y el orden:

        ```python
        from datetime import timedelta

        import pendulum
        from airflow.providers.standard.operators.bash import BashOperator
        from airflow.sdk import CronTriggerTimetable, dag

        PROYECTO = "/workspace/notebooks/proyecto"
        DBT = "/workspace/dbt/proyecto_retail"
        PERFIL = "/workspace/dbt/iabd"

        @dag(
            schedule=CronTriggerTimetable("0 6 * * *", timezone="Europe/Madrid"),
            start_date=pendulum.datetime(2027, 2, 1, tz="Europe/Madrid"),
            catchup=False,
            max_active_runs=1,
            default_args={
                "retries": 1,
                "retry_delay": timedelta(seconds=30),
                "pool": "duckdb",
            },
            tags=["proyecto"],
        )
        def proyecto_retail():
            extraer = BashOperator(
                task_id="extraer",
                bash_command="$ELT_BIN/python carga.py",
                cwd=PROYECTO,
            )

            transformar = BashOperator(
                task_id="transformar",
                bash_command=f"$ELT_BIN/dbt run --profiles-dir {PERFIL}",
                cwd=DBT,
            )

            probar = ...

            publicar = ...

            extraer >> ...

        proyecto_retail()
        ```

        ??? tip "Pista"
            `probar` es como `transformar`, con `dbt test`, y `publicar` es como `extraer`, con `publicar.py`. El orden se escribe con `>>`:

            ```python
            extraer >> transformar >> probar >> publicar
            ```

    1. ¿Cuál de las cuatro tareas no debería reintentarse? Añádele `retries=0`.

    1. Comprueba que *Airflow* lo ha leído sin errores:

        ```bash
        docker compose exec airflow-scheduler airflow dags list-import-errors
        docker compose exec airflow-scheduler airflow dags list
        ```

6. Activa el DAG en la interfaz y lánzalo.

    1. ¿Cuánto tarda cada tarea? ¿Cuál es la más lenta?

    1. Busca en el registro de `probar` los avisos del catálogo. ¿Por qué la tarea ha terminado bien si hay pruebas que no se cumplen?

    1. Compara lo que se ha publicado con la referencia. No debe quedar ninguna fila:

        ```python
        import os

        con = duckdb.connect()
        con.execute(f"""
            LOAD httpfs;
            CREATE SECRET minio (
                TYPE s3, KEY_ID '{os.environ["AWS_ACCESS_KEY_ID"]}',
                SECRET '{os.environ["AWS_SECRET_ACCESS_KEY"]}',
                ENDPOINT 'minio:9000', URL_STYLE 'path', USE_SSL false)
        """)

        PUBLICADO = "s3://warehouse/proyecto/ingresos_por_departamento.parquet"
        con.sql(f"""
            SELECT departamento, ingresos FROM '{PUBLICADO}'
            EXCEPT
            FROM '{PROYECTO}/referencia.parquet'
        """).show()
        ```

7. Repite la venta errónea de la sesión 6, desde un terminal de tu equipo:

    ```bash
    docker compose exec mysql-retail mysql -u iabd -piabd retail_db -e "INSERT INTO order_items (order_item_order_id, order_item_product_id, order_item_quantity, order_item_subtotal, order_item_product_price) VALUES (1, 9999, 1, 100, 100)"
    ```

    1. Antes de lanzar el DAG, escribe en qué estado crees que terminará cada tarea.

    1. Lánzalo y compáralo con tu predicción. ¿Qué diferencia hay entre `failed` y `upstream_failed`?

    1. Consulta el informe en los dos sitios: en `retail_elt.duckdb` y en lo publicado en *MinIO*. ¿Cuál de los dos es correcto? ¿Qué habría visto dirección si leyera directamente de la base de datos?

        ??? tip "Pista"
            ```python
            trabajo = duckdb.connect(f"{PROYECTO}/retail_elt.duckdb", read_only=True)
            trabajo.sql("SELECT departamento, ingresos FROM ingresos_por_departamento").show()
            trabajo.close()

            con.sql(f"SELECT departamento, ingresos FROM '{PUBLICADO}'").show()
            ```

    1. Borra la línea y vuelve a lanzar el DAG completo. ¿Habría bastado con repetir la tarea `probar`?

        ```bash
        docker compose exec mysql-retail mysql -u iabd -piabd retail_db -e "DELETE FROM order_items WHERE order_item_product_id = 9999"
        ```

8. Amplía la ficha del origen en una celda *Markdown*:
    - Qué se comprueba en cada ejecución, y qué ocurre si no se cumple.
    - A qué hora se actualiza el informe y cómo sabría dirección que hoy no se ha actualizado.
    - Una sola venta errónea ha dejado sin actualizar el informe entero. ¿Te parece bien? Volveremos a esta pregunta en la sesión 10.

!!! abstract "Para ir más allá"
    - Sustituye el `warn` de los productos por dos umbrales, `warn_if` y `error_if`, para que avise con los 24 actuales y falle si algún día pasan de 50.
    - Lanza un *backfill* de tres días. ¿Qué hay de distinto entre los tres informes? Relaciónalo con que `carga.py` copia siempre las tablas completas.

!!! example "¿Y con IA? (opcional, 15-20 min)"
    Pide a un asistente un DAG y revisa si se puede repetir una ejecución sin duplicar datos. Está en la cápsula [Un DAG escrito por un asistente](../ia/sesion-07.md).

## En tu aula

!!! tip "Traslado al aula"
    - RA y CE: RABDA.4 (CEBDA.4a, CEBDA.4b, CEBDA.4c y CEBDA.4e) y RABDA.2 (CEBDA.2c).
    - Secuenciación: con el alumnado conviene separarla en dos, unas 3 h de calidad y otras 5 h de *Airflow*. La calidad puede ir justo después de *dbt*, porque usa el mismo proyecto. Antes de orquestar el *pipeline*, deja que lo ejecuten a mano varias veces.
    - Actividades para el alumnado: las de [Calidad del dato](https://aitor-medrano.github.io/iabd/de/calidad.html#actividades) y las de [Airflow](https://aitor-medrano.github.io/iabd/de/airflow.html#actividades). La tabla de decisiones del punto 2 funciona bien en grupos, porque no hay una única respuesta y tienen que defenderla.

    Errores típicos:

    - Escribir todas las pruebas con severidad `error` y acabar desactivándolas porque el *pipeline* nunca termina.
    - Llamar a la función decorada con `@dag` solo en la definición y olvidar la llamada final. El DAG no aparece y no hay ningún error.
    - Usar rutas relativas sin `cwd`. La tarea acaba en verde y los datos se quedan en una carpeta temporal que desaparece.
    - Dejar un cuaderno conectado a la base de datos en modo escritura y que la tarea falle por el bloqueo.
    - Confundir la fecha lógica con la hora a la que se ejecuta el DAG.
