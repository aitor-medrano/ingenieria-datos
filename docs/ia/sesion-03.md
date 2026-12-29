---
title: "¿Y con IA? 3. Discutir un modelo con un asistente"
description: "Cápsula opcional de 15-20 minutos para la sesión 3 del curso de ingeniería de datos para profesorado"
---

# Discutir un modelo con un asistente

Lectura extra de la [sesión 3](../sesiones/sesion-03.md), de entre 15 y 20 minutos. Ninguna sesión depende de ella.

Necesitas un asistente de IA, el que prefieras. No hay que arrancar ningún contenedor. La última comprobación se puede leer sin ejecutarla.

## Qué se hace hoy

A partir de las tablas de origen, un asistente propone un esquema en estrella en segundos. Es un buen primer borrador y sirve para comparar alternativas. Lo que no puede decidir es el grano, porque depende de las preguntas que quiera hacer el negocio, ni qué cambios de un cliente merece la pena conservar.

## Pruébalo

Descarga [`retail_db.sql`](retail_db.sql){ download="retail_db.sql" }, el esquema de las seis tablas de origen (es el mismo fichero que en la cápsula de la sesión 2). Adjúntalo a tu asistente, o pega su contenido, y pídele:

```text
Diseña un esquema en estrella para analizar las ventas de esta tienda.
Indica el grano de cada tabla de hechos, sus métricas y sus dimensiones.
Quiero poder consultar las ventas según la provincia en la que vivía el
cliente cuando compró.
```

Después, discútelo con él. Pregúntale qué preguntas no se podrían responder con ese grano.

## Qué revisar

- ¿Ha declarado el grano con una frase del negocio, como "una línea de un pedido"? Si propone una fila por pedido, ya no podrás analizar los productos.
- ¿Ha añadido el total del pedido a la tabla de líneas? Se repetiría en cada línea y, al sumarlo, los ingresos pasarían de 34,3 a 125,7 millones.
- ¿Ha elegido una SCD tipo 2 para la provincia? Si lo ha hecho, comprueba cómo enlaza las ventas. Al combinar solo por el identificador del cliente, sin las fechas de vigencia, las ventas de quien se ha mudado se cuentan varias veces. Con `dim_cliente_hist`, la dimensión que se construye en [SCD tipo 2 sobre datos reales](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#scd-tipo-2-sobre-datos-reales):

    ```sql
    SELECT count(*) AS lineas, round(sum(f.importe), 2) AS importe
    FROM fact_ventas f
    JOIN dim_cliente c      ON c.cliente_sk = f.cliente_sk
    JOIN dim_cliente_hist h ON h.cliente_id = c.cliente_id;
    -- 186186   37107714.09
    ```

    Si añadimos `AND f.fecha_id BETWEEN h.valido_desde AND h.valido_hasta`, volvemos a tener 172.198 líneas y 34.322.619,93.
