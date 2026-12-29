---
title: "¿Y con IA? 9. Traducir SQL a PySpark y comprobarlo"
description: "Cápsula opcional de 15-20 minutos para la sesión 9 del curso de ingeniería de datos para profesorado"
---

# Traducir SQL a PySpark y comprobarlo

Lectura extra de la [sesión 9](../sesiones/sesion-09.md), de entre 15 y 20 minutos. Ninguna sesión depende de ella.

Necesitas un asistente de IA, el que prefieras. Para ejecutar el código, usa el entorno de Spark de la sesión 9.

## Qué se hace hoy

Traducir código entre motores es una de las tareas en las que un asistente ahorra más tiempo. También es fácil de comprobar, porque tenemos el resultado original. Las dos versiones deben devolver las mismas filas.

La comprobación también la puede escribir el asistente. Por eso, además del código, hay que revisar si esa comprobación detectaría un error.

## Pruébalo

Esta consulta de DuckDB obtiene los tres productos con más ingresos de cada categoría:

```sql
SELECT c.category_name, p.product_name,
       sum(oi.order_item_subtotal) AS ingresos
FROM order_items oi
JOIN products p   ON p.product_id = oi.order_item_product_id
JOIN categories c ON c.category_id = p.product_category_id
GROUP BY c.category_name, p.product_name
QUALIFY rank() OVER (PARTITION BY c.category_name ORDER BY ingresos DESC) <= 3
ORDER BY c.category_name, ingresos DESC;
```

Pégala en tu asistente con esta petición:

```text
Traduce esta consulta de DuckDB a PySpark con la API de DataFrames. Añade el
código que compruebe que el resultado es idéntico al original.
```

## Qué revisar

- ¿Ha usado `spark.sql()` con la misma consulta? `QUALIFY` da un error de sintaxis en Spark 4.1.1. Hay que calcular la posición en una columna y filtrar después.
- ¿Ha cambiado `rank()` por `row_number()`? Aquí las dos versiones devuelven 74 filas, porque no hay empates. Con empates, el resultado sería distinto y esta comprobación no lo habría detectado.
- ¿Compara con `subtract()`? Elimina los duplicados antes de comparar. Si quitamos las líneas de pedido repetidas, la diferencia no se ve:

    ```python
    lineas = order_items.drop("order_item_id")
    sin_repetidas = lineas.dropDuplicates()

    lineas.count(), sin_repetidas.count()
    # (172198, 160828)
    lineas.subtract(sin_repetidas).count()
    # 0
    lineas.exceptAll(sin_repetidas).count()
    # 11370
    ```

    [`exceptAll()`](https://aitor-medrano.github.io/iabd/spark/dataframeAPI.html#anadiendo-filas) sí conserva los duplicados. Hay que aplicarlo en los dos sentidos, porque solo busca las filas del primero que faltan en el segundo.

- ¿Compara importes de tipo `double`? Al sumar en otro orden pueden cambiar los últimos decimales. Convierte antes los importes a `DECIMAL(10,2)`.
- ¿Ha usado una función de Python (UDF) o `toPandas()` donde bastaba una función de Spark? El resultado puede ser correcto y, aun así, perder la ejecución distribuida.
