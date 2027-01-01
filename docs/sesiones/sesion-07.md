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

La sesión está planificada para 3h de duración, con tiempo para la lectura y la propuesta de actividad.

| Tiempo | Qué hacemos |
| --- | --- |
| 30 min | Calidad del dato: perfilar, decidir y probar |
| 45 min | Conceptos de *Airflow* y primer DAG |
| 30 min | Orquestar la carga, la transformación y las pruebas |
| 75 min | Actividad |

La cápsula [¿Y con IA?](../ia/sesion-07.md) es opcional y no cuenta en las 3 h.

## Antes de empezar

Si tienes otra receta en marcha, detenla. Después arranca `elt`, que incluye *Airflow*, el nodo `lab`, *MySQL* y *MinIO*. La primera vez tarda más, porque hay que construir la imagen de *Airflow*:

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

| Apuntes | En la sesión | Para profundizar |
| --- | --- | --- |
| [Calidad del dato](https://aitor-medrano.github.io/iabd/de/calidad.html) | [Qué es la calidad del dato](https://aitor-medrano.github.io/iabd/de/calidad.html#que-es-la-calidad-del-dato), [perfilar antes de exigir](https://aitor-medrano.github.io/iabd/de/calidad.html#caso-1-perfilar-antes-de-exigir), [probar las fuentes](https://aitor-medrano.github.io/iabd/de/calidad.html#caso-2-probar-las-fuentes), [severidad y umbrales](https://aitor-medrano.github.io/iabd/de/calidad.html#severidad-y-umbrales) y [pruebas singulares](https://aitor-medrano.github.io/iabd/de/calidad.html#pruebas-singulares) | [Probar la lógica de los modelos](https://aitor-medrano.github.io/iabd/de/calidad.html#caso-4-probar-la-logica-de-los-modelos), [la puerta de calidad](https://aitor-medrano.github.io/iabd/de/calidad.html#caso-5-la-puerta-de-calidad) y [calidad fuera de dbt](https://aitor-medrano.github.io/iabd/de/calidad.html#caso-6-calidad-fuera-de-dbt) |
| [Airflow: conceptos](https://aitor-medrano.github.io/iabd/de/airflow.html#conceptos) | [DAG](https://aitor-medrano.github.io/iabd/de/airflow.html#dag), [tareas y operadores](https://aitor-medrano.github.io/iabd/de/airflow.html#tareas-y-operadores), [ejecuciones y estados](https://aitor-medrano.github.io/iabd/de/airflow.html#ejecuciones-y-estados), [fecha lógica](https://aitor-medrano.github.io/iabd/de/airflow.html#programacion-y-fecha-logica), [idempotencia](https://aitor-medrano.github.io/iabd/de/airflow.html#idempotencia) y [caso 1](https://aitor-medrano.github.io/iabd/de/airflow.html#caso-1-hola-airflow) | [Arquitectura](https://aitor-medrano.github.io/iabd/de/airflow.html#arquitectura) y [backfill](https://aitor-medrano.github.io/iabd/de/airflow.html#backfill) |
| [Airflow: orquestar el pipeline](https://aitor-medrano.github.io/iabd/de/airflow.html#caso-2-orquestando-el-pipeline-elt) | [El DAG](https://aitor-medrano.github.io/iabd/de/airflow.html#el-dag), [una sola escritura a la vez](https://aitor-medrano.github.io/iabd/de/airflow.html#una-sola-escritura-a-la-vez), [cuando algo falla](https://aitor-medrano.github.io/iabd/de/airflow.html#cuando-algo-falla) y [el *quality gate*](https://aitor-medrano.github.io/iabd/de/airflow.html#caso-3-el-quality-gate) | [Assets](https://aitor-medrano.github.io/iabd/de/airflow.html#caso-extra-programacion-orientada-a-datos-con-assets) |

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

    1. ¿Todos los pedidos tienen líneas? Si no es así, ¿dirías que es un error de los datos o un comportamiento normal de la tienda? ¿A quién se lo preguntarías?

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

    1. Crea la carpeta `tests` y, dentro, la prueba singular `ventas_con_departamento.sql`. Debe devolver las líneas de `fact_ventas` cuyo producto está en el departamento `(sin asignar)` o `(desconocido)`:

        ```sql
        select v.linea_id, v.pedido_id, p.nombre, p.departamento, v.importe
        from {{ ref('fact_ventas') }} v
        ...
        ```

    1. Ejecuta las pruebas y mira con qué código termina la orden. ¿Por qué será importante ese número para *Airflow*?

        ```bash
        cd /workspace/dbt/proyecto_retail
        dbt test --profiles-dir /workspace/dbt/iabd
        echo $?
        ```

4. Publica el informe fuera de la base de datos de trabajo.

    1. Copia el *script* [`publicar.py` de los apuntes](https://aitor-medrano.github.io/iabd/de/airflow.html#publicando-en-minio) en `/workspace/notebooks/proyecto/publicar.py` y adáptalo: la base de datos es `retail_elt.duckdb`, el destino es `s3://warehouse/proyecto` y solo hay que publicar `ingresos_por_departamento`.

    1. Ejecútalo desde un terminal de `lab` y comprueba que el fichero está en *MinIO*:

        ```bash
        python /workspace/notebooks/proyecto/publicar.py
        mc ls local/warehouse/proyecto/
        ```

    1. ¿Qué pasa con la versión anterior del informe si lo vuelves a ejecutar? ¿Es idempotente?

5. Escribe el DAG. Crea el fichero `airflow/dags/proyecto_retail.py` en la carpeta del *stack*, desde tu equipo.

    1. Parte del [DAG de los apuntes](https://aitor-medrano.github.io/iabd/de/airflow.html#el-dag), cambia el nombre de la función por `proyecto_retail` y usa estas rutas:

        ```python
        PROYECTO = "/workspace/notebooks/proyecto"
        DBT = "/workspace/dbt/proyecto_retail"
        PERFIL = "/workspace/dbt/iabd"
        ```

    1. La tarea `extraer` lanza `carga.py`. El *script* busca sus credenciales y su base de datos en la carpeta desde la que se ejecuta, así que hay que indicarla en `cwd`:

        ```python
        extraer = BashOperator(
            task_id="extraer",
            bash_command="$ELT_BIN/python carga.py",
            cwd=PROYECTO,
        )
        ```

    1. Completa las tareas `transformar`, `probar` y `publicar`, y encadénalas. ¿Cuál de ellas no debería reintentarse?

        ```python
        transformar = BashOperator(
            task_id="transformar",
            bash_command=f"$ELT_BIN/dbt run --profiles-dir {PERFIL}",
            cwd=DBT,
        )
        ...
        ```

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
