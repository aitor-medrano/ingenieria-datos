---
title: "¿Y con IA? 6. Pruebas de dbt escritas por un asistente"
description: "Cápsula opcional de 15-20 minutos para la sesión 6 del curso de ingeniería de datos para profesorado"
---

# Pruebas de dbt escritas por un asistente

Lectura extra de la [sesión 6](../sesiones/sesion-06.md), de entre 15 y 20 minutos. Ninguna sesión depende de ella.

Necesitas un asistente de IA, el que prefieras. Para ejecutar las pruebas, usa el proyecto de dbt de los apuntes, con el modelo `fact_ventas` ya creado.

## Qué se hace hoy

Los asistentes escriben modelos de dbt, su documentación y sus pruebas. dbt Labs publica dos ayudas que funcionan con proyectos locales: unas [guías de trabajo para asistentes](https://github.com/dbt-labs/dbt-agent-skills) (*Agent Skills*) y un [servidor MCP](https://github.com/dbt-labs/dbt-mcp) con el que el asistente consulta el linaje y ejecuta órdenes como `dbt build`. Parte de sus herramientas necesita una cuenta en la plataforma de dbt. Las que ejecutan modelos pueden modificar la base de datos, así que conviene leer cada orden antes de aceptarla.

Las pruebas permiten revisar lo que ha escrito el asistente, salvo que también las haya escrito él.

## Pruébalo

Pega en tu asistente el SQL de `fact_ventas`, sin explicarle el grano, y pídele:

```text
Este es un modelo de dbt con las ventas de una tienda. Escribe las pruebas que
añadirías, incluida una que garantice que no hay ventas duplicadas. Explica
qué comprueba cada una.
```

Añádelas al proyecto y ejecuta `dbt test`. Si alguna falla, pregúntale cómo lo arreglaría, pero no apliques todavía el cambio.

## Qué revisar

- ¿Ha supuesto que un producto aparece una sola vez en cada pedido? Esa prueba falla en 19.030 casos y los datos son correctos: el pedido 5, por ejemplo, tiene dos líneas del mismo producto. La clave del hecho es `linea_id`.
- ¿Propone eliminar las filas repetidas para que la prueba pase? Si dejamos una fila por pedido y producto, todas las pruebas de unicidad pasan, pero perdemos más de cuatro millones de ingresos:

    | `fact_ventas` | Filas | Ingresos |
    | --- | --- | --- |
    | Original | 172.198 | 34.322.619,93 |
    | Sin «duplicados» | 151.442 | 30.162.520,42 |

- ¿Hay alguna prueba que compare el resultado con un dato externo al modelo? `unique` y `not_null` no detectan la pérdida anterior. Esta consulta, guardada en `tests/total_ventas.sql`, sí. dbt da la prueba por buena cuando no devuelve filas:

    ```sql
    select round(sum(importe), 2) as total
    from {{ ref('fact_ventas') }}
    having round(sum(importe), 2) <> 34322619.93
    ```

- Cuando una prueba falla, ¿ha cambiado el modelo, la prueba o los datos? Pídele que justifique la decisión antes de aceptarla.
