---
title: "Ventas en tiempo real con Kafka"
description: "Las ventas llegan como eventos a Kafka, Spark las guarda en bronze y el recorrido termina en un gráfico sobre gold"
---

# Ventas en tiempo real con Kafka

Durante el curso siempre hemos pedido los datos a la tienda cuando nos hacían falta. En esta sesión es la tienda la que avisa: cada venta se publica en *Kafka* en cuanto ocurre. *Spark* recoge los mensajes y los guarda en *bronze*, los pasamos por las reglas de la sesión 10 y terminamos con un gráfico sobre *gold*.

Es un contenido extra, de unas 2 h y 30 min: ninguna sesión depende de él.

<figure markdown="span">
  ![Un productor envía las ventas a un topic de Kafka. Spark las guarda en bronze, las separa en silver y cuarentena, las resume en gold y de ahí sale el gráfico](../images/extra-kafka.svg)
  <figcaption>Cambia la forma de recibir los datos. El resto del recorrido es el de la sesión 10.</figcaption>
</figure>

## Objetivos

Al terminar la sesión, serás capaz de:

- Explicar qué aporta *Kafka* entre quien genera los datos y quien los consume.
- Guardar en *bronze* los mensajes de un *topic*, sin leer dos veces el mismo.
- Distinguir una carga que termina de una consulta que se queda escuchando.
- Detectar los mensajes repetidos y evitar que cuenten dos veces.
- Representar una tabla de *gold* en un gráfico que ayude a decidir.

## Plan de la sesión

| Tiempo | Qué hacemos |
| --- | --- |
| 25 min | *Kafka*: eventos, *topics*, particiones y claves |
| 30 min | Producir desde *Python* y leer desde *Spark* |
| 95 min | Actividad |

## Antes de empezar

Detén la receta anterior y arranca `streaming`, que incluye *Spark*, *Polaris*, *MinIO*, *MySQL* y *Kafka*. Añadimos también *Kafka UI*, para ver los mensajes desde el navegador:

```bash
docker compose --profile spark down
docker compose --profile streaming --profile kafka-ui up -d
```

!!! warning "Memoria"
    Entre las dos pueden llegar a ocupar 7 GB. Si tu equipo va justo, cierra antes otras aplicaciones y quita `--profile kafka-ui`: solo se usa en el paso 1.

Trabajamos en el *JupyterLab* de *Spark*, en <http://localhost:8889>, y *Kafka UI* está en <http://localhost:8085>.

Para la actividad necesitas haber terminado la de la [sesión 10](../sesiones/sesion-10.md#actividad-de-la-sesion), porque usamos sus tablas de *bronze*, *silver* y *gold*.

## Orden de lectura

Igual que en las sesiones, la columna "En la sesión" indica los apartados que se van a leer, y la columna "Para profundizar", los que conviene leer después.

Las lecturas están en tres páginas de los apuntes: [Apache Kafka](https://aitor-medrano.github.io/iabd/dataflow/kafka.html), [Kafka: integración y captura de cambios](https://aitor-medrano.github.io/iabd/dataflow/kafka-integracion.html) y [Spark Streaming](https://aitor-medrano.github.io/iabd/spark/streaming.html). Cada fila de la tabla es uno de los bloques del [plan de la sesión](#plan-de-la-sesion):

| Bloque | En la sesión | Para profundizar |
| --- | --- | --- |
| *Kafka*: eventos, *topics*, particiones y claves (25 min) | Apache Kafka: [introducción](https://aitor-medrano.github.io/iabd/dataflow/kafka.html#introduccion), completa<br>[Elementos](https://aitor-medrano.github.io/iabd/dataflow/kafka.html#elementos): [*topic* y particiones](https://aitor-medrano.github.io/iabd/dataflow/kafka.html#topic-y-particiones), [clave de mensaje](https://aitor-medrano.github.io/iabd/dataflow/kafka.html#clave-de-mensaje), [grupo de consumidores](https://aitor-medrano.github.io/iabd/dataflow/kafka.html#grupo-de-consumidores) y [*offsets* de consumidor](https://aitor-medrano.github.io/iabd/dataflow/kafka.html#offsets-de-consumidor) | [Caso 0: hola Kafka](https://aitor-medrano.github.io/iabd/dataflow/kafka.html#caso-0-hola-kafka) y [factor de replicación](https://aitor-medrano.github.io/iabd/dataflow/kafka.html#factor-de-replicacion) |
| Producir desde *Python* y leer desde *Spark* (30 min) | Apache Kafka: [caso 1, Kafka y Python](https://aitor-medrano.github.io/iabd/dataflow/kafka.html#caso-1-kafka-y-python): [produciendo mensajes](https://aitor-medrano.github.io/iabd/dataflow/kafka.html#produciendo-mensajes_1) y [mensajes con clave](https://aitor-medrano.github.io/iabd/dataflow/kafka.html#mensajes-con-clave)<br>Kafka: integración: [¿lotes o *streaming*?](https://aitor-medrano.github.io/iabd/dataflow/kafka-integracion.html#lotes-o-streaming)<br>Spark Streaming: [Structured Streaming](https://aitor-medrano.github.io/iabd/spark/streaming.html#structured-streaming), [*triggers*](https://aitor-medrano.github.io/iabd/spark/streaming.html#triggers) y [tolerancia a fallos](https://aitor-medrano.github.io/iabd/spark/streaming.html#tolerancia-a-fallos) | [Modos de salida](https://aitor-medrano.github.io/iabd/spark/streaming.html#modos-de-salida), [un generador de pedidos](https://aitor-medrano.github.io/iabd/dataflow/kafka.html#un-generador-de-pedidos), [de Kafka al lago con dlt](https://aitor-medrano.github.io/iabd/dataflow/kafka-integracion.html#de-kafka-al-lago-con-dlt) y [captura de cambios (CDC)](https://aitor-medrano.github.io/iabd/dataflow/kafka-integracion.html#captura-de-cambios-cdc) |

Los elementos más importantes vienen resumidos en las [diapositivas](../slides/slides-kafka.pdf). Conviene leerlas después de la sesión para repasar los conceptos.

<iframe src="../slides/slides-kafka.pdf#navpanes=0&view=FitH"
        title="Diapositivas de Ventas en tiempo real con Kafka" loading="lazy"
        style="width: 100%; aspect-ratio: 16 / 10; border: 0;"></iframe>

## Leer un topic desde Spark

Para la actividad nos quedamos con dos piezas de *Structured Streaming*:

- El *trigger*. Con `availableNow=True`, la consulta procesa los mensajes pendientes y termina, así que *Airflow* podría lanzarla como cualquier otra tarea. Con `processingTime="10 seconds"`, se queda escuchando hasta que la detenemos.
- El *checkpoint*, la carpeta donde *Spark* apunta hasta qué *offset* ha leído de cada partición. La siguiente ejecución continúa desde ahí.

Al leer de *Kafka*, *Spark* devuelve siempre las mismas columnas. Las que más usaremos son `key`, `value`, `partition`, `offset` y `timestamp`. La clave y el valor llegan en binario, y hay que convertirlos a texto.

## Ideas clave

1. Quien produce un mensaje no sabe quién lo va a leer. Se puede añadir otro consumidor sin tocar la tienda.
2. Leer un mensaje no lo borra. Cada consumidor lleva la cuenta de por dónde va.
3. El orden solo se garantiza dentro de una partición. Los mensajes con la misma clave van siempre a la misma.
4. Un mensaje puede llegar repetido, y quien lo recibe tiene que estar preparado.
5. Recibir los datos como eventos no obliga a procesarlos al instante. La frecuencia depende de quién espera el resultado.
6. Un gráfico responde a una pregunta. Si no la tienes, te sobra el gráfico.

## Actividad de la sesión

La tienda quiere saber cómo va el día sin esperar al informe de mañana. Es 27 de julio de 2014: recibiremos las ventas de la mañana, prepararemos un gráfico y lo actualizaremos con las de la tarde.

Si un paso te lleva más de cinco minutos, abre su pista. Lo importante es entender el resultado, no escribir todo el código.

Crea el cuaderno `/workspace/notebooks/extra-kafka.ipynb`. La primera celda prepara el *topic* y permite repetir la actividad desde el principio:

```python
import json, os, random, shutil, time
import matplotlib.pyplot as plt
from confluent_kafka import Producer
from confluent_kafka.admin import AdminClient, NewTopic
from pyspark.sql import SparkSession
from pyspark.sql import functions as F

spark = SparkSession.builder.appName("extra-kafka").getOrCreate()

KAFKA = os.environ["KAFKA_BOOTSTRAP"]    # kafka:9092
LOTE = "2014-07-27"
CHECKPOINT = "/workspace/notebooks/proyecto/checkpoint_ventas"
BRONZE, SILVER, GOLD = ("lago.proyecto_bronze", "lago.proyecto_silver", "lago.proyecto_gold")

# El topic, con tres particiones
admin = AdminClient({"bootstrap.servers": KAFKA})
if "ventas" in admin.list_topics().topics:
    admin.delete_topics(["ventas"])["ventas"].result()
    time.sleep(3)
admin.create_topics([NewTopic("ventas", num_partitions=3)])["ventas"].result()

# Lo que dejó una ejecución anterior
shutil.rmtree(CHECKPOINT, ignore_errors=True)
for tabla in [f"{BRONZE}.ventas_kafka", f"{SILVER}.ventas_kafka", f"{GOLD}.ventas_hoy"]:
    spark.sql(f"DROP TABLE IF EXISTS {tabla} PURGE")
spark.sql(f"DELETE FROM {SILVER}.cuarentena WHERE _lote = '{LOTE}'")
```

1. Publica las ventas de la mañana.

    1. Simulamos la tienda con las ventas del 24 de julio, el último día con datos, a las que asignamos una hora al azar. Ejecuta la celda:

        ```python
        filas = spark.sql(f"""
            SELECT i.order_item_order_id AS pedido, i.order_item_product_id AS producto,
                   i.order_item_quantity AS cantidad,
                   CAST(i.order_item_product_price AS DOUBLE) AS precio,
                   CAST(i.order_item_subtotal AS DOUBLE) AS importe
            FROM {BRONZE}.order_items i
            JOIN {SILVER}.pedidos o ON o.pedido_id = i.order_item_order_id
            WHERE o.fecha = '2014-07-24'
            ORDER BY i.order_item_id
        """).collect()

        random.seed(27)
        hora = {pedido: f"{LOTE}T{random.randint(9, 20):02}:{random.randint(0, 59):02}:00"
                for pedido in sorted({f.pedido for f in filas})}
        VENTAS = sorted(
            [{"linea_id": 200_000 + n, "pedido_id": f.pedido + 10_000, "producto_id": f.producto,
              "cantidad": f.cantidad, "precio": f.precio, "importe": f.importe,
              "momento": hora[f.pedido]} for n, f in enumerate(filas, 1)],
            key=lambda venta: venta["momento"])
        MANANA = [v for v in VENTAS if v["momento"] < f"{LOTE}T15"]
        TARDE = [v for v in VENTAS if v["momento"] >= f"{LOTE}T15"]

        VENTAS[0]
        ```

    1. Completa el productor. La clave debe conseguir que las líneas de un mismo pedido lleguen en orden:

        ```python
        def enviar(ventas):
            productor = Producer({"bootstrap.servers": KAFKA})
            for venta in ventas:
                productor.produce("ventas", key=..., value=json.dumps(venta))
            productor.flush()
            print(len(ventas), "mensajes enviados")

        enviar(MANANA)
        ```

        ??? tip "Pista"
            La clave es el pedido, y se envía como texto: `key=str(venta["pedido_id"])`.

    1. Abre el *topic* `ventas` en *Kafka UI* y mira la pestaña *Messages*. ¿En cuántas particiones se han repartido? Busca un pedido con varias líneas: ¿están todas en la misma?

2. Guarda los mensajes en *bronze*.

    1. Crea la tabla. Guardamos el mensaje tal como llega y su posición en *Kafka*:

        ```python
        spark.sql(f"""
            CREATE TABLE {BRONZE}.ventas_kafka (
                clave STRING, valor STRING, particion INT, posicion BIGINT, recibido TIMESTAMP
            ) USING iceberg
        """)
        ```

    1. Esta función lee el *topic* y prepara las columnas de la tabla. Ejecútala:

        ```python
        def leer_topic():
            return (spark.readStream.format("kafka")
                .option("kafka.bootstrap.servers", KAFKA)
                .option("subscribe", "ventas")
                .option("startingOffsets", "earliest")
                .load()
                .select(F.col("key").cast("string").alias("clave"),
                        F.col("value").cast("string").alias("valor"),
                        F.col("partition").alias("particion"),
                        F.col("offset").alias("posicion"),
                        F.col("timestamp").alias("recibido")))
        ```

    1. Completa la carga para que procese los mensajes pendientes y termine:

        ```python
        def cargar_bronze():
            (leer_topic().writeStream.format("iceberg").outputMode("append")
                .option("checkpointLocation", ...)
                .trigger(...)
                .toTable(f"{BRONZE}.ventas_kafka")
                .awaitTermination())
            print(spark.table(f"{BRONZE}.ventas_kafka").count(), "mensajes en bronze")

        cargar_bronze()
        ```

        ??? tip "Pista"
            La carpeta está en la constante `CHECKPOINT`, y el *trigger* que procesa lo pendiente y acaba es `availableNow=True`.

    1. Ejecuta `cargar_bronze()` otra vez. ¿Cuántos mensajes hay ahora? ¿Cómo sabe *Spark* cuáles había leído ya?

    1. ¿Por qué guardamos el JSON completo en *bronze*, en lugar de separar ya sus columnas?

3. Pasa las ventas a *silver*.

    1. Ejecuta el código. Las reglas son las de la [sesión 10](../sesiones/sesion-10.md#actividad-de-la-sesion):

        ```python
        ESQUEMA = """linea_id INT, pedido_id INT, producto_id INT, cantidad INT,
                     precio DECIMAL(10,2), importe DECIMAL(10,2), momento TIMESTAMP"""
        DATOS = ["linea_id", "pedido_id", "producto_id", "cantidad", "precio", "importe"]

        def leer_eventos():
            return (spark.table(f"{BRONZE}.ventas_kafka")
                .select(F.from_json("valor", ESQUEMA).alias("venta"))
                .select("venta.*"))

        def validar():
            productos = spark.sql(f"""
                SELECT p.product_id AS producto_id, true AS _producto,
                       d.department_name AS departamento
                FROM {BRONZE}.products p
                LEFT JOIN {BRONZE}.categories c ON c.category_id = p.product_category_id
                LEFT JOIN {BRONZE}.departments d ON d.department_id = c.category_department_id
            """)
            return (leer_eventos().join(productos, "producto_id", "left")
                .withColumn("_lote", F.lit(LOTE).cast("date"))
                .withColumn("_motivo",
                    F.when(F.col("_producto").isNull(), "producto inexistente")
                     .when(F.col("departamento").isNull(), "producto sin departamento")
                     .when(F.col("cantidad") <= 0, "cantidad no positiva")
                     .when(F.abs(F.col("importe") - F.col("cantidad") * F.col("precio")) > 0.01,
                           "importe incoherente")))

        def cargar_silver():
            revisadas = validar()
            (revisadas.where("_motivo IS NOT NULL")
                .select("linea_id", F.to_json(F.struct(*DATOS)).alias("registro"),
                        "_motivo", "_lote")
                .writeTo(f"{SILVER}.cuarentena").overwritePartitions())
            (revisadas.where("_motivo IS NULL")
                .select(*DATOS, "momento", "departamento")
                .writeTo(f"{SILVER}.ventas_kafka").using("iceberg").createOrReplace())

        cargar_silver()
        spark.table(f"{SILVER}.ventas_kafka").show(5)
        ```

    1. Compáralo con tu cuaderno de la sesión 10. ¿Qué ha cambiado y qué sigue igual?

4. Publica el resumen del día en *gold*.

    1. Completa la agrupación, por hora y departamento. Como en la sesión 10, solo se publica si lo recibido es igual a lo publicado más lo apartado:

        ```python
        def publicar():
            resumen = (spark.table(f"{SILVER}.ventas_kafka")
                .groupBy(..., "departamento")
                .agg(... .alias("ingresos")))

            recibido = leer_eventos().agg(F.sum("importe")).first()[0]
            apartado = (spark.table(f"{SILVER}.cuarentena").where(F.col("_lote") == LOTE)
                .agg(F.sum(F.get_json_object("registro", "$.importe").cast("decimal(10,2)")))
                .first()[0] or 0)
            publicado = resumen.agg(F.sum("ingresos")).first()[0]
            print(f"recibido {recibido} = publicado {publicado} + apartado {apartado}")

            if recibido == publicado + apartado:
                resumen.writeTo(f"{GOLD}.ventas_hoy").using("iceberg").createOrReplace()
                print("Publicado")
            else:
                print("No se publica")

        publicar()
        ```

        ??? tip "Pista"
            ```python
            .groupBy(F.hour("momento").alias("hora"), "departamento")
            .agg(F.sum("importe").alias("ingresos"))
            ```

5. Dibuja el gráfico.

    1. Dirección hace dos preguntas: a qué hora se vende más y si hoy es un buen día. Para la segunda comparamos cada departamento con un día medio, que sale de dividir `ventas_departamento` entre los 365 días que hay en los datos. Completa las dos barras del gráfico de la izquierda:

        ```python
        def dibujar():
            por_hora = (spark.table(f"{GOLD}.ventas_hoy")
                .groupBy("hora").agg(F.sum("ingresos").cast("double").alias("ingresos"))
                .orderBy("hora").toPandas())
            comparacion = spark.sql(f"""
                SELECT m.departamento,
                       CAST(m.ingresos / 365 AS DOUBLE) AS `Día medio`,
                       CAST(COALESCE(h.ingresos, 0) AS DOUBLE) AS `Hoy`
                FROM {GOLD}.ventas_departamento m
                LEFT JOIN (SELECT departamento, sum(ingresos) AS ingresos
                           FROM {GOLD}.ventas_hoy GROUP BY departamento) h
                  ON h.departamento = m.departamento
                ORDER BY m.ingresos
            """).toPandas()

            fig, (izquierda, derecha) = plt.subplots(1, 2, figsize=(13, 4.5))
            izquierda.bar(..., ..., color="#466a85")
            izquierda.set(title="Ingresos por hora", xlabel="Hora", ylabel="Ingresos")
            comparacion.plot.barh(x="departamento", ax=derecha, color=["#c9d5de", "#b5532f"])
            derecha.set(title="Hoy frente a un día medio", xlabel="Ingresos", ylabel="")
            fig.tight_layout()
            plt.show()

        dibujar()
        ```

        ??? tip "Pista"
            Las horas y los importes son dos columnas de `por_hora`: `por_hora["hora"]` y `por_hora["ingresos"]`.

    1. Según el gráfico, todos los departamentos están por debajo de un día medio. ¿Está siendo un mal día? ¿Qué le añadirías para que nadie se confunda?

6. Recibe las ventas de la tarde.

    1. Esta vez la conexión ha fallado y la tienda ha reenviado tres mensajes de la mañana. Además, hay una venta del producto 9999. Antes de seguir, anota qué crees que ocurrirá con cada uno:

        ```python
        erronea = dict(TARDE[-1], linea_id=299_999, producto_id=9999,
                       cantidad=1, precio=100.0, importe=100.0)
        enviar(TARDE + MANANA[:3] + [erronea])
        ```

    1. Procesa los mensajes nuevos. ¿Ha avisado la auditoría de algo?

        ```python
        cargar_bronze()
        cargar_silver()
        publicar()
        ```

    1. Las cuentas cuadran, pero comprueba cuántas líneas hay en *silver* y cuántas son distintas:

        ```python
        spark.sql(f"""
            SELECT count(*) AS lineas, count(DISTINCT linea_id) AS distintas
            FROM {SILVER}.ventas_kafka
        """).show()
        ```

        ¿Por qué no lo ha detectado la auditoría?

    1. Corrige `leer_eventos()` para que cada línea cuente una sola vez, y repite `cargar_silver()` y `publicar()`. Deben quedar 495 líneas y 97.076,34 publicados. ¿Por qué no hace falta tocar *bronze*?

        ??? tip "Pista"
            Añade `.dropDuplicates(["linea_id"])` después de `.select("venta.*")`.

    1. Vuelve a dibujar el gráfico. ¿Qué responderías ahora a las dos preguntas de dirección?

7. Deja la consulta escuchando.

    1. Hasta ahora `cargar_bronze()` procesaba lo pendiente y terminaba. Esta consulta hace lo mismo cada 10 segundos, y no termina. Fíjate en que la celda acaba enseguida, porque la consulta sigue por su cuenta:

        ```python
        consulta = (leer_topic().writeStream.format("iceberg").outputMode("append")
            .option("checkpointLocation", CHECKPOINT)
            .trigger(processingTime="10 seconds")
            .toTable(f"{BRONZE}.ventas_kafka"))

        consulta.isActive
        ```

    1. Envía las últimas ventas del día, de diez en diez, y mira cómo crece *bronze* sin que llames a ninguna función:

        ```python
        NOCHE = [dict(venta, linea_id=venta["linea_id"] + 50_000,
                      pedido_id=venta["pedido_id"] + 50_000,
                      momento=f"{LOTE}T21:{n:02}:00")
                 for n, venta in enumerate(TARDE[:30])]

        for i in range(0, 30, 10):
            enviar(NOCHE[i:i + 10])
            time.sleep(15)
            print(spark.table(f"{BRONZE}.ventas_kafka").count(), "mensajes en bronze")
        ```

    1. Detenla, actualiza *silver* y *gold*, y dibuja el gráfico por última vez. Deben salir 103.855,64 publicados y una barra más, la de las 21 h:

        ```python
        consulta.stop()
        cargar_silver()
        publicar()
        dibujar()
        ```

    1. *Bronze* se actualizaba solo, pero el gráfico no. ¿Qué tendría que pasar para que el gráfico también estuviera al día? ¿Merece la pena?

8. Anota en una celda *Markdown*:
    - Cada cuánto tiempo lanzarías el proceso para este gráfico, y quién lo está esperando. ¿Lo dejarías funcionando sin parar?
    - Qué cambiaría en la tienda si mañana el almacén también necesitara las ventas.
    - Cuándo elegirías esta forma de recibir los datos, y cuándo la carga diaria de la [sesión 7](../sesiones/sesion-07.md).

Cuando termines, detén los contenedores:

```bash
docker compose --profile streaming --profile kafka-ui down
```

!!! abstract "Para ir más allá"
    - Añade un segundo consumidor: el almacén. Con `confluent-kafka` y su propio `group.id`, cuenta las unidades vendidas de cada producto. ¿Afecta a lo que lee *Spark*?
    - Añade al gráfico de la derecha una línea con lo que se suele vender hasta esa hora. ¿Tienes los datos necesarios?

## En tu aula

!!! tip "Traslado al aula"
    - RA y CE: RABDA.1 (CEBDA.1b y CEBDA.1e) y RASBD.2 (CESBD.2c).
    - Secuenciación: antes de conectar *Kafka* con *Spark*, dedica una sesión a *Kafka* solo, con un productor y dos consumidores en terminales distintos. Ver llegar los mensajes ayuda más que cualquier diagrama.
    - Actividades para el alumnado: las de [Apache Kafka](https://aitor-medrano.github.io/iabd/dataflow/kafka.html#actividades). La de esta página también funciona en grupos: uno hace de tienda y envía mensajes repetidos o erróneos, y otro tiene que descubrirlos.

    Errores típicos:

    - Conectarse a `localhost:9092` desde el cuaderno. Dentro del *stack*, la dirección es `kafka:9092`.
    - Enviar los mensajes sin clave y esperar que lleguen en orden.
    - Borrar la carpeta del *checkpoint* para arreglar un error. La siguiente ejecución vuelve a leer el *topic* entero.
    - Olvidar `flush()` y perder los últimos mensajes.
    - Dar por buenas las cifras porque la auditoría cuadra, cuando los repetidos suman en los dos lados.
    - Comparar un día sin terminar con días completos.
