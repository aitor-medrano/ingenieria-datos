---
title: "Sesión 4. Almacenamiento de objetos"
description: "De HDFS a S3: buckets, claves y prefijos, acceso con Python y DuckDB, y particionado de datos en Parquet"
---

# Sesión 4. Almacenamiento de objetos

Semana 2 · 3 h

En esta sesión sacamos los datos del disco del portátil y los llevamos a un almacén de objetos compatible con S3. Los subimos con Python, los consultamos con DuckDB sin descargarlos y medimos qué ocurre cuando los repartimos en demasiados ficheros.

## Dónde estamos

<figure markdown="1">
  <picture>
    <source media="(max-width: 600px)" srcset="../images/04ciclo-dato-movil.svg">
    <img src="../images/04ciclo-dato.svg" alt="Ciclo del dato del curso, con la parte de esta sesión resaltada: Almacenamiento">
  </picture>
  <figcaption>En color, lo que trabajamos hoy. En tono suave, lo que ya hemos visto. En gris, lo que veremos más adelante.</figcaption>
</figure>

## Objetivos

Al terminar la sesión, serás capaz de:

- Explicar qué problema resolvió HDFS y por qué hoy se separan el cómputo y el almacenamiento.
- Distinguir un objeto de un fichero, y un prefijo de una carpeta.
- Subir y consultar objetos con `boto3` y DuckDB, sin escribir credenciales en el código.
- Particionar un conjunto de datos y comprobar qué ficheros lee una consulta.

## Plan de la sesión

| Tiempo | Qué hacemos |
| --- | --- |
| 10 min | Repaso de la sesión 3 |
| 30 min | Del disco a HDFS y de HDFS a los objetos |
| 30 min | *Buckets*, claves y zonas del lago: subir datos con Python |
| 15 min | Pausa |
| 25 min | DuckDB sobre S3 y particionado |
| 25 min | Actividad |
| 10 min | ¿Y con IA? |
| 30 min | Traslado al aula de la semana 2 |
| 5 min | Cierre y trabajo hasta la próxima sesión |

## Ideas clave

1. HDFS reparte cada fichero en bloques y guarda varias copias en máquinas distintas. El fallo de un disco deja de ser un problema grave.
2. HDFS une cómputo y almacenamiento en las mismas máquinas. Al separarlos, cada parte crece cuando hace falta y varios motores leen la misma copia.
3. Un objeto es una clave, un contenido y unos metadatos. Las carpetas que muestra la consola son prefijos de esa clave.
4. Un objeto no se modifica ni se renombra: se escribe de nuevo. Por eso existen los formatos de tabla como Iceberg, que veremos en la sesión 8.
5. El lago se organiza en zonas: los datos llegan a `raw-data` y no se tocan, se trabajan en `processed` y se sirven desde `warehouse`.
6. Programamos contra la API de S3. El mismo código sirve para el stack y para AWS si cambiamos la dirección y las credenciales.
7. Particionar evita leer ficheros, siempre que filtremos por la columna de partición. Si las particiones son demasiado pequeñas, el resultado empeora.

## Antes de empezar

La receta `fuentes` ya incluye el almacén de objetos:

```bash
docker compose --profile fuentes up -d
```

Entra en la consola, en <http://localhost:9001>, con `minioadmin` y `minioadmin123`. Deben aparecer los *buckets* `raw-data`, `processed` y `warehouse`.

En un cuaderno nuevo, preparamos los dos clientes que vamos a usar. Las credenciales están en las variables de entorno del contenedor `lab`:

```python
import os
import boto3
import duckdb

s3 = boto3.client("s3")

con = duckdb.connect()
con.sql("INSTALL httpfs; LOAD httpfs;")
con.sql(f"""
    CREATE OR REPLACE SECRET minio (
        TYPE s3,
        KEY_ID '{os.environ["AWS_ACCESS_KEY_ID"]}',
        SECRET '{os.environ["AWS_SECRET_ACCESS_KEY"]}',
        ENDPOINT 'minio:9000',
        URL_STYLE 'path',
        USE_SSL false
    )
""")

for b in s3.list_buckets()["Buckets"]:
    print(b["Name"])
# processed
# raw-data
# warehouse
```

!!! info "MinIO y Silo"
    El servicio se llama `minio`, pero el stack usa Silo, un *fork* que mantiene la misma API. Los apuntes explican [por qué se cambió](https://aitor-medrano.github.io/iabd/de/object-storage.html#s3-minio).

## Qué leer

| Apuntes | En la sesión | Para profundizar |
| --- | --- | --- |
| [Almacenamiento distribuido](https://aitor-medrano.github.io/iabd/de/object-storage.html) | [HDFS](https://aitor-medrano.github.io/iabd/de/object-storage.html#hdfs), solo las ideas, y [de HDFS al almacenamiento de objetos](https://aitor-medrano.github.io/iabd/de/object-storage.html#de-hdfs-al-almacenamiento-de-objetos) | [Probando HDFS](https://aitor-medrano.github.io/iabd/de/object-storage.html#probando-hdfs) y [ecosistema Hadoop](https://aitor-medrano.github.io/iabd/de/object-storage.html#ecosistema-hadoop) |
| [Almacenamiento de objetos](https://aitor-medrano.github.io/iabd/de/object-storage.html#almacenamiento-de-objetos) | [El modelo de objetos](https://aitor-medrano.github.io/iabd/de/object-storage.html#el-modelo-de-objetos), [por qué tres *buckets*](https://aitor-medrano.github.io/iabd/de/object-storage.html#por-que-tres-buckets-y-no-uno) y [MinIO y Python](https://aitor-medrano.github.io/iabd/de/object-storage.html#caso-2-minio-y-python) | [El protocolo S3A](https://aitor-medrano.github.io/iabd/de/object-storage.html#el-protocolo-s3a) y [S3 en AWS](https://aitor-medrano.github.io/iabd/cloud/s3.html) |
| [DuckDB con MinIO](https://aitor-medrano.github.io/iabd/de/object-storage.html#caso-3-conectando-duckdb-con-minio) | [Particionando datos](https://aitor-medrano.github.io/iabd/de/object-storage.html#caso-4-particionando-datos) | [Ficheros grandes con DuckDB](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#manejando-ficheros-grandes) |

## Actividad de la sesión

Hasta ahora el proyecto vive en una carpeta de nuestro equipo. Lo llevamos al almacén de objetos y lo repartimos por zonas, para que otras herramientas puedan leerlo.

```python
PROYECTO = "/workspace/notebooks/proyecto"
```

1. Sube a la zona de aterrizaje las seis tablas de la sesión 1, sin modificarlas:

    ```python
    for tabla in ["departments", "categories", "products",
                  "customers", "orders", "order_items"]:
        s3.upload_file(f"{PROYECTO}/{tabla}.parquet",
                       "raw-data", f"proyecto/{tabla}.parquet")
    ```

    La tabla de clientes lleva nombres y direcciones. ¿Quién debería poder leer ese *bucket*?

2. Con DuckDB, escribe en `processed` una copia de los pedidos particionada por año y mes:

    ```sql
    COPY (
        SELECT *, year(order_date) AS anyo, month(order_date) AS mes
        FROM 's3://raw-data/proyecto/orders.parquet'
    )
    TO 's3://processed/proyecto/orders_mes'
    (FORMAT parquet, PARTITION_BY (anyo, mes), OVERWRITE_OR_IGNORE);
    ```

    Búscala en la consola. ¿Cuántas carpetas ves? ¿Existen de verdad?

3. Cuenta los pedidos de enero de 2014 de dos maneras y añade `EXPLAIN ANALYZE` delante de cada una. Fíjate en cuántos ficheros se leen:

    ```sql
    SELECT count(*) FROM 's3://processed/proyecto/orders_mes/**/*.parquet'
    WHERE anyo = 2014 AND mes = 1;
    -- 5908   (Total Files Read: 1)

    SELECT count(*) FROM 's3://processed/proyecto/orders_mes/**/*.parquet'
    WHERE order_date >= '2014-01-01' AND order_date < '2014-02-01';
    -- 5908   (Total Files Read: 13)
    ```

    ¿Por qué la segunda consulta tiene que abrir los trece ficheros?

4. Sube la estrella de la sesión 3 y la referencia a la zona desde la que se sirven los datos, y vuelve a responder a la pregunta sin usar ningún fichero local:

    ```python
    for tabla in ["dim_producto", "dim_cliente", "fact_ventas", "referencia"]:
        s3.upload_file(f"{PROYECTO}/{tabla}.parquet",
                       "warehouse", f"proyecto/{tabla}.parquet")

    con.sql("""
        SELECT dp.departamento, sum(f.importe) AS ingresos
        FROM 's3://warehouse/proyecto/fact_ventas.parquet' f
        JOIN 's3://warehouse/proyecto/dim_producto.parquet' dp
          ON dp.producto_sk = f.producto_sk
        GROUP BY ALL
        EXCEPT
        FROM 's3://warehouse/proyecto/referencia.parquet'
    """).show()
    # 0 filas
    ```

5. Haz una lista de los pasos que has dado a mano desde la sesión 1 para llegar hasta aquí. ¿Qué tendrías que repetir mañana si entran pedidos nuevos? Es lo que automatizaremos con *dlt*, *dbt* y *Airflow*.

!!! warning "Usa el prefijo `proyecto/`"
    Así no se mezclan estos ficheros con los de los apuntes, que se vuelven a usar en otras sesiones.

## ¿Y con IA?

### Qué se hace hoy

Un almacén de objetos guarda cualquier contenido, así que los documentos, las imágenes y los audios que usa una aplicación de IA pueden vivir junto a los datos tabulares. También sus *embeddings*, los vectores que representan el significado de cada texto. [S3 Vectors](https://docs.aws.amazon.com/AmazonS3/latest/userguide/s3-vectors.html), disponible en AWS desde diciembre de 2025, permite guardarlos y buscarlos en el propio almacén, sin una base de datos vectorial aparte.

Además, un asistente ayuda a decidir cómo organizar esos ficheros. Conviene darle el tamaño de los datos y las consultas que se van a hacer, porque sin ellos suele contestar con una receta general.

### Pruébalo

```text
Tengo una tabla de pedidos con 68.883 filas de un año: order_id, order_date,
order_customer_id y order_status. Voy a guardarla en Parquet en un almacén
compatible con S3 y consultarla con DuckDB, casi siempre por rango de fechas.
¿Cómo la particiono? Escribe la sentencia COPY.
```

Repite la petición sin decirle el número de filas y compara las dos respuestas.

### Qué revisar

- ¿Ha propuesto particionar por día? Con estos datos quedan 364 ficheros que ocupan casi el doble que uno solo:

    | Organización | Ficheros | Tamaño |
    | --- | --- | --- |
    | Sin particionar | 1 | 494 KB |
    | Por año y mes | 13 | 591 KB |
    | Por día | 364 | 899 KB |

- ¿Se ha planteado no particionar? Con 68.883 filas y medio megabyte, un único fichero es una respuesta razonable.
- ¿Ha escrito las credenciales en el código? Pídele que las lea del entorno.
- ¿Avisa de que hay que filtrar por la columna de partición para aprovecharla?

## En tu aula

!!! tip "Traslado al aula"
    - RA y CE: RA.BDA02 (d) y RA.BDA03 (d).
    - Secuenciación: con el alumnado, la sesión completa ocupa unas 8 h, porque incluye la práctica con HDFS. Si hay que recortar, mantén las ideas de HDFS y dedica el tiempo a S3.
    - Actividades para el alumnado: las de [Almacenamiento distribuido](https://aitor-medrano.github.io/iabd/de/object-storage.html#actividades). Las tres primeras trabajan HDFS y las dos últimas, el almacenamiento de objetos.

    Errores típicos:

    - Usar `localhost:9000` desde el cuaderno. Dentro del contenedor, la dirección es `minio:9000`.
    - Olvidar `URL_STYLE 'path'` en el secreto de DuckDB.
    - Pensar que renombrar una carpeta es inmediato, cuando hay que copiar y borrar cada objeto.
    - Particionar por una columna con muchos valores distintos.
    - Modificar los datos de `raw-data`.

    En los 30 minutos finales, cada participante elige una actividad de la semana, la adapta a su módulo y anota qué RA y CE evaluaría con ella.

## Hasta la próxima sesión

Lee los [patrones de ingesta](https://aitor-medrano.github.io/iabd/de/dlt.html#patrones-de-ingesta) en Extracción y carga con dlt, y deja la receta parada:

```bash
docker compose --profile fuentes stop
```

## Diapositivas

Por publicar.

---

[Sesión 3](sesion-03.md) · [Sesión 5](sesion-05.md)
