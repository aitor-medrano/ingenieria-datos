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

La sesión está planificada para 3h de duración, con tiempo para la lectura y la propuesta de actividad.

| Tiempo | Qué hacemos |
| --- | --- |
| 35 min | De OLTP a OLAP, los cuatro pasos de Kimball y el grano |
| 45 min | Dimensiones, tabla de hechos y esquema en estrella |
| 30 min | Dimensiones que cambian: SCD tipo 1 y tipo 2 |
| 55 min | Actividad |
| 15 min | ¿Y con IA? |

## Antes de empezar

Usamos la misma receta que en la semana 1:

```bash
docker compose --profile fuentes up -d
```

Para la actividad necesitas la base de datos `/workspace/notebooks/proyecto/retail.duckdb`, con las seis tablas de la tienda y la tabla `referencia` que creaste en la [actividad de la sesión 2](sesion-02.md#actividad-de-la-sesion).

!!! warning "Un solo cuaderno a la vez"
    DuckDB solo permite que un proceso escriba en el fichero. Si el cuaderno de la sesión 2 sigue abierto, reinicia su *kernel* antes de comenzar.

## Orden de lectura

Igual que en las sesiones anteriores, la columna "En la sesión" indica los apartados que se van a leer y comentar, y la columna "Para profundizar", los que conviene leer después.

Comenzaremos comparando un modelo pensado para escribir con otro pensado para analizar, y veremos los cuatro pasos que se siguen para diseñarlo, deteniéndonos en el grano, que es la decisión que condiciona todas las demás. A continuación, construiremos las dimensiones de producto y de cliente y la tabla de hechos, y las uniremos en un esquema en estrella. Finalmente, veremos qué hacer cuando un dato de una dimensión cambia, siguiendo paso a paso el ejemplo de tres clientes.

| Apuntes | En la sesión | Para profundizar |
| --- | --- | --- |
| [Modelado dimensional](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html) | [De OLTP a OLAP](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#de-oltp-a-olap), [los cuatro pasos](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#el-proceso-de-diseno-en-cuatro-pasos) y [el grano](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#el-grano) | [Tipos de métrica](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#tipos-de-metrica) y [métricas semiaditivas](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#snapshots-y-metricas-semiaditivas) |
| [Dimensiones](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#creando-las-dimensiones) y [hechos](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#tabla-de-hechos) | [Producto](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#la-dimension-de-producto), [cliente](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#la-dimension-de-cliente), [tabla de hechos](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#tabla-de-hechos) y [esquema en estrella](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#esquema-en-estrella) | [La dimensión de fecha](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#la-dimension-de-fecha) y [estrella o copo de nieve](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#estrella-vs-copo-de-nieve) |
| [Dimensiones lentamente cambiantes](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#dimensiones-lentamente-cambiantes) | [SCD tipo 2 paso a paso](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#scd-tipo-2-paso-a-paso) | [SCD tipo 2 sobre datos reales](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#scd-tipo-2-sobre-datos-reales) y [arquitectura de bus](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#arquitectura-de-bus) |

## Ideas clave

1. Un modelo normalizado facilita escribir. Un modelo dimensional facilita preguntar, a cambio de repetir algunos datos.
2. El grano dice qué representa una fila de la tabla de hechos. Se decide antes que las columnas, y todas las filas lo comparten.
3. Los hechos guardan lo que medimos y las dimensiones, el contexto por el que filtramos y agrupamos.
4. Un `JOIN` que no encuentra pareja elimina filas sin avisar. Con `LEFT JOIN` y un miembro desconocido, la venta sigue contando.
5. La estrella se elige porque se entiende mejor. En un motor columnar apenas se nota en la velocidad.
6. Una SCD tipo 1 sobrescribe el dato y pierde la historia. Una tipo 2 guarda cada versión con sus fechas de vigencia.
7. Toda carga termina con un control: filas, importe total y filas sin dimensión.

## Actividad de la sesión

Seguimos con el proyecto. Ya sabemos cuánto ingresa cada departamento, pero para obtenerlo hubo que combinar cuatro tablas. Ahora construimos una estrella que lo haga más sencillo y comprobamos que no hemos perdido nada por el camino.

Crea el cuaderno `/workspace/notebooks/sesion-03.ipynb` y abre la base de datos del proyecto:

```python
import duckdb

PROYECTO = "/workspace/notebooks/proyecto"
con = duckdb.connect(f"{PROYECTO}/retail.duckdb")
con.sql("SHOW TABLES").show()
```

1. Antes de escribir código, declara en una celda *Markdown* el grano de la tabla de hechos con una frase. ¿Se podría guardar en ella el total del pedido?

2. Crea `dim_producto`, `dim_cliente` y `fact_ventas` con el código de los apuntes. Incluye el miembro desconocido en las dos dimensiones.

3. Calcula los ingresos por departamento con la estrella y compáralos con la referencia de la sesión 2. Si no hay diferencias, la consulta no devuelve ninguna fila:

    ```sql
    SELECT ...
    EXCEPT
    FROM referencia;
    ```

    `EXCEPT` solo mira en un sentido. ¿Qué error no detectaría?

4. Prepara un control de la carga que puedas repetir. En una sola fila debe mostrar las líneas de `order_items`, las líneas de `fact_ventas`, cuántas apuntan al producto desconocido y el importe total.

5. Añade una venta de un producto que no existe, vuelve a crear `fact_ventas` y repite el control. ¿Qué ha cambiado?

    ```sql
    INSERT INTO order_items VALUES (172199, 1, 9999, 1, 100.0, 100.0);
    ```

6. Cambia los dos `LEFT JOIN` de `fact_ventas` por `JOIN`, vuelve a crearla y repite el control. ¿Qué venta falta? ¿Te habría avisado DuckDB?

7. Deja los datos como estaban: borra la línea, vuelve a crear `fact_ventas` con `LEFT JOIN` y comprueba el control. Después, guarda la estrella en el proyecto, porque la subiremos al lago en la sesión 4:

    ```python
    con.sql("DELETE FROM order_items WHERE order_item_id = 172199")
    ...
    for tabla in ["dim_producto", "dim_cliente", "fact_ventas"]:
        con.sql(f"COPY {tabla} TO '{PROYECTO}/{tabla}.parquet'")
    ```

8. Amplía la ficha del origen en una celda *Markdown*:
    - El grano y las métricas de `fact_ventas`, y cuáles se pueden sumar.
    - De los datos de un cliente, ¿en cuáles conservarías la historia y en cuáles basta con el último valor?

!!! example "Para ir más allá"
    - Crea [`dim_fecha`](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#la-dimension-de-fecha) y averigua qué día de la semana se ingresa más.
    - Construye `dim_cliente_hist` con el [histórico de clientes](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#scd-tipo-2-sobre-datos-reales). Compara los ingresos de cada provincia según dónde vivía el cliente al comprar y según dónde vive ahora. ¿Cambia el total? ¿Qué provincia varía más?

## ¿Y con IA?

### Qué se hace hoy

A partir de las tablas de origen, un asistente propone un esquema en estrella en segundos. Es un buen primer borrador y sirve para comparar alternativas. Lo que no puede decidir es el grano, porque depende de las preguntas que quiera hacer el negocio, ni qué cambios de un cliente merece la pena conservar.

### Pruébalo

Dale a tu asistente los nombres de las seis tablas y sus columnas, y pídele:

```text
Diseña un esquema en estrella para analizar las ventas de esta tienda.
Indica el grano de cada tabla de hechos, sus métricas y sus dimensiones.
Quiero poder consultar las ventas según la provincia en la que vivía el
cliente cuando compró.
```

Después, discútelo con él. Pregúntale qué preguntas no se podrían responder con ese grano.

### Qué revisar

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

## En tu aula

!!! tip "Traslado al aula"
    - RA y CE: RA.BDA01 (a, c, d) y RA.BDA05 (d).
    - Secuenciación: el grano y la primera estrella, antes que la SCD tipo 2. El ejemplo con tres clientes permite ver todas las filas en pantalla antes de pasar a los datos reales.
    - Actividades para el alumnado: las de [Modelado dimensional](https://aitor-medrano.github.io/iabd/de/modelado-dimensional.html#actividades). La primera, modelar las devoluciones, se resuelve en papel y sirve para comprobar si han entendido el grano.

    Errores típicos:

    - Elegir las columnas antes de declarar el grano.
    - Responder con la media por línea, 199,32, cuando preguntan por el ticket medio, 597,63.
    - Usar `JOIN` al crear una dimensión y perder 264 productos sin darse cuenta.
    - Sumar precios unitarios o existencias de varios días.
    - Reprocesar una extracción antigua en una SCD tipo 2.
