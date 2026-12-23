---
title: "Sesión 2. SQL analítico con DuckDB"
description: "DuckDB como motor analítico: SQL amigable, agregaciones, funciones de ventana y validación de consultas generadas con IA"
---

# Sesión 2. SQL analítico con DuckDB

Semana 1 · 3 h

En esta sesión respondemos preguntas de negocio sobre `retail_db` con DuckDB. La pregunta principal, los ingresos por departamento, volverá a aparecer cuando transformemos los datos con dbt y con Spark.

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
| 40 min | Actividad, con una consulta generada con IA |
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

En un cuaderno nuevo de JupyterLab, cargamos las seis tablas en una base de datos persistente:

```python
import duckdb

ORIGEN = "/sample-data/retail_db"
con = duckdb.connect("/workspace/notebooks/retail.duckdb")

for tabla in ["departments", "categories", "products",
              "customers", "orders", "order_items"]:
    con.sql(f"""
        CREATE OR REPLACE TABLE {tabla} AS
        FROM '{ORIGEN}/retail_db_{tabla}.csv'
    """)

con.sql("SHOW TABLES").show()
```

## Qué leer

| Apuntes | En la sesión | Para profundizar |
| --- | --- | --- |
| [SQL analítico: DuckDB](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#duckdb) | [Primeros pasos](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#primeros-pasos) y [SQL amigable](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#sql-amigable) | [Cargando datos](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#cargando-datos) y [ficheros grandes](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#manejando-ficheros-grandes) |
| [Agrupar y combinar](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#nivel-2-agrupar-y-combinar) | [Combinaciones y agregaciones](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#combinaciones-y-agregaciones) y [CTE](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#cte) | [Agregaciones multinivel](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#agregaciones-multinivel) y [pivotar](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#pivotar) |
| [Funciones de ventana](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#nivel-3-funciones-de-ventana) | [Ranking](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#funciones-de-ranking) y [desplazamiento](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#desplazamiento) | [Caso 1: analítica de ventas](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#caso-1-analitica-de-ventas) |

## Actividad de la sesión

1. Calcula los ingresos por departamento, de mayor a menor. Guarda el resultado, porque lo usaremos de referencia en las sesiones de dbt y Spark.

    ```sql
    SELECT d.department_name,
           round(sum(oi.order_item_subtotal), 2) AS ingresos
    FROM order_items oi
    JOIN products p    ON p.product_id = oi.order_item_product_id
    JOIN categories c  ON c.category_id = p.product_category_id
    JOIN departments d ON d.department_id = c.category_department_id
    GROUP BY ALL
    ORDER BY ingresos DESC;
    -- Fan Shop    17107765.88
    -- Apparel      7323700.2
    -- Golf         4609028.22
    -- Footwear     4006498.77
    -- Outdoors      995582.72
    -- Fitness       280044.14
    ```

2. Comprueba que la suma de los departamentos coincide con el total de `order_items`. ¿Qué habría pasado con el total si alguna línea de pedido tuviera un producto sin departamento?

3. Obtén los tres clientes con más ingresos mediante `rank()` y `QUALIFY`. Los importes deben ser 10524.17, 9299.03 y 9296.14.

    !!! tip "Agrupa antes en una CTE"
        DuckDB todavía no permite combinar `QUALIFY` con `GROUP BY ALL` en la misma consulta. Calcula primero los ingresos por cliente en una CTE y aplica el *ranking* después.

4. Pide a un asistente de IA la variación mensual de los ingresos, dándole solo los nombres de las tablas y sus columnas. Después:
    - Compara el resultado con el del [caso 1](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#caso-1-analitica-de-ventas) de los apuntes.
    - Anota qué ha supuesto el asistente sin decírtelo, por ejemplo, qué estados de pedido cuentan como venta.
    - Escribe la comprobación que le pedirías a tu alumnado para aceptar la consulta.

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
