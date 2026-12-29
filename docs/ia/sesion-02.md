---
title: "¿Y con IA? 2. Preguntar a los datos en lenguaje natural"
description: "Cápsula opcional de 15-20 minutos para la sesión 2 del curso de ingeniería de datos para profesorado"
---

# Preguntar a los datos en lenguaje natural

Lectura extra de la [sesión 2](../sesiones/sesion-02.md), de entre 15 y 20 minutos. Ninguna sesión depende de ella.

Necesitas un asistente de IA, el que prefieras. Trabajaremos con `retail.duckdb`, la base de datos que creaste en la actividad de la sesión 2.

## Qué se hace hoy

Traducir una pregunta a SQL (*text-to-SQL*) es uno de los usos más extendidos de la IA en analítica. Se puede hacer copiando el esquema en un asistente o conectándolo a la base de datos mediante MCP, un protocolo abierto que le permite consultar las tablas y ejecutar él mismo el SQL. DuckDB tiene un [servidor MCP](https://github.com/motherduckdb/mcp-server-motherduck) que trabaja con ficheros locales y, por defecto, en modo de solo lectura. Si quieres montarlo con los ficheros del proyecto, sigue la página extra [Consultar DuckDB desde un asistente con MCP](../extras/mcp-duckdb.md).

El asistente suele acertar con la sintaxis. Lo que no conoce es el negocio: qué cuenta como venta, qué estados de pedido se descartan o qué mes está incompleto.

## Pruébalo

Descarga [`retail_db.sql`](retail_db.sql){ download="retail_db.sql" }, que contiene las sentencias `CREATE TABLE` de las seis tablas, sin ningún dato. Adjúntalo a tu asistente, o pega su contenido, y pídele lo siguiente sin explicarle nada más:

```text
Escribe una consulta para DuckDB que calcule los ingresos de cada mes y su
variación porcentual respecto al mes anterior.
```

Ejecútala en `retail.duckdb` y compara el resultado con el del [caso 1](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#caso-1-analitica-de-ventas) de los apuntes.

!!! tip "Con tus propias bases de datos"

    En DuckDB puedes obtener las sentencias `CREATE TABLE` de cualquier base de datos con `SELECT sql FROM duckdb_tables();`.

## Qué revisar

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
