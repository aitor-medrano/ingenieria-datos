---
title: "Sesión 2. SQL analítico con DuckDB"
description: "DuckDB como motor analítico: SQL amigable, agregaciones, funciones de ventana y validación de consultas generadas con IA"
---

# Sesión 2. SQL analítico con DuckDB

En esta sesión respondemos preguntas de negocio sobre `retail_db` con *DuckDB*. La pregunta principal, los ingresos por departamento, volverá a aparecer cuando transformemos los datos con *dbt* y con *Spark*.

## Objetivos

Al terminar la sesión, serás capaz de:

- Consultar ficheros con DuckDB sin importarlos antes.
- Combinar y agregar tablas aprovechando el SQL amigable de DuckDB.
- Decidir cuándo una pregunta necesita `GROUP BY` y cuándo una función de ventana.
- Guardar el resultado de una consulta para usarlo como referencia.
- Validar una consulta generada con un asistente de IA contra un resultado conocido.

## Dónde estamos

<figure markdown="1">
  <picture>
    <source media="(max-width: 600px)" srcset="../images/02ciclo-dato-movil.svg">
    <img src="../images/02ciclo-dato.svg" alt="Ciclo del dato del curso, con la parte de esta sesión resaltada: Análisis">
  </picture>
  <figcaption>En color, lo que trabajamos hoy. En tono suave, lo que ya hemos visto. En gris, lo que veremos más adelante.</figcaption>
</figure>

## Plan de la sesión

Igual que en la sesión anterior, hay un bloque de teoría, una actividad y un bloque de traslado al aula. La actividad continúa el proyecto del curso, y se hace en un cuaderno *Jupyter* nuevo, dentro de `/workspace/notebooks`.

La sesión está planificada para 3h de duración, con tiempo para la lectura y la propuesta de actividad.

| Tiempo | Qué hacemos |
| --- | --- |
| 45 min | DuckDB: cuándo basta con él, carga de datos y SQL amigable |
| 30 min | Agrupar y combinar: agregaciones y CTE |
| 35 min | Funciones de ventana: *ranking* y desplazamiento |
| 55 min | Actividad |
| 15 min | ¿Y con IA? |

## Antes de empezar

Usamos la misma receta que en la sesión 1:

```bash
docker compose --profile fuentes up -d
```

Para la actividad necesitas los seis ficheros *Parquet* que guardaste en la [actividad de la sesión 1](sesion-01.md#actividad-de-la-sesion). Deben estar en `/workspace/notebooks/proyecto`.

## Orden de lectura

Igual que en la sesión 1, la columna "En la sesión" indica los apartados que se van a leer y comentar, y la columna "Para profundizar", los que conviene leer después.

Comenzaremos con un caso que no cabe en una hoja de cálculo, para entender qué aporta *DuckDB* y cuándo basta con él. A continuación, veremos cómo carga datos desde ficheros y desde *MySQL*, que es lo que hicimos en la sesión anterior, cómo guarda las tablas en disco y qué atajos añade a SQL. Con esa base, combinaremos y agregaremos tablas, comprobando siempre qué le ocurre al número de filas, y ordenaremos las consultas largas mediante CTE. Finalmente, pasaremos a las funciones de ventana, que permiten comparar cada fila con su grupo sin perder el detalle.

| Apuntes | En la sesión | Para profundizar |
| --- | --- | --- |
| [SQL analítico: DuckDB](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#duckdb) | [Caso 0](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#caso-0-cuando-los-datos-no-caben-en-excel), [primeros pasos](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#primeros-pasos), [cargando datos](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#cargando-datos), [guardando datos](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#guardando-datos) y [SQL amigable](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#sql-amigable) | [Ficheros grandes](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#manejando-ficheros-grandes) |
| [Agrupar y combinar](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#nivel-2-agrupar-y-combinar) | [Combinaciones y agregaciones](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#combinaciones-y-agregaciones) y [CTE](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#cte) | [Agregaciones multinivel](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#agregaciones-multinivel) y [pivotar](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#pivotar) |
| [Funciones de ventana](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#nivel-3-funciones-de-ventana) | [Sintaxis](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#sintaxis), [*ranking*](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#funciones-de-ranking) y [desplazamiento](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#desplazamiento) | [Agregados como ventana](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#agregados-como-ventana) y [caso 1: analítica de ventas](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#caso-1-analitica-de-ventas) |

## Ideas clave

1. DuckDB se ejecuta dentro de nuestro proceso, sin servidor. Es a la analítica lo que SQLite a las aplicaciones.
2. Un fichero CSV, JSON o Parquet se consulta como si fuera una tabla.
3. `GROUP BY` reduce las filas. Una función de ventana calcula sobre un grupo sin perder el detalle.
4. `GROUP BY ALL`, `EXCLUDE` y `QUALIFY` acortan las consultas, pero no todos los motores los admiten.
5. Antes de dar por buena una agregación, comprobamos que cuadra con el total.
6. Una consulta generada con IA puede ejecutarse sin errores y estar mal. Hay que validarla con un resultado conocido.

## Actividad de la sesión

Continuamos el proyecto del curso. En la sesión 1 conocimos los orígenes y guardamos una primera copia. Ahora respondemos a la pregunta que nos acompañará hasta el final: ¿cuánto ingresa cada departamento?

Crea el cuaderno `/workspace/notebooks/sesion-02.ipynb` y carga los ficheros en una base de datos persistente. Es el momento de corregir el tipo de los importes, que dejamos pendiente:

```python
import duckdb

PROYECTO = "/workspace/notebooks/proyecto"
con = duckdb.connect(f"{PROYECTO}/retail.duckdb")

for tabla in ["departments", "categories", "products",
              "customers", "orders", "order_items"]:
    con.sql(f"""
        CREATE OR REPLACE TABLE {tabla} AS
        FROM '{PROYECTO}/{tabla}.parquet'
    """)

for tabla, columna in [("products", "product_price"),
                       ("order_items", "order_item_subtotal"),
                       ("order_items", "order_item_product_price")]:
    con.sql(f"ALTER TABLE {tabla} ALTER {columna} TYPE DECIMAL(10,2)")
```

1. Calcula los ingresos por departamento y guárdalos en una tabla llamada `referencia`, con las columnas `departamento` e `ingresos`. Tendrás que combinar cuatro tablas. Al final del bloque tienes el resultado que deberías obtener:

    ```sql
    CREATE OR REPLACE TABLE referencia AS
    SELECT ...

    -- FROM referencia ORDER BY ingresos DESC
    -- ┌──────────────┬───────────────┐
    -- │ departamento │   ingresos    │
    -- │   varchar    │ decimal(38,2) │
    -- ├──────────────┼───────────────┤
    -- │ Fan Shop     │   17107765.88 │
    -- │ Apparel      │    7323700.20 │
    -- │ Golf         │    4609028.22 │
    -- │ Footwear     │    4006498.77 │
    -- │ Outdoors     │     995582.72 │
    -- │ Fitness      │     280044.14 │
    -- └──────────────┴───────────────┘
    ```

2. Antes de dar por bueno el resultado, comprueba que la suma de todos los departamentos coincide con el total de `order_items`. En la sesión 1 vimos que hay productos con una categoría que no existe. ¿Por qué no han afectado al total? ¿Qué pasaría si mañana se vendiera uno de ellos?

3. Guarda la referencia en un fichero. En las próximas sesiones cambiaremos de herramienta varias veces, y siempre comprobaremos que el resultado es este:

    ```python
    con.sql(f"COPY referencia TO '{PROYECTO}/referencia.parquet'")
    ```

4. Obtén los tres clientes con más ingresos mediante `rank()` y `QUALIFY`. ¿Obtendrías lo mismo con `ORDER BY` y `LIMIT 3`? ¿En qué caso no?

    !!! tip "Agrupa antes en una CTE"
        DuckDB todavía no permite combinar `QUALIFY` con `GROUP BY ALL` en la misma consulta. Calcula primero los ingresos por cliente en una CTE y aplica el *ranking* después.

5. Amplía la ficha del origen en una celda *Markdown*:
    - Qué hemos contado como ingreso. ¿Incluye los pedidos cancelados?
    - Qué correcciones hemos aplicado a los datos en crudo.

!!! example "Para ir más allá"
    - Añade a la referencia el porcentaje que supone cada departamento sobre el total, con una única consulta y sin escribir el total a mano.
    - ¿Cuántos productos del catálogo no se han vendido nunca?

## ¿Y con IA?

### Qué se hace hoy

Traducir una pregunta a SQL (*text-to-SQL*) es uno de los usos más extendidos de la IA en analítica. Se puede hacer copiando el esquema en un asistente o conectándolo a la base de datos mediante MCP, un protocolo abierto que le permite consultar las tablas y ejecutar él mismo el SQL. DuckDB tiene un [servidor MCP](https://github.com/motherduckdb/mcp-server-motherduck) que trabaja con ficheros locales y, por defecto, en modo de solo lectura. Si quieres montarlo con los ficheros del proyecto, sigue la página extra [Consultar DuckDB desde un asistente con MCP](../extras/mcp-duckdb.md).

El asistente suele acertar con la sintaxis. Lo que no conoce es el negocio: qué cuenta como venta, qué estados de pedido se descartan o qué mes está incompleto.

### Pruébalo

Dale a tu asistente los nombres de las seis tablas y sus columnas, sin explicarle nada más, y pídele:

```text
Escribe una consulta para DuckDB que calcule los ingresos de cada mes y su
variación porcentual respecto al mes anterior.
```

Ejecútala y compara el resultado con el del [caso 1](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#caso-1-analitica-de-ventas) de los apuntes.

### Qué revisar

- ¿Qué pedidos ha contado como venta? Si se suman todos, los ingresos son de 34,3 millones. Si solo contamos los completados y cerrados, se quedan en 15 millones. Las dos consultas funcionan, pero responden a preguntas distintas:

    ```sql
    SELECT round(sum(oi.order_item_subtotal), 2) AS todos,
           round(sum(oi.order_item_subtotal)
                 FILTER (o.order_status IN ('COMPLETE', 'CLOSED')), 2) AS cobrados
    FROM orders o
    JOIN order_items oi ON oi.order_item_order_id = o.order_id;
    -- todos: 34322619.93   cobrados: 15012982.48
    ```

- ¿Te ha avisado de lo que ha supuesto o lo has descubierto tú?
- ¿Ha tenido en cuenta que el primer mes solo tiene datos desde el día 25 y el último, hasta el 24?
- Escribe la comprobación que le pedirías a tu alumnado antes de aceptar la consulta.

## En tu aula

!!! tip "Traslado al aula"
    - RA y CE: RA.SBD03 (a).
    - Secuenciación: con el alumnado, SQL analítico ocupa unas 8 h. Los tres niveles de los apuntes (fila a fila, agrupar y ventanas) marcan el orden.
    - Actividades para el alumnado: las de [SQL analítico](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#actividades), que usan un conjunto de datos distinto.

    Errores típicos:

    - Contar pedidos después de combinarlos con sus líneas, sin `DISTINCT`.
    - Filtrar una función de ventana en el `WHERE`.
    - Usar `LAG` sin `ORDER BY` dentro de la ventana.
    - Entregar una consulta generada con IA sin haberla contrastado.

    Para cerrar la semana 1, elige una de las actividades de estas dos sesiones, adáptala a tu módulo y anota qué RA y CE evaluarías con ella.
