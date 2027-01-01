---
title: "Sesión 10. Medallion con Spark"
description: "Un pipeline por capas que se puede repetir, aparta los datos erróneos y solo publica lo que cuadra"
---

# Sesión 10. Medallion con Spark

En la sesión 7 una sola venta errónea dejó sin actualizar el informe completo, y nos preguntamos si era lo mejor. En esta sesión construimos una alternativa: un *pipeline* por capas que conserva todo lo que llega, aparta las filas que no cumplen las reglas y publica el resto solo si las cuentas cuadran. Con ella cerramos el proyecto del curso.

## Objetivos

Al terminar la sesión, serás capaz de:

- Definir qué guarda, cómo se escribe y qué se comprueba en cada capa.
- Cargar un lote que se puede repetir sin duplicar datos.
- Apartar en una cuarentena las filas erróneas, con el motivo.
- Publicar en dos pasos, auditando el resultado antes de que nadie lo vea.

## Dónde estamos

<figure markdown="1">
  <picture>
    <source media="(max-width: 600px)" srcset="../images/10ciclo-dato-movil.svg">
    <img src="../images/10ciclo-dato.svg" alt="Ciclo del dato del curso, con la parte de esta sesión resaltada: Arquitectura medallion">
  </picture>
  <figcaption>En color, lo que trabajamos hoy. En tono suave, lo que ya hemos visto. En gris, lo que veremos más adelante.</figcaption>
</figure>

## Plan de la sesión

Igual que en las sesiones anteriores, hay un bloque de teoría, una actividad y un bloque de traslado al aula. La actividad termina el proyecto del curso, así que ocupa algo más de tiempo.

La sesión está planificada para 3h de duración, con tiempo para la lectura y la propuesta de actividad. Los bloques suman 2 h y 40 min, y el resto queda de margen.

| Tiempo | Qué hacemos |
| --- | --- |
| 20 min | El contrato de cada capa, idempotencia y calidad |
| 35 min | *Bronze* y *silver*: lotes, reglas y cuarentena |
| 25 min | *Gold*: escribir, auditar y publicar |
| 80 min | Actividad |

La cápsula [¿Y con IA?](../ia/sesion-10.md) es opcional y no cuenta en las 3 h.

## Antes de empezar

Seguimos con la receta `spark`:

```bash
docker compose --profile spark up -d
```

Trabajamos en el *JupyterLab* de *Spark*, en <http://localhost:8889>. Si queda abierto el cuaderno de la sesión 9, detén su *kernel* para liberar memoria.

Para la actividad necesitas las tablas de `proyecto_bronze` de la [sesión 8](sesion-08.md#actividad-de-la-sesion) y `referencia.parquet`.

## Orden de lectura

Igual que en las sesiones anteriores, la columna "En la sesión" indica los apartados que se van a leer y comentar, y la columna "Para profundizar", los que conviene leer después.

Comenzaremos con el contrato de cada capa y con las dos propiedades que buscamos: que repetir una carga no cambie nada y que cada error se detecte donde corresponde. A continuación, veremos cómo se carga un lote en *bronze* y cómo pasan los pedidos a *silver*, con su cuarentena. Finalmente, seguiremos la publicación en *gold* con ramas de *Iceberg* y lo que ocurre al llegar un segundo lote.

Todas las lecturas de la sesión están en la misma página de los apuntes, [Medallion con Spark e Iceberg](https://aitor-medrano.github.io/iabd/spark/medallion.html). Cada fila de la tabla es uno de los bloques del [plan de la sesión](#plan-de-la-sesion), con los apartados que le corresponden:

| Bloque | En la sesión | Para profundizar |
| --- | --- | --- |
| El contrato de cada capa, idempotencia y calidad (20 min) | [Diseño por capas](https://aitor-medrano.github.io/iabd/spark/medallion.html#diseno-por-capas): [el contrato de cada capa](https://aitor-medrano.github.io/iabd/spark/medallion.html#el-contrato-de-cada-capa), [idempotencia](https://aitor-medrano.github.io/iabd/spark/medallion.html#idempotencia) y [calidad por capa](https://aitor-medrano.github.io/iabd/spark/medallion.html#calidad-por-capa) | [Resumen: los patrones del lago](https://aitor-medrano.github.io/iabd/spark/medallion.html#resumen-los-patrones-del-lago) |
| *Bronze* y *silver*: lotes, reglas y cuarentena (35 min) | [*Bronze*: cargar sin duplicar](https://aitor-medrano.github.io/iabd/spark/medallion.html#bronze-cargar-sin-duplicar): [extraer un lote](https://aitor-medrano.github.io/iabd/spark/medallion.html#extraer-un-lote) y [sustituir el lote, no añadirlo](https://aitor-medrano.github.io/iabd/spark/medallion.html#sustituir-el-lote-no-anadirlo)<br>[*Silver*: pedidos con cuarentena](https://aitor-medrano.github.io/iabd/spark/medallion.html#silver-pedidos-con-cuarentena): [la tabla y las reglas](https://aitor-medrano.github.io/iabd/spark/medallion.html#la-tabla-y-las-reglas), [la cuarentena](https://aitor-medrano.github.io/iabd/spark/medallion.html#la-cuarentena), [`MERGE INTO` con Spark SQL](https://aitor-medrano.github.io/iabd/spark/medallion.html#merge-into-con-spark-sql) y [las líneas de pedido](https://aitor-medrano.github.io/iabd/spark/medallion.html#las-lineas-de-pedido) | [Las extracciones de clientes](https://aitor-medrano.github.io/iabd/spark/medallion.html#las-extracciones-de-clientes) y [*silver*: clientes con historia](https://aitor-medrano.github.io/iabd/spark/medallion.html#silver-clientes-con-historia) |
| *Gold*: escribir, auditar y publicar (25 min) | [*Gold*: publicar solo lo que cuadra](https://aitor-medrano.github.io/iabd/spark/medallion.html#gold-publicar-solo-lo-que-cuadra): [*write-audit-publish* con ramas](https://aitor-medrano.github.io/iabd/spark/medallion.html#write-audit-publish-con-ramas)<br>[Un segundo lote](https://aitor-medrano.github.io/iabd/spark/medallion.html#un-segundo-lote): [cambios en el origen](https://aitor-medrano.github.io/iabd/spark/medallion.html#cambios-en-el-origen) y [procesando el lote](https://aitor-medrano.github.io/iabd/spark/medallion.html#procesando-el-lote) | [El resultado](https://aitor-medrano.github.io/iabd/spark/medallion.html#el-resultado), [el *pipeline* completo](https://aitor-medrano.github.io/iabd/spark/medallion.html#el-pipeline-completo), [repetir no cambia nada](https://aitor-medrano.github.io/iabd/spark/medallion.html#repetir-no-cambia-nada), [mantenimiento](https://aitor-medrano.github.io/iabd/spark/medallion.html#mantenimiento) y [optimización](https://aitor-medrano.github.io/iabd/spark/optimizacion.html) |

Los elementos más importantes vienen resumidos en las [diapositivas de la sesión](../slides/slides-10.pdf). Conviene leerlas después de la sesión para repasar los conceptos.

<iframe src="../slides/slides-10.pdf#navpanes=0&view=FitH"
        title="Diapositivas de la sesión 10" loading="lazy"
        style="width: 100%; aspect-ratio: 16 / 10; border: 0;"></iframe>

## Ideas clave

1. Cada capa tiene un contrato: qué guarda, cómo se escribe y qué se comprueba. Y solo lee de la anterior.
2. *Bronze* no rechaza nada. Es la prueba de lo que llegó y permite reconstruir el resto.
3. En *silver*, una fila que incumple una regla no se tira ni detiene la carga. Se aparta con su motivo para que alguien la revise.
4. *Gold* se comprueba entero antes de publicarlo. Con una rama de *Iceberg*, nadie ve el resultado hasta que se aprueba.
5. La fecha del lote es un parámetro. Si el código pregunta qué día es hoy, no se puede repetir una carga antigua.
6. Sustituir la partición del lote en *bronze*, `MERGE` en *silver* y recalcular *gold* son tres formas de conseguir que repetir no cambie el resultado.
7. Una cuarentena que nadie revisa es una forma lenta de perder datos.

## Actividad de la sesión

Cerramos el proyecto. Cargaremos las líneas de pedido por lotes, separaremos las que no cumplen las reglas y publicaremos los ingresos por departamento solo si cuadran con lo que ha llegado. Después recibiremos un segundo lote, con ventas correctas y erróneas.

Los pedidos llegan hasta el 24 de julio de 2014, así que haremos como si el primer lote se extrajera el día 25 y el segundo, el 26.

Si un paso te lleva más de cinco minutos, abre su pista. Lo importante es entender el resultado, no escribir todo el código.

Crea el cuaderno `/workspace/notebooks/sesion-10.ipynb`:

```python
import os
from pyspark.sql import SparkSession
from pyspark.sql import functions as F

spark = SparkSession.builder.appName("sesion-10").getOrCreate()

PROYECTO = "/workspace/notebooks/proyecto"
BRONZE, SILVER, GOLD = ("lago.proyecto_bronze", "lago.proyecto_silver", "lago.proyecto_gold")

URL = f"jdbc:mysql://{os.environ['MYSQL_HOST']}:3306/retail_db"
PROPIEDADES = {
    "driver": "com.mysql.cj.jdbc.Driver",
    "user": os.environ["MYSQL_USER"],
    "password": os.environ["MYSQL_PASSWORD"],
}

# Para poder repetir la actividad desde el principio
for tabla in [f"{BRONZE}.lineas", f"{SILVER}.lineas",
              f"{SILVER}.cuarentena", f"{GOLD}.ventas_departamento"]:
    spark.sql(f"DROP TABLE IF EXISTS {tabla} PURGE")
```

1. Escribe el contrato antes que el código. Completa la tabla en una celda *Markdown*. La primera fila sirve de ejemplo:

    | Capa | Qué guarda | Cómo se escribe | Qué se comprueba |
    | --- | --- | --- | --- |
    | `proyecto_bronze.lineas` | Cada extracción completa, con su lote | Se sustituye la partición del lote | Nada |
    | `proyecto_silver.lineas` | | | |
    | `proyecto_silver.cuarentena` | | | |
    | `proyecto_gold.ventas_departamento` | | | |

2. Carga el primer lote en *bronze*.

    1. Completa la función para que sustituya el lote si ya estaba:

        ```python
        def cargar_bronze(lote):
            lineas = (spark.read.jdbc(URL, "order_items", properties=PROPIEDADES)
                      .withColumn("_lote", F.lit(lote).cast("date"))
                      .withColumn("_ingested_at", F.current_timestamp()))
            if spark.catalog.tableExists(f"{BRONZE}.lineas"):
                ...
            else:
                lineas.writeTo(f"{BRONZE}.lineas").partitionedBy("_lote").create()
        ```

        ??? tip "Pista"
            `overwritePartitions()` sustituye solo las particiones que aparecen en los datos nuevos:

            ```python
            lineas.writeTo(f"{BRONZE}.lineas").overwritePartitions()
            ```

    1. Cárgalo dos veces seguidas y cuenta las filas de cada `_lote`. ¿Qué habría pasado con `append()`?

        ```python
        cargar_bronze("2014-07-25")
        cargar_bronze("2014-07-25")
        spark.table(f"{BRONZE}.lineas").groupBy("_lote").count().show()
        ```

3. Separa las filas correctas de las erróneas.

    1. Crea las dos tablas de *silver*:

        ```python
        spark.sql(f"""
            CREATE TABLE {SILVER}.lineas (
                linea_id INT, pedido_id INT, producto_id INT, cantidad INT,
                precio DECIMAL(10,2), importe DECIMAL(10,2),
                departamento STRING, _lote DATE
            ) USING iceberg
        """)
        spark.sql(f"""
            CREATE TABLE {SILVER}.cuarentena (
                linea_id INT, registro STRING, _motivo STRING, _lote DATE
            ) USING iceberg PARTITIONED BY (_lote)
        """)
        ```

    1. Completa las reglas. La función no descarta nada: añade a cada fila el motivo por el que se rechazaría, o `NULL` si es correcta. Faltan dos: que la cantidad sea positiva y que el importe sea la cantidad por el precio, con un céntimo de margen:

        ```python
        def validar(lote):
            productos = spark.sql(f"""
                SELECT p.product_id AS producto_id, true AS _producto,
                       d.department_name AS departamento
                FROM {BRONZE}.products p
                LEFT JOIN {BRONZE}.categories c ON c.category_id = p.product_category_id
                LEFT JOIN {BRONZE}.departments d ON d.department_id = c.category_department_id
            """)
            lineas = (spark.table(f"{BRONZE}.lineas").where(F.col("_lote") == lote)
                .select(F.col("order_item_id").alias("linea_id"),
                        F.col("order_item_order_id").alias("pedido_id"),
                        F.col("order_item_product_id").alias("producto_id"),
                        F.col("order_item_quantity").cast("int").alias("cantidad"),
                        F.col("order_item_product_price").cast("decimal(10,2)").alias("precio"),
                        F.col("order_item_subtotal").cast("decimal(10,2)").alias("importe"),
                        "_lote"))
            return (lineas.join(productos, "producto_id", "left")
                .withColumn("_motivo",
                    F.when(F.col("_producto").isNull(), "producto inexistente")
                     .when(F.col("departamento").isNull(), "producto sin departamento")
                     ...))
        ```

        ??? tip "Pista"
            ```python
            .when(F.col("cantidad") <= 0, "cantidad no positiva")
            .when(F.abs(F.col("importe") - F.col("cantidad") * F.col("precio")) > 0.01,
                  "importe incoherente")
            ```

    1. ¿Por qué el `join` con los productos es `left`? ¿Qué filas perderías con el normal, y quién se daría cuenta?

    1. Comprueba cuántas filas del primer lote falla cada regla. ¿Es lo que esperabas después de perfilar los datos en la sesión 7?

        ```python
        validar("2014-07-25").groupBy("_motivo").count().show()
        ```

4. Lleva cada fila a su sitio.

    1. Completa el `MERGE`. Una línea de pedido ya registrada no cambia, así que solo hay que insertar las nuevas:

        ```python
        DATOS = ["linea_id", "pedido_id", "producto_id", "cantidad", "precio", "importe"]

        def cargar_silver(lote):
            revisadas = validar(lote)
            (revisadas.where("_motivo IS NOT NULL")
                .select("linea_id", F.to_json(F.struct(*DATOS)).alias("registro"),
                        "_motivo", "_lote")
                .writeTo(f"{SILVER}.cuarentena").overwritePartitions())
            (revisadas.where("_motivo IS NULL")
                .select(*DATOS, "departamento", "_lote")
                .createOrReplaceTempView("lineas_lote"))
            spark.sql(f"""
                MERGE INTO {SILVER}.lineas AS s
                USING lineas_lote AS b
                ON ...
                WHEN NOT MATCHED THEN INSERT *
            """)

        cargar_silver("2014-07-25")
        ```

        ??? tip "Pista"
            La clave de una línea es `linea_id`, así que la condición es `s.linea_id = b.linea_id`. Después de cargar el lote, *silver* debe tener 172.198 líneas.

    1. ¿Por qué se guarda la fila rechazada como JSON, en lugar de guardar solo su identificador?

5. Publica en *gold* solo si las cuentas cuadran.

    1. Crea la tabla y escribe el informe en una rama. Quien consulte la tabla todavía no lo verá:

        ```python
        spark.sql(f"""
            CREATE TABLE {GOLD}.ventas_departamento (
                departamento STRING, ingresos DECIMAL(20,2)
            ) USING iceberg
        """)

        def escribir():
            spark.sql(f"ALTER TABLE {GOLD}.ventas_departamento CREATE OR REPLACE BRANCH auditoria")
            (spark.table(f"{SILVER}.lineas")
                .groupBy("departamento").agg(F.sum("importe").alias("ingresos"))
                .writeTo(f"{GOLD}.ventas_departamento.branch_auditoria").overwrite(F.lit(True)))
        ```

    1. Escribe la auditoría. Ningún importe puede desaparecer sin explicación: lo que llegó en el lote debe ser igual a lo que se va a publicar más lo que está en cuarentena.

        ```python
        def auditar(lote):
            recibido = ...
            apartado = (spark.table(f"{SILVER}.cuarentena").where(F.col("_lote") == lote)
                .agg(F.sum(F.get_json_object("registro", "$.importe").cast("decimal(10,2)")))
                .first()[0] or 0)
            publicado = ...
            print(f"recibido {recibido} = publicado {publicado} + apartado {apartado}")
            return recibido == publicado + apartado
        ```

        ??? tip "Pista"
            ```python
            recibido = (spark.table(f"{BRONZE}.lineas").where(F.col("_lote") == lote)
                .agg(F.sum(F.col("order_item_subtotal").cast("decimal(10,2)"))).first()[0])

            publicado = (spark.table(f"{GOLD}.ventas_departamento.branch_auditoria")
                .agg(F.sum("ingresos")).first()[0])
            ```

    1. Une los dos pasos y publica el primer lote:

        ```python
        def publicar(lote):
            escribir()
            if auditar(lote):
                spark.sql(f"CALL lago.system.fast_forward('{GOLD}.ventas_departamento', 'main', 'auditoria')")
                print("Publicado")
            else:
                print("No se publica: revisa la rama auditoria")

        publicar("2014-07-25")
        ```

    1. Compara `ventas_departamento` con `referencia.parquet` en los dos sentidos, como en la sesión 9. Este es el último motor con el que la comprobamos:

        ```python
        ventas = spark.table(f"{GOLD}.ventas_departamento")
        referencia = spark.read.parquet(f"{PROYECTO}/referencia.parquet")
        print(ventas.exceptAll(referencia).count(), referencia.exceptAll(ventas).count())
        ```

6. Recibe el segundo lote.

    1. Registra cuatro ventas en la tienda, desde un terminal de tu equipo:

        ```bash
        docker compose exec mysql-retail mysql -u iabd -piabd retail_db -e "INSERT INTO order_items VALUES (172199, 2, 1073, 1, 199.99, 199.99), (172200, 2, 9999, 1, 100, 100), (172201, 2, 1073, -1, -199.99, 199.99), (172202, 4, 502, 2, 50, 50)"
        ```

    1. Antes de cargarlas, anota cuáles crees que llegarán al informe, cuáles no y por qué motivo.

    1. Procesa el lote y comprueba tu predicción en la tabla de cuarentena. ¿Ha subido el informe lo que esperabas?

        ```python
        cargar_bronze("2014-07-26")
        cargar_silver("2014-07-26")
        publicar("2014-07-26")

        spark.table(f"{SILVER}.cuarentena").show(truncate=False)
        ```

    1. Ejecuta de nuevo las tres funciones con el mismo lote. ¿Qué tablas han cambiado?

    1. Una de las filas apartadas tiene la cantidad negativa. ¿Es un error o una devolución? ¿Quién debería decidirlo?

7. Provoca un fallo en la auditoría.

    1. Borra una línea de *silver* para simular un error en el *pipeline* y vuelve a publicar:

        ```python
        spark.sql(f"DELETE FROM {SILVER}.lineas WHERE linea_id = 1")
        publicar("2014-07-26")
        ```

    1. Suma los ingresos en la tabla y en la rama:

        ```python
        for tabla in ["ventas_departamento", "ventas_departamento.branch_auditoria"]:
            print(tabla, spark.table(f"{GOLD}.{tabla}").agg(F.sum("ingresos")).first()[0])
        ```

        ¿Qué ha visto dirección mientras tanto?

    1. Repáralo sin volver a leer *MySQL*. ¿Qué capa te lo permite?

        ??? tip "Pista"
            *Bronze* conserva el lote completo. Basta con repetir dos de las tres funciones.

    1. Cuando termines, borra las ventas de prueba:

        ```bash
        docker compose exec mysql-retail mysql -u iabd -piabd retail_db -e "DELETE FROM order_items WHERE order_item_id > 172198"
        ```

8. Cierra la ficha del origen en una celda *Markdown*:
    - Compara lo que ocurre con la venta del producto 9999 en la sesión 6, en la 7 y en esta. ¿Cuál de las tres respuestas elegirías para la tienda? ¿Y para la contabilidad de un banco?
    - Quién revisa la cuarentena, cada cuánto tiempo y qué hace con las filas.
    - Dibuja el recorrido completo de una venta, desde *MySQL* hasta el informe, con la herramienta que interviene en cada paso. ¿Cuáles quitarías si no hubiera nadie más para mantenerlo?

!!! abstract "Para ir más allá"
    - Añade una regla que rechace las líneas de pedidos que no existen en `proyecto_silver.pedidos`. ¿Afecta a los lotes ya cargados?
    - Escribe un DAG de *Airflow* con las tres funciones, que reciba la fecha del lote como parámetro. ¿Qué tarea debería fallar cuando la auditoría no cuadra?
    - Recibe las ventas en cuanto ocurren y termina con un gráfico. Está en el extra [Ventas en tiempo real con Kafka](../extras/kafka.md).

!!! example "¿Y con IA? (opcional, 15-20 min)"
    Encarga a un agente un *pipeline* por capas y revísalo con el contrato que has escrito. Está en la cápsula [Un agente que construye el pipeline](../ia/sesion-10.md).

## En tu aula

!!! tip "Traslado al aula"
    - RA y CE: RABDA.3 (CEBDA.3a y CEBDA.3b) y RABDA.5 (CEBDA.5b).
    - Secuenciación: con el alumnado, la sesión completa ocupa unas 6 h. El contrato del punto 1 merece tiempo propio, sin ordenador. Si hay que recortar, la publicación con ramas puede quedar como demostración.
    - Actividades para el alumnado: las de [Medallion con Spark](https://aitor-medrano.github.io/iabd/spark/medallion.html#actividades). También funciona que cada grupo prepare un lote con errores para otro, y que el que lo recibe tenga que explicar qué se ha apartado y por qué.

    Errores típicos:

    - Limpiar los datos en *bronze* y quedarse sin la copia de lo que llegó.
    - Usar `current_date()` como fecha del lote. Al repetir la carga al día siguiente, se crea otro lote.
    - Validar con un `JOIN` normal, que elimina justo las filas que se querían detectar.
    - Enviar filas a la cuarentena y no comprobar cuántas hay ni cuánto suman.
    - Leer *bronze* desde *gold* porque es más cómodo, y saltarse las reglas de *silver*.

    Para cerrar la semana 5, elige una de las actividades de estas dos sesiones, adáptala a tu módulo y anota qué RA y CE evaluarías con ella.
