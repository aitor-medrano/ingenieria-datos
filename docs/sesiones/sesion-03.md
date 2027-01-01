---
title: "Sesión 3. Modelado dimensional"
description: "Del modelo transaccional al esquema en estrella: grano, dimensiones, hechos e historia de los clientes con SCD tipo 2"
---

# Sesión 3. Modelado dimensional

En esta sesión reorganizamos `retail_db` para analizarla. Construimos un esquema en estrella, comprobamos que cuadra con los ingresos de la sesión 2 y vemos cómo conservar la historia de los clientes que se mudan.

## Objetivos

Al terminar la sesión, serás capaz de:

- Explicar por qué un modelo pensado para escribir es incómodo para analizar.
- Declarar el grano de una tabla de hechos y detectar qué métricas no le corresponden.
- Construir dimensiones con clave subrogada y miembro desconocido, y enlazarlas con los hechos.
- Distinguir una SCD tipo 1 de una tipo 2 y elegir entre ellas.
- Comprobar que una carga no ha perdido ni duplicado filas.

## Dónde estamos

<figure markdown="1">
  <picture>
    <source media="(max-width: 600px)" srcset="../images/03ciclo-dato-movil.svg">
    <img src="../images/03ciclo-dato.svg" alt="Ciclo del dato del curso, con la parte de esta sesión resaltada: Modelo en estrella">
  </picture>
  <figcaption>En color, lo que trabajamos hoy. En tono suave, lo que ya hemos visto. En gris, lo que veremos más adelante.</figcaption>
</figure>

## Plan de la sesión

Igual que en las sesiones anteriores, hay un bloque de teoría, una actividad y un bloque de traslado al aula. La actividad continúa el proyecto del curso, y se hace en un cuaderno *Jupyter* nuevo, dentro de `/workspace/notebooks`.

La sesión está planificada para 3h de duración, con tiempo para la lectura y la propuesta de actividad. Los bloques suman 2 h y 45 min, y el resto queda de margen.

| Tiempo | Qué hacemos |
| --- | --- |
| 30 min | De OLTP a OLAP, el grano y los cuatro pasos de Kimball |
| 50 min | Dimensiones, tabla de hechos y esquema en estrella |
| 25 min | Dimensiones que cambian: SCD tipos 1, 2 y 3 |
| 60 min | Actividad |

La cápsula [¿Y con IA?](../ia/sesion-03.md) es opcional y no cuenta en las 3 h.

## Antes de empezar

Usamos la misma receta que en la semana 1:

```bash
docker compose --profile fuentes up -d
```

Para la actividad necesitas la base de datos `/workspace/notebooks/proyecto/retail.duckdb`, con las seis tablas de la tienda y la tabla `referencia` que creaste en la [actividad de la sesión 2](sesion-02.md#actividad-de-la-sesion). Los apuntes trabajan en otra base de datos, `modelado-dimensional/retail_db.duckdb`, así que puedes seguirlos sin tocar la del proyecto.

!!! warning "Un solo cuaderno a la vez"
    DuckDB solo permite que un proceso escriba en el fichero. Si el cuaderno de la sesión 2 sigue abierto, reinicia su *kernel* antes de comenzar.

## Orden de lectura

Igual que en las sesiones anteriores, la columna "En la sesión" indica los apartados que se van a leer y comentar, y la columna "Para profundizar", los que conviene leer después. En la columna "Cuaderno" tienes todo el código de los apuntes, para seguir la sesión sin copiar y pegar.

Comenzaremos comparando un modelo pensado para escribir con otro pensado para analizar, y nos detendremos en el grano, que es la decisión que condiciona todas las demás, antes de ver los cuatro pasos que se siguen para diseñarlo. A continuación, construiremos las dimensiones de producto, fecha y cliente y la tabla de hechos, comprobaremos la carga y las uniremos en un esquema en estrella. Finalmente, veremos qué hacer cuando un dato de una dimensión cambia, primero con un solo cliente y después, paso a paso, con tres.

Todas las lecturas de la sesión están en la misma página de los apuntes, [Modelado dimensional](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html). Cada fila de la tabla es uno de los bloques del [plan de la sesión](#plan-de-la-sesion), con los apartados que le corresponden:

| Bloque | En la sesión | Para profundizar | Cuaderno |
| --- | --- | --- | --- |
| De OLTP a OLAP, el grano y los cuatro pasos de Kimball (30 min) | [De OLTP a OLAP](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#de-oltp-a-olap), completo<br>[Hechos y dimensiones](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#hechos-y-dimensiones): [el grano](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#el-grano), [tipos de métrica](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#tipos-de-metrica) y [el proceso de diseño en cuatro pasos](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#el-proceso-de-diseno-en-cuatro-pasos) | [*Snapshots* y métricas semiaditivas](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#snapshots-y-metricas-semiaditivas) | [modelado-dimensional.ipynb](https://aitor-medrano.github.io/iabd/de/jupyter/modelado-dimensional.ipynb) |
| Dimensiones, tabla de hechos y esquema en estrella (50 min) | [Creando las dimensiones](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#creando-las-dimensiones): [producto](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#la-dimension-de-producto), [fecha](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#la-dimension-de-fecha) y [cliente](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#la-dimension-de-cliente)<br>[Tabla de hechos](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#tabla-de-hechos): [un pedido, del origen a la estrella](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#un-pedido-del-origen-a-la-estrella) y [control de calidad](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#control-de-calidad)<br>[Esquema en estrella](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#esquema-en-estrella) | [La dimensión degenerada](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#la-dimension-degenerada), [hechos detallados y agregados](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#hechos-detallados-y-agregados) y [estrella vs copo de nieve](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#estrella-vs-copo-de-nieve) | El mismo |
| Dimensiones que cambian: SCD tipos 1, 2 y 3 (25 min) | [Dimensiones lentamente cambiantes](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#dimensiones-lentamente-cambiantes): [el mismo cambio, con tipo 1 y tipo 3](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#el-mismo-cambio-con-tipo-1-y-tipo-3) y [SCD tipo 2 paso a paso](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#scd-tipo-2-paso-a-paso) | [Analizar la historia: *as-was* y *as-is*](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#analizar-la-historia-as-was-y-as-is), [SCD tipo 2 sobre datos reales](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#scd-tipo-2-sobre-datos-reales) y [arquitectura de bus](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#arquitectura-de-bus) | El mismo |

Los elementos más importantes vienen resumidos en las [diapositivas de la sesión](../slides/slides-03.pdf). Conviene leerlas después de la sesión para repasar los conceptos.

<iframe src="../slides/slides-03.pdf#navpanes=0&view=FitH"
        title="Diapositivas de la sesión 3" loading="lazy"
        style="width: 100%; aspect-ratio: 16 / 10; border: 0;"></iframe>

## Ideas clave

1. Un modelo normalizado facilita escribir. Un modelo dimensional facilita preguntar, a cambio de repetir algunos datos.
2. El grano dice qué representa una fila de la tabla de hechos. Se decide antes que las columnas, y todas las filas lo comparten.
3. Los hechos guardan lo que medimos y las dimensiones, el contexto por el que filtramos y agrupamos.
4. Un `JOIN` que no encuentra pareja elimina filas sin avisar. Con `LEFT JOIN` y un miembro desconocido, la venta sigue contando.
5. La estrella se elige porque se entiende mejor: hay menos combinaciones que escribir y no hace falta conocer las tablas del origen.
6. Una SCD tipo 1 sobrescribe el dato y pierde la historia. Una tipo 2 guarda cada versión con sus fechas de vigencia, y una tipo 3, solo el valor anterior.
7. Toda carga termina con un control: filas, importe total y filas sin dimensión.

## Actividad de la sesión

Seguimos con el proyecto. Ya sabemos cuánto ingresa cada departamento, pero para obtenerlo hubo que combinar cuatro tablas. Ahora construimos una estrella que lo haga más sencillo y comprobamos que no hemos perdido nada por el camino.

Si un paso te lleva más de cinco minutos, abre su pista. Lo importante es entender el resultado, no escribir todo el código.

Crea el cuaderno `/workspace/notebooks/sesion-03.ipynb` y abre la base de datos del proyecto:

```python
import duckdb

PROYECTO = "/workspace/notebooks/proyecto"
con = duckdb.connect(f"{PROYECTO}/retail.duckdb")
con.sql("SHOW TABLES").show()
```

1. Antes de escribir código, declara en una celda *Markdown* el grano de la tabla de hechos con una frase. ¿Se podría guardar en ella el total del pedido?

2. Crea `dim_producto`, `dim_cliente` y `fact_ventas`.

    1. Las dimensiones son las de los apuntes, con su miembro desconocido. Ejecuta el código y localiza qué hace que no se pierda ningún producto:

        ```python
        con.sql("""
            CREATE OR REPLACE TABLE dim_producto AS
            SELECT row_number() OVER (ORDER BY p.product_id) AS producto_sk,
                   p.product_id AS producto_id,
                   p.product_name AS nombre,
                   COALESCE(c.category_name, '(sin asignar)') AS categoria,
                   COALESCE(d.department_name, '(sin asignar)') AS departamento,
                   p.product_price AS precio_catalogo
            FROM products p
            LEFT JOIN categories c ON c.category_id   = p.product_category_id
            LEFT JOIN departments d ON d.department_id = c.category_department_id
        """)
        con.sql("""
            INSERT INTO dim_producto
            VALUES (-1, -1, '(desconocido)', '(desconocido)', '(desconocido)', 0)
        """)

        con.sql("""
            CREATE OR REPLACE TABLE dim_cliente AS
            SELECT row_number() OVER (ORDER BY customer_id) AS cliente_sk,
                   customer_id AS cliente_id,
                   customer_fname || ' ' || customer_lname AS nombre,
                   customer_city AS ciudad,
                   customer_state AS provincia
            FROM customers
        """)
        con.sql("""
            INSERT INTO dim_cliente VALUES (-1, -1, '(desconocido)', '(desconocido)', '(desconocido)')
        """)
        ```

    1. Más adelante tendrás que volver a crear `fact_ventas` varias veces, así que su código va en una función. Completa las dos combinaciones con las dimensiones, de forma que no se pierda ninguna venta:

        ```python
        def crear_hechos():
            con.sql("""
                CREATE OR REPLACE TABLE fact_ventas AS
                SELECT oi.order_item_id AS linea_id,
                       o.order_id AS pedido_id,
                       COALESCE(dc.cliente_sk,  -1) AS cliente_sk,
                       COALESCE(dp.producto_sk, -1) AS producto_sk,
                       CAST(o.order_date AS DATE) AS fecha_id,
                       o.order_status AS estado,
                       oi.order_item_quantity AS cantidad,
                       oi.order_item_subtotal AS importe,
                       oi.order_item_product_price AS precio_unitario
                FROM orders o
                JOIN order_items oi ON oi.order_item_order_id = o.order_id
                ... dim_producto dp ON ...
                ... dim_cliente  dc ON ...
            """)

        crear_hechos()
        ```

        ??? tip "Pista"
            ```sql
            LEFT JOIN dim_producto dp ON dp.producto_id = oi.order_item_product_id
            LEFT JOIN dim_cliente  dc ON dc.cliente_id  = o.order_customer_id
            ```

3. Calcula los ingresos por departamento con la estrella y compáralos con la referencia de la sesión 2. Si no hay diferencias, la consulta no devuelve ninguna fila:

    ```sql
    SELECT ...
    EXCEPT
    FROM referencia;
    ```

    ??? tip "Pista"
        ```sql
        SELECT dp.departamento, sum(f.importe) AS ingresos
        FROM fact_ventas f
        JOIN dim_producto dp ON dp.producto_sk = f.producto_sk
        GROUP BY ALL
        ```

    `EXCEPT` solo mira en un sentido. ¿Qué error no detectaría?

4. Prepara un [control de la carga](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#control-de-calidad) dentro de otra función, para repetirlo después de cada cambio. En una sola fila debe mostrar las líneas de `order_items`, las líneas de `fact_ventas`, cuántas apuntan al producto desconocido y el importe total:

    ```python
    def control():
        con.sql("""
            SELECT ...
        """).show()

    control()
    ```

    La primera vez deben salir 172.198 líneas en las dos primeras columnas, ninguna sin producto y un importe de 34.322.619,93.

    ??? tip "Pista"
        ```sql
        SELECT (SELECT count(*) FROM order_items)  AS lineas_origen,
               count(*)                            AS lineas_hecho,
               count(*) FILTER (producto_sk = ...) AS sin_producto,
               sum(...)                            AS importe
        FROM fact_ventas
        ```

5. Añade una venta de un producto que no existe, vuelve a crear `fact_ventas` y repite el control. ¿Qué ha cambiado?

    ```python
    con.sql("INSERT INTO order_items VALUES (172199, 1, 9999, 1, 100.0, 100.0)")
    crear_hechos()
    control()
    ```

6. Cambia los dos `LEFT JOIN` de `crear_hechos()` por `JOIN`, ejecuta de nuevo las dos funciones y compara el control con el anterior. ¿Qué venta falta? ¿Te habría avisado DuckDB?

7. Deja los datos como estaban: borra la línea, recupera los `LEFT JOIN` en `crear_hechos()`, vuelve a crear la tabla y comprueba el control. Después, guarda la estrella en el proyecto, porque la subiremos al lago en la sesión 4:

    ```python
    con.sql("DELETE FROM order_items WHERE order_item_id = 172199")
    ...
    for tabla in ["dim_producto", "dim_cliente", "fact_ventas"]:
        con.sql(f"COPY {tabla} TO '{PROYECTO}/{tabla}.parquet'")
    ```

8. Amplía la ficha del origen en una celda *Markdown*:
    - El grano y las métricas de `fact_ventas`, y cuáles se pueden sumar.
    - De los datos de un cliente, ¿en cuáles conservarías la historia y en cuáles basta con el último valor?

!!! abstract "Para ir más allá"
    - Crea en el proyecto [`dim_fecha`](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#la-dimension-de-fecha) y averigua qué día de la semana se ingresa más.
    - Construye `dim_cliente_hist` con el [histórico de clientes](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#scd-tipo-2-sobre-datos-reales). Compara los ingresos de cada provincia según dónde vivía el cliente al comprar y según dónde vive ahora. Si reutilizas el código de los apuntes, usa la conexión al proyecto y carga antes el histórico, que está en `/sample-data/retail_db/retail_db_clientes_historico.csv`. ¿Cambia el total? ¿Qué provincia varía más?

!!! example "¿Y con IA? (opcional, 15-20 min)"
    Pide a un asistente que diseñe el esquema en estrella y discute con él el grano que propone. Está en la cápsula [Discutir un modelo con un asistente](../ia/sesion-03.md).

## En tu aula

!!! tip "Traslado al aula"
    - RA y CE: RABDA.1 (CEBDA.1c y CEBDA.1d) y RABDA.5 (CEBDA.5d).
    - Secuenciación: el grano y la primera estrella, antes que la SCD tipo 2. En los apuntes, el corte natural entre un día y otro está justo antes de las dimensiones lentamente cambiantes. El ejemplo con tres clientes permite ver todas las filas en pantalla antes de pasar a los datos reales.
    - Actividades para el alumnado: las de [Modelado dimensional](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#actividades). La primera, revisar un informe preparado por una IA, sirve para comprobar si han entendido el grano, y repite con otros datos la prueba del producto que no existe. Las dos primeras se pueden hacer al terminar la estrella. La tercera necesita la SCD tipo 2 y la cuarta, las métricas semiaditivas.

    Errores típicos:

    - Elegir las columnas antes de declarar el grano.
    - Responder con la media por línea, 199,32, cuando preguntan por el ticket medio, 597,63.
    - Sumar los pedidos de cada departamento, 123.323, para obtener el total de pedidos, 57.431.
    - Usar `JOIN` al crear una dimensión y perder 264 productos sin darse cuenta.
    - Sumar precios unitarios o existencias de varios días.
    - Reprocesar una extracción antigua en una SCD tipo 2.
