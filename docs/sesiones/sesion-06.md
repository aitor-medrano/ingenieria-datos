---
title: "Sesión 6. Transformación con dbt"
description: "La estrella del proyecto como modelos de dbt: fuentes, staging, marts, dependencias, pruebas y linaje"
---

# Sesión 6. Transformación con dbt

En la sesión 3 construimos la estrella con sentencias SQL que había que ejecutar en orden. En esta sesión las convertimos en un proyecto de dbt, que deduce ese orden, deja escrito lo que sabemos de los datos y lo comprueba cada vez que se lo pedimos.

## Objetivos

Al terminar la sesión, serás capaz de:

- Organizar las transformaciones de un proyecto en `staging` y `marts`.
- Declarar las dependencias entre modelos con `source()` y `ref()`.
- Elegir entre una vista y una tabla para cada capa.
- Documentar y probar un modelo, e interpretar una prueba que falla.

## Dónde estamos

<figure markdown="1">
  <picture>
    <source media="(max-width: 600px)" srcset="../images/06ciclo-dato-movil.svg">
    <img src="../images/06ciclo-dato.svg" alt="Ciclo del dato del curso, con la parte de esta sesión resaltada: Transformación con dbt">
  </picture>
  <figcaption>En color, lo que trabajamos hoy. En tono suave, lo que ya hemos visto. En gris, lo que veremos más adelante.</figcaption>
</figure>

## Plan de la sesión

Igual que en las sesiones anteriores, hay un bloque de teoría, una actividad y un bloque de traslado al aula. La actividad continúa el proyecto del curso. Esta vez el trabajo principal son los ficheros de un proyecto de *dbt*, y el cuaderno *Jupyter* sirve para consultar el resultado.

La sesión está planificada para 3h de duración, con tiempo para la lectura y la propuesta de actividad. Los bloques suman 2 h y 45 min, y el resto queda de margen.

| Tiempo | Qué hacemos |
| --- | --- |
| 25 min | Qué aporta dbt y cómo se organiza un proyecto |
| 40 min | De las fuentes a la estrella: *staging*, dimensiones, hecho y *mart* |
| 30 min | Documentación, pruebas y linaje |
| 70 min | Actividad |

La cápsula [¿Y con IA?](../ia/sesion-06.md) es opcional y no cuenta en las 3 h.

## Antes de empezar

Seguimos con la receta `fuentes`:

```bash
docker compose --profile fuentes up -d
```

Comprueba que dbt está disponible. Deben aparecer dbt Core 1.12 y el adaptador `duckdb`:

```bash
docker compose exec lab dbt --version
```

Puede avisar de que hay versiones más recientes. En el curso usamos las del *stack*.

Para la actividad necesitas dos ficheros de `/workspace/notebooks/proyecto`: la base de datos `retail_elt.duckdb`, que creaste con *dlt* en la [actividad de la sesión 5](sesion-05.md#actividad-de-la-sesion), y `referencia.parquet`.

## Orden de lectura

Igual que en las sesiones anteriores, la columna "En la sesión" indica los apartados que se van a leer y comentar, y la columna "Para profundizar", los que conviene leer después.

Comenzaremos con el problema que resuelve *dbt*, mantener un conjunto de consultas que dependen unas de otras, y con las carpetas y ficheros que forman un proyecto. A continuación, seguiremos el caso 1, que construye la misma estrella de la sesión 3: declararemos las tablas de origen, las limpiaremos en `staging` y crearemos las dimensiones, el hecho y un informe. Finalmente, describiremos los modelos, añadiremos pruebas y veremos el linaje en el sitio de documentación.

En esta sesión los apuntes se leen sin crear los ficheros, porque en la actividad construirás el mismo proyecto paso a paso.

Todas las lecturas de la sesión están en la misma página de los apuntes, [Transformación con dbt](https://aitor-medrano.github.io/iabd/de/dbt.html). Cada fila de la tabla es uno de los bloques del [plan de la sesión](#plan-de-la-sesion), con los apartados que le corresponden:

| Bloque | En la sesión | Para profundizar |
| --- | --- | --- |
| Qué aporta dbt y cómo se organiza un proyecto (25 min) | [*Analytics engineering*](https://aitor-medrano.github.io/iabd/de/dbt.html#analytics-engineering)<br>[Estructura de un proyecto](https://aitor-medrano.github.io/iabd/de/dbt.html#estructura-de-un-proyecto): [las tres zonas](https://aitor-medrano.github.io/iabd/de/dbt.html#las-tres-zonas), [configuración](https://aitor-medrano.github.io/iabd/de/dbt.html#configuracion-dbt_projectyml) y [conexión](https://aitor-medrano.github.io/iabd/de/dbt.html#conexion-profilesyml) | [dbt Core y dbt Cloud](https://aitor-medrano.github.io/iabd/de/dbt.html#dbt-core-y-dbt-cloud) |
| De las fuentes a la estrella: *staging*, dimensiones, hecho y *mart* (40 min) | [Caso 1: creando la estrella](https://aitor-medrano.github.io/iabd/de/dbt.html#caso-1-creando-la-estrella): [fuentes de datos](https://aitor-medrano.github.io/iabd/de/dbt.html#fuentes-de-datos), [el primer modelo](https://aitor-medrano.github.io/iabd/de/dbt.html#el-primer-modelo), [creando una dimensión con `ref()`](https://aitor-medrano.github.io/iabd/de/dbt.html#creando-una-dimension-con-ref), [el hecho y el *mart*](https://aitor-medrano.github.io/iabd/de/dbt.html#el-hecho-y-el-mart) y [ejecutando el proyecto](https://aitor-medrano.github.io/iabd/de/dbt.html#ejecutando-el-proyecto) | [Las otras dos dimensiones](https://aitor-medrano.github.io/iabd/de/dbt.html#las-otras-dos-dimensiones) y [caso 2: incorporando otra fuente](https://aitor-medrano.github.io/iabd/de/dbt.html#caso-2-incorporando-otra-fuente) |
| Documentación, pruebas y linaje (30 min) | [Caso 3: documentación y prueba](https://aitor-medrano.github.io/iabd/de/dbt.html#caso-3-documentacion-y-prueba): [describimos los modelos](https://aitor-medrano.github.io/iabd/de/dbt.html#describimos-los-modelos), [primeras pruebas](https://aitor-medrano.github.io/iabd/de/dbt.html#primeras-pruebas) y [el sitio de documentación](https://aitor-medrano.github.io/iabd/de/dbt.html#el-sitio-de-documentacion) | [Corregimos las pruebas](https://aitor-medrano.github.io/iabd/de/dbt.html#corregimos-las-pruebas) y [recapitulando](https://aitor-medrano.github.io/iabd/de/dbt.html#recapitulando) |

Los elementos más importantes vienen resumidos en las [diapositivas de la sesión](../slides/slides-06.pdf). Conviene leerlas después de la sesión para repasar los conceptos.

<iframe src="../slides/slides-06.pdf#navpanes=0&view=FitH"
        title="Diapositivas de la sesión 6" loading="lazy"
        style="width: 100%; aspect-ratio: 16 / 10; border: 0;"></iframe>

## Ideas clave

1. *dbt* no mueve datos. Envía sentencias SQL al motor que ya los tiene, en nuestro caso *DuckDB*.
2. Un modelo es un `SELECT` guardado en un fichero. *dbt* lo convierte en una vista o en una tabla.
3. `source()` apunta a las tablas en crudo y `ref()`, a otro modelo. Con esas llamadas *dbt* deduce el orden de ejecución y dibuja el linaje.
4. En `staging` se renombran columnas y se corrigen tipos. Las decisiones de negocio van en `marts`.
5. Una vista muestra siempre lo último que hay en el origen. Una tabla se queda como estaba hasta la siguiente ejecución.
6. Una prueba deja por escrito lo que creemos saber de los datos. Si falla, puede estar mal el dato, el modelo o la propia prueba.
7. Las pruebas solo vigilan lo que hemos declarado. Que todas pasen no significa que los datos estén bien.

## Actividad de la sesión

En la sesión 5 dejamos los datos en crudo en `retail_elt.duckdb`. Ahora reconstruimos encima la estrella y el informe de ingresos por departamento, esta vez como un proyecto que se ejecuta con una sola orden.

Si un paso te lleva más de cinco minutos, abre su pista. Lo importante es entender el resultado, no escribir todo el código.

El proyecto estará en `/workspace/dbt/proyecto_retail`, separado del proyecto `iabd_retail` de los apuntes. Los ficheros se pueden crear y editar desde *JupyterLab*. Las órdenes se ejecutan en un terminal (*File → New → Terminal*):

```bash
mkdir -p /workspace/dbt/iabd
mkdir -p /workspace/dbt/proyecto_retail/models/staging
mkdir -p /workspace/dbt/proyecto_retail/models/marts
cd /workspace/dbt/proyecto_retail
```

1. Crea los dos ficheros de configuración. La conexión va en `/workspace/dbt/iabd/profiles.yml`. Si ya lo tienes, porque has seguido los apuntes, añade este bloque sin borrar el otro:

    ```yaml
    proyecto_retail:
      target: dev
      outputs:
        dev:
          type: duckdb
          path: /workspace/notebooks/proyecto/retail_elt.duckdb
          schema: main
          threads: 4
    ```

    En `/workspace/dbt/proyecto_retail/dbt_project.yml`, declara el proyecto y completa cómo se materializa cada carpeta:

    ```yaml
    name: 'proyecto_retail'
    version: '1.0.0'
    profile: 'proyecto_retail'

    model-paths: ["models"]

    models:
      proyecto_retail:
        staging:
          +materialized: ...
        marts:
          +materialized: ...
    ```

    ??? tip "Pista"
        `staging` solo renombra y corrige tipos, así que basta con una vista (`view`). Los `marts` se consultan muchas veces, y conviene guardarlos como tabla (`table`).

    Comprueba la conexión con `dbt debug`.

2. Declara las seis tablas como fuentes y crea sus modelos de `staging`.

    1. Cinco de los seis modelos son los de los apuntes, y solo cambian los nombres de las columnas. Pega este bloque en el terminal, desde la carpeta del proyecto, para crearlos junto al fichero de fuentes:

        ```bash
        cat > models/staging/_retail_sources.yml <<'EOF'
        version: 2

        sources:
          - name: src_retail_db
            description: "Tablas de la tienda, cargadas por dlt desde MySQL."
            database: retail_elt
            schema: raw
            tables:
              - name: departments
              - name: categories
              - name: products
              - name: customers
              - name: orders
              - name: order_items
        EOF

        cat > models/staging/stg_departments.sql <<'EOF'
        select
            department_id as departamento_id,
            department_name as nombre
        from {{ source('src_retail_db', 'departments') }}
        EOF

        cat > models/staging/stg_categories.sql <<'EOF'
        select
            category_id as categoria_id,
            category_department_id as departamento_id,
            category_name as nombre
        from {{ source('src_retail_db', 'categories') }}
        EOF

        cat > models/staging/stg_products.sql <<'EOF'
        select
            product_id as producto_id,
            product_category_id as categoria_id,
            product_name as nombre,
            cast(product_price as decimal(10,2)) as precio
        from {{ source('src_retail_db', 'products') }}
        EOF

        cat > models/staging/stg_customers.sql <<'EOF'
        select
            customer_id as cliente_id,
            customer_fname as nombre,
            customer_lname as apellido,
            customer_city as ciudad,
            customer_state as provincia
        from {{ source('src_retail_db', 'customers') }}
        EOF

        cat > models/staging/stg_orders.sql <<'EOF'
        select
            order_id as pedido_id,
            cast(order_date as date) as fecha,
            order_customer_id as cliente_id,
            order_status as estado
        from {{ source('src_retail_db', 'orders') }}
        EOF
        ```

    1. Escribe el que falta, `models/staging/stg_order_items.sql`. *dlt* ha cargado los dos importes como `DOUBLE`: conviértelos a `DECIMAL(10,2)`, como se ha hecho con el precio de los productos:

        ```sql
        select
            order_item_id as linea_id,
            order_item_order_id as pedido_id,
            order_item_product_id as producto_id,
            order_item_quantity as cantidad,
            ... as subtotal,
            ... as precio_unitario
        from ...
        ```

        ??? tip "Pista"
            ```sql
                cast(order_item_subtotal as decimal(10,2)) as subtotal,
                cast(order_item_product_price as decimal(10,2)) as precio_unitario
            from {{ source('src_retail_db', 'order_items') }}
            ```

    1. ¿Por qué se corrige el tipo en esta capa y no en `fact_ventas`?

3. Crea los modelos de `marts` y ejecuta el proyecto.

    1. Las dos dimensiones y el informe son los de los apuntes. Pega el bloque en el terminal:

        ```bash
        cat > models/marts/dim_producto.sql <<'EOF'
        with base as (
            select
                row_number() over (order by p.producto_id) as producto_sk,
                p.producto_id,
                p.nombre,
                coalesce(c.nombre, '(sin asignar)') as categoria,
                coalesce(d.nombre, '(sin asignar)') as departamento,
                p.precio as precio_catalogo
            from {{ ref('stg_products') }} p
            left join {{ ref('stg_categories') }} c on p.categoria_id = c.categoria_id
            left join {{ ref('stg_departments') }} d on c.departamento_id = d.departamento_id
        )
        select * from base
        union all
        select -1, -1, '(desconocido)', '(desconocido)', '(desconocido)', 0
        EOF

        cat > models/marts/dim_cliente.sql <<'EOF'
        with base as (
            select
                row_number() over (order by cliente_id) as cliente_sk,
                cliente_id,
                nombre || ' ' || apellido as nombre,
                ciudad,
                provincia
            from {{ ref('stg_customers') }}
        )
        select * from base
        union all
        select -1, -1, '(desconocido)', '(desconocido)', '(desconocido)'
        EOF

        cat > models/marts/ingresos_por_departamento.sql <<'EOF'
        select
            dp.departamento,
            count(distinct v.pedido_id) as pedidos,
            sum(v.cantidad) as unidades,
            sum(v.importe) as ingresos
        from {{ ref('fact_ventas') }} v
        join {{ ref('dim_producto') }} dp on dp.producto_sk = v.producto_sk
        where v.estado in ('COMPLETE', 'CLOSED')
        group by dp.departamento
        order by ingresos desc
        EOF
        ```

    1. Escribe `models/marts/fact_ventas.sql`. Es la tabla de hechos de la sesión 3, pero ahora lee de otros modelos:

        ```sql
        select
            l.linea_id,
            p.pedido_id,
            coalesce(dc.cliente_sk,  -1) as cliente_sk,
            coalesce(dp.producto_sk, -1) as producto_sk,
            p.fecha as fecha_id,
            p.estado,
            l.cantidad,
            l.subtotal as importe,
            l.precio_unitario
        from {{ ref('stg_order_items') }} l
        join ... p on ...
        left join ... dp on ...
        left join ... dc on ...
        ```

        ??? tip "Pista"
            ```sql
            join {{ ref('stg_orders') }} p on p.pedido_id = l.pedido_id
            left join {{ ref('dim_producto') }} dp on dp.producto_id = l.producto_id
            left join {{ ref('dim_cliente') }} dc on dc.cliente_id = p.cliente_id
            ```

    1. Ejecuta el proyecto. Deben crearse seis vistas y cuatro tablas:

        ```bash
        dbt run
        ```

    Desde un cuaderno nuevo, `/workspace/notebooks/sesion-06.ipynb`, compara el informe con la referencia:

    ```python
    import duckdb

    PROYECTO = "/workspace/notebooks/proyecto"
    con = duckdb.connect(f"{PROYECTO}/retail_elt.duckdb", read_only=True)

    con.sql(f"""
        SELECT departamento, ingresos FROM ingresos_por_departamento
        EXCEPT
        FROM '{PROYECTO}/referencia.parquet'
    """).show()
    con.close()
    ```

    No coincide ningún departamento. Busca qué ha contado cada uno como ingreso y adapta el modelo a la definición que escribiste en la ficha en la sesión 2.

    ??? tip "Pista"
        En la sesión 2 contamos todos los pedidos, sea cual sea su estado. Mira qué hace el `where` de `ingresos_por_departamento.sql`, corrígelo y repite `dbt run`.

    !!! tip "Cierra la conexión"
        *DuckDB* no permite que *dbt* escriba mientras otro proceso tiene abierto el fichero. Termina cada consulta del cuaderno con `con.close()`.

4. Describe `fact_ventas` en `models/marts/_marts_models.yml`, con su grano, y declara cuatro pruebas: que su clave no se repite, que no tiene nulos, que cada producto existe en la dimensión y que no aparecen estados desconocidos. Completa las que faltan:

    ```yaml
    version: 2

    models:
      - name: fact_ventas
        description: "..."
        columns:
          - name: linea_id
            description: "Clave del hecho: la línea de pedido en el origen."
            data_tests:
              - ...
              - ...
          - name: producto_sk
            description: "Clave subrogada del producto. -1 si no está en la dimensión."
            data_tests:
              - relationships:
                  arguments:
                    to: ref(...)
                    field: ...
          - name: estado
            description: "Estado del pedido en el origen."
            data_tests:
              - accepted_values:
                  arguments:
                    values: ['CANCELED', 'CLOSED', 'COMPLETE', 'ON_HOLD', 'PAYMENT_REVIEW',
                             'PENDING', 'PENDING_PAYMENT', 'PROCESSING', 'SUSPECTED_FRAUD']
    ```

    Ejecútalas. Deben pasar las cuatro:

    ```bash
    dbt test
    ```

    ??? tip "Pista"
        Las dos pruebas de la clave son `unique` y `not_null`. La de relación apunta a `ref('dim_producto')`, columna `producto_sk`.

5. Llega una venta con un producto que no está en el catálogo. Añádela en *MySQL*, desde un terminal de tu equipo:

    ```bash
    docker compose exec mysql-retail mysql -u iabd -piabd retail_db
    ```

    ```sql
    INSERT INTO order_items (order_item_order_id, order_item_product_id,
        order_item_quantity, order_item_subtotal, order_item_product_price)
    VALUES (1, 9999, 1, 100, 100);
    ```

    Vuelve a cargar los datos, desde el terminal de `lab`:

    ```bash
    cd /workspace/notebooks/proyecto && python carga.py
    ```

    Antes de ejecutar *dbt*, cuenta las filas de un modelo de cada capa. ¿Por qué no coinciden?

    ```python
    con = duckdb.connect(f"{PROYECTO}/retail_elt.duckdb", read_only=True)
    con.sql("""
        SELECT (SELECT count(*) FROM stg_order_items) AS staging,
               (SELECT count(*) FROM fact_ventas)     AS hechos
    """).show()
    con.close()
    ```

    Transforma y prueba los datos:

    ```bash
    cd /workspace/dbt/proyecto_retail && dbt run && dbt test
    ```

    Repite la comparación con la referencia. ¿Dónde está la venta nueva? ¿Te ha avisado alguna prueba?

6. Borra la línea en *MySQL*, repite la carga y la transformación, y comprueba que vuelves a la referencia:

    ```sql
    DELETE FROM order_items WHERE order_item_product_id = 9999;
    ```

7. Genera la documentación y ábrela en <http://localhost:8081>. Localiza en el grafo el camino que va desde la tabla `order_items` hasta el informe. ¿Qué modelos habría que reconstruir si cambiara `stg_products`? Para detener el servidor, pulsa ++ctrl+c++:

    ```bash
    dbt docs generate
    dbt docs serve --host 0.0.0.0 --port 8080
    ```

8. Amplía la ficha del origen en una celda *Markdown*:
    - Qué órdenes hay que lanzar ahora para actualizar el informe, y en qué orden. Compáralas con los pasos que anotaste en la sesión 4.
    - Qué ocurre si falla la carga y nadie se da cuenta antes de lanzar *dbt*. Lo resolveremos en la sesión 7 con *Airflow*.

!!! abstract "Para ir más allá"
    - Añade al informe una columna `cobrado`, con los ingresos de los pedidos en estado `COMPLETE` y `CLOSED`, sin perder la de `ingresos`. Documenta la diferencia entre las dos.
    - Averigua con `dbt ls` qué modelos dependen de `stg_products` y reconstruye solo esos.

!!! example "¿Y con IA? (opcional, 15-20 min)"
    Pide a un asistente las pruebas de `fact_ventas` y comprueba si ha entendido cuál es el grano. Está en la cápsula [Pruebas de dbt escritas por un asistente](../ia/sesion-06.md).

## En tu aula

!!! tip "Traslado al aula"
    - RA y CE: RABDA.1 (CEBDA.1d y CEBDA.1e) y RABDA.5 (CEBDA.5b y CEBDA.5d).
    - Secuenciación: con el alumnado, la sesión completa ocupa unas 4 h. Conviene que antes hayan construido la estrella a mano, como en la sesión 3, para que reconozcan el SQL y se centren en lo que añade *dbt*. Si hay que recortar, el caso 2 puede quedar como ampliación.
    - Actividades para el alumnado: las de [Transformación con dbt](https://aitor-medrano.github.io/iabd/de/dbt.html#actividades). La primera pide completar los tres casos, así que cuenta con ese tiempo. La cuarta, documentar y probar las devoluciones, sirve para comprobar si han entendido el grano.

    Errores típicos:

    - Escribir el nombre de la tabla en lugar de `ref()`. El modelo funciona, pero *dbt* pierde la dependencia y puede ejecutarlo antes de tiempo.
    - Combinar tablas o filtrar por reglas de negocio en `staging`.
    - Tener un cuaderno conectado a la base de datos y que `dbt run` falle por el bloqueo.
    - Declarar `unique` sobre `pedido_id`, cuando el grano es la línea de pedido.
    - Cambiar la prueba que falla para que pase, sin averiguar la causa.

    Para cerrar la semana 3, elige una de las actividades de estas dos sesiones, adáptala a tu módulo y anota qué RA y CE evaluarías con ella.
