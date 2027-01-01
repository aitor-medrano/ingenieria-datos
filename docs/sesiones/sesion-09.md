---
title: "Sesión 9. Spark: DataFrames, SQL y catálogo"
description: "Cuándo hace falta un motor distribuido, cómo reparte el trabajo Spark y cómo trabaja sobre las mismas tablas Iceberg"
---

# Sesión 9. Spark: DataFrames, SQL y catálogo

Hasta ahora ha bastado con *DuckDB*, porque los datos caben en una sola máquina. En esta sesión calculamos el mismo informe con *Spark*, que reparte el trabajo entre varias, sobre las tablas que dejamos en el *lakehouse* en la sesión 8. Así podremos comparar los dos motores y decidir cuándo compensa cada uno.

## Objetivos

Al terminar la sesión, serás capaz de:

- Justificar cuándo hace falta *Spark* y cuándo no.
- Consultar y escribir tablas *Iceberg* con *Spark SQL* y con la API de *DataFrames*.
- Distinguir transformaciones y acciones, y localizar un *shuffle* en el plan de ejecución.
- Leer una tabla relacional en paralelo.

## Dónde estamos

<figure markdown="1">
  <picture>
    <source media="(max-width: 600px)" srcset="../images/09ciclo-dato-movil.svg">
    <img src="../images/09ciclo-dato.svg" alt="Ciclo del dato del curso, con la parte de esta sesión resaltada: Procesamiento con Spark">
  </picture>
  <figcaption>En color, lo que trabajamos hoy. En tono suave, lo que ya hemos visto. En gris, lo que veremos más adelante.</figcaption>
</figure>

## Plan de la sesión

Igual que en las sesiones anteriores, hay un bloque de teoría, una actividad y un bloque de traslado al aula. La actividad continúa el proyecto del curso, ahora con *Spark* en lugar de *DuckDB*.

La sesión está planificada para 3h de duración, con tiempo para la lectura y la propuesta de actividad. Los bloques suman 2 h y 45 min, y el resto queda de margen.

| Tiempo | Qué hacemos |
| --- | --- |
| 35 min | Qué es *Spark*: arquitectura, ejecución perezosa, *jobs*, *stages* y *tasks* |
| 35 min | *DataFrames* y *Spark SQL* |
| 30 min | Conectar con *MySQL* y con el catálogo |
| 65 min | Actividad |

La cápsula [¿Y con IA?](../ia/sesion-09.md) es opcional y no cuenta en las 3 h.

## Antes de empezar

Detén la receta de la sesión anterior y arranca `spark`, que incluye *Spark*, *Polaris*, *MinIO*, *MySQL* y *MongoDB*. La primera vez tarda bastante más, porque hay que construir la imagen, así que conviene hacerlo antes de la sesión:

```bash
docker compose --profile lab --profile polaris down
docker compose --profile spark up -d --build
```

No añadas `-v` al detener la receta: borrarías las tablas del *lakehouse*.

*Spark* tiene su propio *JupyterLab*, en <http://localhost:8889>, distinto del de `lab`. Los dos comparten la carpeta `/workspace`. Mientras haya una sesión abierta, la *Spark UI* está en <http://localhost:4040>.

Para la actividad necesitas las tablas de `proyecto_bronze` y `proyecto_silver`, de la [sesión 8](sesion-08.md#actividad-de-la-sesion), y `referencia.parquet`.

## Orden de lectura

Igual que en las sesiones anteriores, la columna "En la sesión" indica los apartados que se van a leer y comentar, y la columna "Para profundizar", los que conviene leer después.

Comenzaremos con el problema que resuelve *Spark* y con la comparación entre sus tiempos y los de *DuckDB*. A continuación, veremos cómo divide el trabajo y cómo se observa en la *Spark UI*. Finalmente, repasaremos las operaciones más habituales con *DataFrames*, leeremos *MySQL* en paralelo y abriremos las tablas del catálogo.

Las lecturas de la sesión están en cuatro páginas de los apuntes: [Fundamentos de Apache Spark](https://aitor-medrano.github.io/iabd/spark/spark.html), [Spark DataFrames y Spark SQL](https://aitor-medrano.github.io/iabd/spark/dataframeAPI.html), [Uso avanzado de Spark DataFrames](https://aitor-medrano.github.io/iabd/spark/agregaciones.html) y [Fuentes, destinos y catálogo](https://aitor-medrano.github.io/iabd/spark/catalog.html). Cada fila de la tabla es uno de los bloques del [plan de la sesión](#plan-de-la-sesion), con la página y los apartados que le corresponden:

| Bloque | En la sesión | Para profundizar |
| --- | --- | --- |
| Qué es *Spark*: arquitectura, ejecución perezosa, *jobs*, *stages* y *tasks* (35 min) | Fundamentos de Apache Spark: [por qué y cuándo usar Spark](https://aitor-medrano.github.io/iabd/spark/spark.html#por-que-y-cuando-usar-spark)<br>[Caso 1: la misma consulta en DuckDB y en Spark](https://aitor-medrano.github.io/iabd/spark/spark.html#caso-1-la-misma-consulta-en-duckdb-y-en-spark), completo<br>[Arquitectura](https://aitor-medrano.github.io/iabd/spark/spark.html#arquitectura): [aplicaciones Spark](https://aitor-medrano.github.io/iabd/spark/spark.html#aplicaciones-spark), [ejecución perezosa](https://aitor-medrano.github.io/iabd/spark/spark.html#ejecucion-perezosa) y [*job*, *stage* y *task*](https://aitor-medrano.github.io/iabd/spark/spark.html#job-stage-y-task)<br>[Caso 2: *jobs*, *stages* y *tasks* en la Spark UI](https://aitor-medrano.github.io/iabd/spark/spark.html#caso-2-jobs-stages-y-tasks-en-la-spark-ui): [las transformaciones no ejecutan nada](https://aitor-medrano.github.io/iabd/spark/spark.html#las-transformaciones-no-ejecutan-nada) y [la acción lanza los *jobs*](https://aitor-medrano.github.io/iabd/spark/spark.html#la-accion-lanza-los-jobs) | [Leer no siempre es perezoso](https://aitor-medrano.github.io/iabd/spark/spark.html#leer-no-siempre-es-perezoso) y [caso 3: un clúster *standalone*](https://aitor-medrano.github.io/iabd/spark/spark.html#caso-3-un-cluster-standalone) |
| *DataFrames* y *Spark SQL* (35 min) | Spark DataFrames y Spark SQL: [DataFrame API](https://aitor-medrano.github.io/iabd/spark/dataframeAPI.html#dataframe-api), con [proyectando](https://aitor-medrano.github.io/iabd/spark/dataframeAPI.html#proyectando), [trabajando con columnas](https://aitor-medrano.github.io/iabd/spark/dataframeAPI.html#trabajando-con-columnas) y [filtrando](https://aitor-medrano.github.io/iabd/spark/dataframeAPI.html#filtrando)<br>[Usando SQL](https://aitor-medrano.github.io/iabd/spark/dataframeAPI.html#usando-sql): [vistas temporales](https://aitor-medrano.github.io/iabd/spark/dataframeAPI.html#vistas-temporales)<br>Uso avanzado de Spark DataFrames: [agrupando](https://aitor-medrano.github.io/iabd/spark/agregaciones.html#agrupando) y [*joins* mediante la API](https://aitor-medrano.github.io/iabd/spark/agregaciones.html#mediante-la-api) | [Datos y esquemas](https://aitor-medrano.github.io/iabd/spark/dataframeAPI.html#datos-y-esquemas) y [trabajando con datos sucios](https://aitor-medrano.github.io/iabd/spark/dataframeAPI.html#trabajando-con-datos-sucios) |
| Conectar con *MySQL* y con el catálogo (30 min) | Fuentes, destinos y catálogo: [Spark JDBC](https://aitor-medrano.github.io/iabd/spark/catalog.html#spark-jdbc), con [leyendo datos](https://aitor-medrano.github.io/iabd/spark/catalog.html#leyendo-datos) y [leyendo en paralelo](https://aitor-medrano.github.io/iabd/spark/catalog.html#leyendo-en-paralelo)<br>[Spark SQL Catalog](https://aitor-medrano.github.io/iabd/spark/catalog.html#spark-sql-catalog): [leyendo el lago](https://aitor-medrano.github.io/iabd/spark/catalog.html#leyendo-el-lago) y [escribiendo en el lago](https://aitor-medrano.github.io/iabd/spark/catalog.html#escribiendo-en-el-lago) | [Empujando los filtros](https://aitor-medrano.github.io/iabd/spark/catalog.html#empujando-los-filtros), [Spark MongoDB](https://aitor-medrano.github.io/iabd/spark/catalog.html#spark-mongodb), [viajando en el tiempo](https://aitor-medrano.github.io/iabd/spark/catalog.html#viajando-en-el-tiempo) y [tablas de metadatos](https://aitor-medrano.github.io/iabd/spark/catalog.html#tablas-de-metadatos) |

Los elementos más importantes vienen resumidos en las [diapositivas de la sesión](../slides/slides-09.pdf). Conviene leerlas después de la sesión para repasar los conceptos.

<iframe src="../slides/slides-09.pdf#navpanes=0&view=FitH"
        title="Diapositivas de la sesión 9" loading="lazy"
        style="width: 100%; aspect-ratio: 16 / 10; border: 0;"></iframe>

## Ideas clave

1. *Spark* reparte el trabajo entre varias máquinas. Si los datos caben en una, ese reparto suele costar más de lo que ahorra.
2. El *driver* planifica y los *executors* trabajan. En `local[*]`, todo ocurre en un solo proceso, pero el modelo es el mismo.
3. Las transformaciones no se ejecutan hasta que llega una acción. Antes, *Spark* revisa el plan completo y lo optimiza.
4. Una partición es la unidad de paralelismo: cada *task* procesa una.
5. Un *shuffle* mueve datos entre particiones para agrupar, combinar u ordenar. Es lo más caro y separa los *stages*.
6. *Spark SQL* y la API de *DataFrames* pasan por el mismo optimizador. La elección depende de quién vaya a mantener el código.
7. Las tablas *Iceberg* no pertenecen al motor que las creó. Lo que escribe *DuckDB* lo lee *Spark*, y al revés.

## Actividad de la sesión

La tienda prevé crecer y nos preguntan si deberíamos pasar el proyecto a *Spark*. Antes de contestar, vamos a obtener el informe con él, comprobar que da el mismo resultado y mirar cómo ha repartido el trabajo.

Si un paso te lleva más de cinco minutos, abre su pista. Lo importante es entender el resultado, no escribir todo el código.

Crea el cuaderno `/workspace/notebooks/sesion-09.ipynb` en el *JupyterLab* de *Spark*:

```python
import os
from pyspark.sql import SparkSession
from pyspark.sql import functions as F

PROYECTO = "/workspace/notebooks/proyecto"
spark = SparkSession.builder.appName("sesion-09").getOrCreate()
```

1. Abre las tablas que creaste con *DuckDB*.

    1. Lista las tablas de las tres capas. No has tenido que cargar nada. ¿De dónde ha sacado *Spark* esa información?

        ```python
        for capa in ["proyecto_bronze", "proyecto_silver", "proyecto_gold"]:
            spark.sql(f"SHOW TABLES IN lago.{capa}").show(truncate=False)
        ```

    1. Cuenta las filas de `lago.proyecto_bronze.orders` y las de `lago.proyecto_silver.pedidos`. ¿Con cuál de las dos calcularías los ingresos? ¿Qué obtendrías con la otra?

        ```python
        print("bronze.orders: ", spark.table("lago.proyecto_bronze.orders").count())
        print("silver.pedidos:", spark.table("lago.proyecto_silver.pedidos").count())
        ```

2. Calcula los ingresos por departamento con *Spark SQL*.

    1. Adapta la consulta que publicaste en *gold* en la sesión 8. Cambia muy poco:

        ```python
        informe = spark.sql("""
            SELECT ... AS departamento,
                   sum(CAST(... AS DECIMAL(10,2))) AS ingresos
            FROM lago.proyecto_bronze.order_items i
            ...
        """)
        ```

        ??? tip "Pista"
            ```sql
            SELECT d.department_name AS departamento,
                   sum(CAST(i.order_item_subtotal AS DECIMAL(10,2))) AS ingresos
            FROM lago.proyecto_bronze.order_items i
            JOIN lago.proyecto_silver.pedidos o     ON o.pedido_id = i.order_item_order_id
            JOIN lago.proyecto_bronze.products p    ON p.product_id = i.order_item_product_id
            JOIN lago.proyecto_bronze.categories c  ON c.category_id = p.product_category_id
            JOIN lago.proyecto_bronze.departments d ON d.department_id = c.category_department_id
            GROUP BY d.department_name
            ```

    1. ¿Cuánto ha tardado esa celda? ¿Se ha calculado ya algo? Ejecuta `informe.show()` y vuelve a mirar el tiempo.

    1. Compara el resultado con la referencia, en los dos sentidos. Las dos cuentas deben dar 0. ¿Por qué no basta con una?

        ```python
        referencia = spark.read.parquet(f"{PROYECTO}/referencia.parquet")
        print(informe.exceptAll(referencia).count(),
              referencia.exceptAll(informe).count())
        ```

3. Escribe la misma consulta con la API de *DataFrames*.

    1. Completa las combinaciones que faltan y vuelve a compararla con la referencia:

        ```python
        lineas = spark.table("lago.proyecto_bronze.order_items")
        pedidos = spark.table("lago.proyecto_silver.pedidos")
        productos = spark.table("lago.proyecto_bronze.products")
        categorias = spark.table("lago.proyecto_bronze.categories")
        departamentos = spark.table("lago.proyecto_bronze.departments")

        informe_df = (lineas
            .join(pedidos, F.col("pedido_id") == F.col("order_item_order_id"))
            .join(productos, F.col("product_id") == F.col("order_item_product_id"))
            ...
            .groupBy(F.col("department_name").alias("departamento"))
            .agg(...))
        ```

        ??? tip "Pista"
            ```python
                .join(categorias, F.col("category_id") == F.col("product_category_id"))
                .join(departamentos, F.col("department_id") == F.col("category_department_id"))
                .groupBy(F.col("department_name").alias("departamento"))
                .agg(F.sum(F.col("order_item_subtotal").cast("decimal(10,2)")).alias("ingresos")))
            ```

    1. ¿Cuál de las dos versiones te resulta más clara? ¿Cuál enseñarías primero a tu alumnado?

4. Mira cómo se ha repartido el trabajo.

    1. Muestra el plan y localiza las operaciones `Exchange`, que son los *shuffles*, y las `BroadcastExchange`. ¿Qué parte de tu consulta provoca cada una?

        ```python
        informe_df.explain()
        ```

    1. Abre la *Spark UI* y busca la última ejecución en las pestañas *Jobs* y *Stages*. ¿Cuántos *stages* tiene? ¿Qué *stage* lee más datos?

    1. Vuelve a medir `informe.show()` y compáralo con el tiempo del punto 2. ¿Por qué ha bajado, si la consulta es la misma?

5. Lee las líneas de pedido directamente de *MySQL*.

    1. Haz una lectura normal y otra repartida en cuatro partes:

        ```python
        conexion = {
            "url": f"jdbc:mysql://{os.environ['MYSQL_HOST']}:3306/retail_db",
            "driver": "com.mysql.cj.jdbc.Driver",
            "user": os.environ["MYSQL_USER"],
            "password": os.environ["MYSQL_PASSWORD"],
            "dbtable": "order_items",
        }

        una = spark.read.format("jdbc").options(**conexion).load()
        cuatro = (spark.read.format("jdbc").options(**conexion)
                  .option("partitionColumn", "order_item_id")
                  .option("lowerBound", 1)
                  .option("upperBound", 172198)
                  .option("numPartitions", 4)
                  .load())

        print(una.rdd.getNumPartitions(), cuatro.rdd.getNumPartitions())
        ```

    1. Comprueba cuántas filas tiene cada parte. ¿Qué pasaría si usaras `order_item_product_id` como columna de reparto?

        ```python
        (cuatro.groupBy(F.spark_partition_id().alias("particion"))
               .count().orderBy("particion").show())
        ```

    1. ¿Qué efecto tendría pedir 100 particiones sobre la base de datos de una tienda en horario de apertura?

6. Añade un informe nuevo a *gold*.

    1. Calcula los pedidos y los ingresos de cada mes a partir de `proyecto_silver.pedidos` y las líneas, y guárdalos:

        ```python
        por_mes = (pedidos
            .join(lineas, F.col("pedido_id") == F.col("order_item_order_id"))
            .groupBy(F.date_trunc("month", "fecha").cast("date").alias("mes"))
            .agg(... .alias("pedidos"),
                 ... .alias("ingresos")))
        por_mes.writeTo("lago.proyecto_gold.ingresos_por_mes").using("iceberg").createOrReplace()
        ```

        ??? tip "Pista"
            Cada pedido aparece una vez por línea, así que hay que contarlo sin repetir: `F.countDistinct("pedido_id")`. Los ingresos se suman como en el paso 3.

    1. Comprueba que la suma de todos los meses es la misma que la de la referencia. ¿Por qué deben coincidir?

        ??? tip "Pista"
            ```python
            spark.table("lago.proyecto_gold.ingresos_por_mes").agg(F.sum("ingresos")).show()
            referencia.agg(F.sum("ingresos")).show()
            ```

7. Amplía la ficha del origen en una celda *Markdown*:
    - ¿Pasarías hoy este proyecto a *Spark*? Justifícalo con lo que has medido.
    - A partir de qué cambio en los datos o en la empresa lo reconsiderarías.
    - Qué partes del proyecto no habría que tocar si cambiáramos de motor.

!!! abstract "Para ir más allá"
    - Repite el cálculo después de ejecutar `spark.conf.set("spark.sql.autoBroadcastJoinThreshold", -1)` y compara el plan. ¿Cuántos *shuffles* hay ahora? Vuelve a dejar el valor con `spark.conf.unset(...)`.
    - Combina el catálogo de *MongoDB* con los productos, siguiendo [los apuntes](https://aitor-medrano.github.io/iabd/spark/catalog.html#spark-mongodb), y muestra los tres productos con mejor valoración de cada departamento.

!!! example "¿Y con IA? (opcional, 15-20 min)"
    Pide a un asistente que pase una consulta SQL a *PySpark* y comprueba si las dos devuelven lo mismo. Está en la cápsula [Traducir SQL a PySpark y comprobarlo](../ia/sesion-09.md).

## En tu aula

!!! tip "Traslado al aula"
    - RA y CE: RABDA.2 (CEBDA.2b) y RASBD.1 (CESBD.1b y CESBD.1c).
    - Secuenciación: esta sesión resume tres de los apuntes, que con el alumnado ocupan varias semanas. Conviene empezar por *Spark SQL*, que ya conocen, y pasar después a los *DataFrames*. La lectura de *MySQL* en paralelo puede ir en una sesión propia.
    - Actividades para el alumnado: las de [Fundamentos de Spark](https://aitor-medrano.github.io/iabd/spark/spark.html#actividades), [DataFrames](https://aitor-medrano.github.io/iabd/spark/dataframeAPI.html#actividades) y [Fuentes y catálogo](https://aitor-medrano.github.io/iabd/spark/catalog.html#actividades). La pregunta de si merece la pena pasar a *Spark* da para un debate con datos medidos por cada grupo.

    Errores típicos:

    - Creer que *Spark* siempre es más rápido. Con estos datos, casi todo el tiempo se va en planificar y coordinar.
    - Medir una transformación y concluir que ha tardado milisegundos, cuando todavía no se ha ejecutado.
    - Usar `collect()` o `toPandas()` con una tabla grande y agotar la memoria del *driver*.
    - Dejar varios cuadernos abiertos, cada uno con su sesión. El segundo usa el puerto 4041 y la memoria se reparte.
    - Pensar que `lowerBound` y `upperBound` filtran filas. Solo deciden cómo se reparten.
