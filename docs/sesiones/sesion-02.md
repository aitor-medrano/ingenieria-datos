---
title: "Sesión 2. SQL analítico con DuckDB"
description: "DuckDB como motor analítico: SQL amigable, agregaciones, funciones de ventana y validación de consultas generadas con IA"
---

# Sesión 2. SQL analítico con DuckDB

Semana 1 · 3 h

En esta sesión respondemos preguntas de negocio sobre `retail_db` con DuckDB. La pregunta principal, los ingresos por departamento, volverá a aparecer cuando transformemos los datos con dbt y con Spark.

## Dónde estamos

<figure markdown="1">
  <picture>
    <source media="(max-width: 600px)" srcset="../images/02ciclo-dato-movil.svg">
    <img src="../images/02ciclo-dato.svg" alt="Ciclo del dato del curso, con la parte de esta sesión resaltada: Análisis">
  </picture>
  <figcaption>En color, lo que trabajamos hoy. En tono suave, lo que ya hemos visto. En gris, lo que veremos más adelante.</figcaption>
</figure>

## Objetivos

Al terminar la sesión, serás capaz de:

- Consultar ficheros con DuckDB sin importarlos antes.
- Combinar y agregar tablas aprovechando el SQL amigable de DuckDB.
- Decidir cuándo una pregunta necesita `GROUP BY` y cuándo una función de ventana.
- Validar una consulta generada con un asistente de IA contra un resultado conocido.

## Plan de la sesión

| Tiempo | Qué hacemos |
| --- | --- |
| 20 min | Qué es DuckDB y cuándo basta con él: caso 0 |
| 35 min | SQL amigable, combinaciones y agregaciones |
| 15 min | Pausa |
| 35 min | Funciones de ventana: *ranking*, desplazamiento y acumulados |
| 25 min | Actividad |
| 15 min | ¿Y con IA? De la pregunta a la consulta |
| 30 min | Traslado al aula de la semana 1 |
| 5 min | Cierre y trabajo hasta la próxima sesión |

## Ideas clave

1. DuckDB se ejecuta dentro de nuestro proceso, sin servidor. Es a la analítica lo que SQLite a las aplicaciones.
2. Un fichero CSV, JSON o Parquet se consulta como si fuera una tabla.
3. `GROUP BY` reduce las filas. Una función de ventana calcula sobre un grupo sin perder el detalle.
4. `GROUP BY ALL`, `EXCLUDE` y `QUALIFY` acortan las consultas, pero no todos los motores los admiten.
5. Antes de dar por buena una agregación, comprobamos que cuadra con el total.
6. Una consulta generada con IA puede ejecutarse sin errores y estar mal. Hay que validarla con un resultado conocido.

## Antes de empezar

Usamos la misma receta que en la sesión 1:

```bash
docker compose --profile fuentes up -d
```

En un cuaderno nuevo de *JupyterLab*, cargamos en una base de datos persistente los ficheros que guardamos en la sesión 1. Es el momento de corregir el tipo de los importes:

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

con.sql("SELECT sum(order_item_subtotal) FROM order_items").show()
# 34322619.93
```

## Qué leer

| Apuntes | En la sesión | Para profundizar |
| --- | --- | --- |
| [SQL analítico: DuckDB](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#duckdb) | [Primeros pasos](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#primeros-pasos) y [SQL amigable](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#sql-amigable) | [Cargando datos](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#cargando-datos) y [ficheros grandes](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#manejando-ficheros-grandes) |
| [Agrupar y combinar](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#nivel-2-agrupar-y-combinar) | [Combinaciones y agregaciones](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#combinaciones-y-agregaciones) y [CTE](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#cte) | [Agregaciones multinivel](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#agregaciones-multinivel) y [pivotar](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#pivotar) |
| [Funciones de ventana](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#nivel-3-funciones-de-ventana) | [Ranking](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#funciones-de-ranking) y [desplazamiento](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#desplazamiento) | [Caso 1: analítica de ventas](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#caso-1-analitica-de-ventas) |

## Actividad de la sesión

Seguimos con el proyecto. Ya conocemos los orígenes, así que ahora respondemos a la pregunta que nos acompañará hasta el final del curso: cuánto ingresa cada departamento.

1. Calcula los ingresos por departamento y guarda el resultado en una tabla:

    ```sql
    CREATE OR REPLACE TABLE referencia AS
    SELECT d.department_name AS departamento,
           sum(oi.order_item_subtotal) AS ingresos
    FROM order_items oi
    JOIN products p    ON p.product_id = oi.order_item_product_id
    JOIN categories c  ON c.category_id = p.product_category_id
    JOIN departments d ON d.department_id = c.category_department_id
    GROUP BY ALL;

    FROM referencia ORDER BY ingresos DESC;
    -- Fan Shop    17107765.88
    -- Apparel      7323700.20
    -- Golf         4609028.22
    -- Footwear     4006498.77
    -- Outdoors      995582.72
    -- Fitness       280044.14
    ```

2. Comprueba que la suma de los departamentos coincide con el total de `order_items`. ¿Qué habría pasado con el total si alguna línea de pedido tuviera un producto sin departamento?

3. Guarda la referencia en un fichero. En las próximas sesiones cambiaremos de herramienta varias veces y siempre comprobaremos que el resultado es este:

    ```python
    con.sql(f"COPY referencia TO '{PROYECTO}/referencia.parquet'")
    ```

4. Obtén los tres clientes con más ingresos mediante `rank()` y `QUALIFY`. Los importes deben ser 10524.17, 9299.03 y 9296.14.

    !!! tip "Agrupa antes en una CTE"
        DuckDB todavía no permite combinar `QUALIFY` con `GROUP BY ALL` en la misma consulta. Calcula primero los ingresos por cliente en una CTE y aplica el *ranking* después.

5. Añade a la ficha del origen qué hemos contado como ingreso. ¿Incluye los pedidos cancelados?

## ¿Y con IA?

### Qué se hace hoy

Traducir una pregunta a SQL (*text-to-SQL*) es uno de los usos más extendidos de la IA en analítica. Se puede hacer copiando el esquema en un asistente o conectándolo a la base de datos mediante MCP, un protocolo abierto que le permite consultar las tablas y ejecutar él mismo el SQL. DuckDB tiene un [servidor MCP](https://github.com/motherduckdb/mcp-server-motherduck) que trabaja con ficheros locales y, por defecto, en modo de solo lectura.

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
- ¿Ha tenido en cuenta que el primer mes solo tiene datos desde el día 25?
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

    En los 30 minutos finales, cada participante elige una actividad de la semana, la adapta a su módulo y anota qué RA y CE evaluaría con ella.

## Hasta la próxima sesión

Lee [de OLTP a OLAP](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#de-oltp-a-olap) en Modelado dimensional.

## Diapositivas

Por publicar.

---

[Sesión 1](sesion-01.md) · [Sesión 3](sesion-03.md)
