---
title: "Sesión 4. Almacenamiento de objetos"
description: "De HDFS a S3: buckets, claves y prefijos, acceso con Python y DuckDB, y particionado de datos en Parquet"
---

# Sesión 4. Almacenamiento de objetos

En esta sesión sacamos los datos del disco del portátil y los llevamos a un almacén de objetos compatible con *S3*. Los subimos con *Python*, los consultamos con *DuckDB* sin descargarlos y medimos qué ocurre cuando los repartimos en demasiados ficheros.

## Objetivos

Al terminar la sesión, serás capaz de:

- Explicar qué problema resolvió *HDFS* y por qué hoy se separan el cómputo y el almacenamiento.
- Distinguir un objeto de un fichero, y un prefijo de una carpeta.
- Subir y consultar objetos con `boto3` y *DuckDB*, sin escribir credenciales en el código.
- Particionar un conjunto de datos y comprobar qué ficheros lee una consulta.

## Dónde estamos

<figure markdown="1">
  <picture>
    <source media="(max-width: 600px)" srcset="../images/04ciclo-dato-movil.svg">
    <img src="../images/04ciclo-dato.svg" alt="Ciclo del dato del curso, con la parte de esta sesión resaltada: Almacenamiento">
  </picture>
  <figcaption>En color, lo que trabajamos hoy. En tono suave, lo que ya hemos visto. En gris, lo que veremos más adelante.</figcaption>
</figure>

## Plan de la sesión

Igual que en las sesiones anteriores, hay un bloque de teoría, una actividad y un bloque de traslado al aula. La actividad continúa el proyecto del curso, y se hace en un cuaderno *Jupyter* nuevo, dentro de `/workspace/notebooks`.

La sesión está planificada para 3h de duración, con tiempo para la lectura y la propuesta de actividad. Los bloques suman 2 h y 40 min, y el resto queda de margen.

| Tiempo | Qué hacemos |
| --- | --- |
| 20 min | Del disco a *HDFS* y de *HDFS* a los objetos |
| 35 min | *Buckets*, claves y zonas del lago: subir datos con *Python* |
| 35 min | *DuckDB* sobre *S3* y particionado |
| 70 min | Actividad |

La cápsula [¿Y con IA?](../ia/sesion-04.md) es opcional y no cuenta en las 3 h.

## Antes de empezar

La receta `fuentes` ya incluye el almacén de objetos:

```bash
docker compose --profile fuentes up -d
```

Entra en la consola, en <http://localhost:9001>, con `minioadmin` y `minioadmin123`. Deben aparecer los *buckets* `raw-data`, `processed` y `warehouse`.

Para la actividad necesitas los ficheros *Parquet* de las tres sesiones anteriores, que deben estar en `/workspace/notebooks/proyecto`: las seis tablas de la tienda, `referencia` y las tres tablas de la estrella que guardaste en la [actividad de la sesión 3](sesion-03.md#actividad-de-la-sesion).

!!! info "*MinIO* y *Silo*"
    El servicio se llama `minio`, pero el *stack* usa *Silo*, un *fork* que mantiene la misma API. Los apuntes explican [por qué se cambió](https://aitor-medrano.github.io/iabd/de/object-storage.html#s3-minio).

## Orden de lectura

Igual que en las sesiones anteriores, la columna "En la sesión" indica los apartados que se van a leer y comentar, y la columna "Para profundizar", los que conviene leer después. En la columna "Cuaderno" tienes el código de los apuntes, para seguir la sesión sin copiar y pegar.

Comenzaremos con el problema que resolvió *HDFS*, repartir los datos entre varias máquinas, y con los motivos por los que hoy se separan el cómputo y el almacenamiento. De *HDFS* nos quedamos con las ideas, sin ejecutar los comandos. A continuación, veremos qué es un objeto y cómo se organiza el lago en tres zonas, y subiremos ficheros con *Python*. Finalmente, conectaremos *DuckDB* con el almacén para consultar los datos sin descargarlos, y los particionaremos para leer solo los ficheros necesarios.

Todas las lecturas de la sesión están en la misma página de los apuntes, [Almacenamiento distribuido y *object storage*](https://aitor-medrano.github.io/iabd/de/object-storage.html). Cada fila de la tabla es uno de los bloques del [plan de la sesión](#plan-de-la-sesion), con los apartados que le corresponden:

| Bloque | En la sesión | Para profundizar | Cuaderno |
| --- | --- | --- | --- |
| Del disco a *HDFS* y de *HDFS* a los objetos (20 min) | [Por qué repartir los datos](https://aitor-medrano.github.io/iabd/de/object-storage.html#por-que-repartir-los-datos)<br>[*HDFS*](https://aitor-medrano.github.io/iabd/de/object-storage.html#hdfs): [bloques](https://aitor-medrano.github.io/iabd/de/object-storage.html#bloques), [replicación y tolerancia a fallos](https://aitor-medrano.github.io/iabd/de/object-storage.html#replicacion-y-tolerancia-a-fallos), [*namenode* y *datanodes*](https://aitor-medrano.github.io/iabd/de/object-storage.html#arquitectura-namenode-y-datanodes) y [*data locality*](https://aitor-medrano.github.io/iabd/de/object-storage.html#data-locality)<br>[De *HDFS* al almacenamiento de objetos](https://aitor-medrano.github.io/iabd/de/object-storage.html#de-hdfs-al-almacenamiento-de-objetos) | [Probando *HDFS*](https://aitor-medrano.github.io/iabd/de/object-storage.html#probando-hdfs) y [ecosistema *Hadoop*](https://aitor-medrano.github.io/iabd/de/object-storage.html#ecosistema-hadoop) | |
| *Buckets*, claves y zonas del lago: subir datos con *Python* (35 min) | [Almacenamiento de objetos](https://aitor-medrano.github.io/iabd/de/object-storage.html#almacenamiento-de-objetos): [el modelo de objetos](https://aitor-medrano.github.io/iabd/de/object-storage.html#el-modelo-de-objetos), [*S3* y *MinIO*](https://aitor-medrano.github.io/iabd/de/object-storage.html#s3-minio) y [claves de acceso](https://aitor-medrano.github.io/iabd/de/object-storage.html#claves-de-acceso)<br>[Caso 1: cargando datos en *MinIO*](https://aitor-medrano.github.io/iabd/de/object-storage.html#caso-1-cargando-datos-en-minio), completo<br>[Caso 2: *MinIO* y *Python*](https://aitor-medrano.github.io/iabd/de/object-storage.html#caso-2-minio-y-python), completo | [El protocolo *S3A*](https://aitor-medrano.github.io/iabd/de/object-storage.html#el-protocolo-s3a) y [*S3* en *AWS*](https://aitor-medrano.github.io/iabd/cloud/s3.html) | [object-storage.ipynb](https://aitor-medrano.github.io/iabd/de/jupyter/object-storage.ipynb) |
| *DuckDB* sobre *S3* y particionado (35 min) | [Caso 3: conectando *DuckDB* con *MinIO*](https://aitor-medrano.github.io/iabd/de/object-storage.html#caso-3-conectando-duckdb-con-minio), completo<br>[Caso 4: particionando datos](https://aitor-medrano.github.io/iabd/de/object-storage.html#caso-4-particionando-datos), completo | [Ficheros grandes con *DuckDB*](https://aitor-medrano.github.io/iabd/de/sql-analitico.html#manejando-ficheros-grandes) | El mismo |

Los elementos más importantes vienen resumidos en las [diapositivas de la sesión](../slides/slides-04.pdf). Conviene leerlas después de la sesión para repasar los conceptos.

<iframe src="../slides/slides-04.pdf#navpanes=0&view=FitH"
        title="Diapositivas de la sesión 4" loading="lazy"
        style="width: 100%; aspect-ratio: 16 / 10; border: 0;"></iframe>

## Ideas clave

1. *HDFS* reparte cada fichero en bloques y guarda varias copias en máquinas distintas. El fallo de un disco deja de ser un problema grave.
2. *HDFS* une cómputo y almacenamiento en las mismas máquinas. Al separarlos, cada parte crece cuando hace falta y varios motores leen la misma copia.
3. Un objeto es una clave, un contenido y unos metadatos. Las carpetas que muestra la consola son prefijos de esa clave.
4. Un objeto no se modifica ni se renombra: se escribe de nuevo. Por eso existen los formatos de tabla como *Iceberg*, que veremos en la sesión 8.
5. El lago se organiza en zonas: los datos llegan a `raw-data` y no se tocan, se trabajan en `processed` y se sirven desde `warehouse`.
6. Programamos contra la API de *S3*. El mismo código sirve para el *stack* y para *AWS* si cambiamos la dirección y las credenciales.
7. Particionar evita leer ficheros, siempre que filtremos por la columna de partición. Si las particiones son demasiado pequeñas, el resultado empeora.

## Actividad de la sesión

Hasta ahora el proyecto vive en una carpeta de nuestro equipo. Lo llevamos al almacén de objetos y lo repartimos por zonas, para que otras herramientas puedan leerlo.

Si un paso te lleva más de cinco minutos, abre su pista. Lo importante es entender el resultado, no escribir todo el código.

Crea el cuaderno `/workspace/notebooks/sesion-04.ipynb` y prepara los dos clientes que vamos a usar. Las credenciales están en las variables de entorno del contenedor `lab`:

```python
import os
import boto3
import duckdb

PROYECTO = "/workspace/notebooks/proyecto"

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
```

!!! warning "Usa el prefijo `proyecto/`"
    Todas las claves de la actividad empiezan por `proyecto/`. Así no se mezclan estos ficheros con los de los apuntes, que se vuelven a usar en otras sesiones.

1. Sube a la zona de aterrizaje las seis tablas de la sesión 1, sin modificarlas, y lista las claves que se han creado (junto al tamaño de los objetos). El código de subida es como este:

    ```python
    for tabla in ["departments", "categories", "products",
                  "customers", "orders", "order_items"]:
        s3.upload_file(f"{PROYECTO}/{tabla}.parquet",
                       "raw-data", f"proyecto/{tabla}.parquet")
    ...
    ```

    ??? tip "Pista"
        ```python
        respuesta = s3.list_objects_v2(Bucket="raw-data", Prefix="proyecto/")
        for obj in respuesta["Contents"]:
            print(obj["Key"], obj["Size"])
        ```

2. Con *DuckDB*, lee los pedidos de `raw-data` y escribe en `processed` una copia particionada por año y mes. Tendrás que crear las dos columnas en la consulta:

    ```sql
    COPY (
        SELECT ...
    )
    TO 's3://processed/proyecto/orders_mes'
    (FORMAT parquet, PARTITION_BY (anyo, mes), OVERWRITE_OR_IGNORE);
    ```

    ??? tip "Pista"
        ```sql
        SELECT *, year(order_date) AS anyo, month(order_date) AS mes
        FROM 's3://raw-data/proyecto/orders.parquet'
        ```

    Búscala en la consola. ¿Cuántas carpetas ves? ¿Existen de verdad?

3. Cuenta los pedidos de enero de 2014 de dos maneras. Las dos deben devolver el mismo número:

    ```sql
    SELECT count(*) FROM 's3://processed/proyecto/orders_mes/**/*.parquet'
    WHERE anyo = 2014 AND mes = 1;

    SELECT count(*) FROM 's3://processed/proyecto/orders_mes/**/*.parquet'
    WHERE order_date >= '2014-01-01' AND order_date < '2014-02-01';
    ```

    Añade `EXPLAIN ANALYZE` delante de cada una y busca `Total Files Read` en el resultado. ¿Cuántos ficheros lee cada consulta? ¿A qué se debe la diferencia?

    Prueba también a escribir la partición en la ruta, con `orders_mes/anyo=2014/mes=1/*.parquet` y sin `WHERE`. ¿Obtienes lo mismo? Para consultar el primer trimestre, ¿usarías la ruta o el `WHERE`?

4. Sube a `warehouse`, la zona desde la que se sirven los datos, las tres tablas de la estrella y la referencia.

    ```python
    for tabla in ["dim_producto", "dim_cliente", "fact_ventas", "referencia"]:
        s3.upload_file(f"{PROYECTO}/{tabla}.parquet",
                       "warehouse", f"proyecto/{tabla}.parquet")
    ```

    Después, vuelve a calcular los ingresos por departamento y compáralos con la referencia, sin usar ningún fichero local:

    ```python
    con.sql("""
        CREATE OR REPLACE TEMP VIEW ingresos AS
        SELECT ...
        FROM 's3://warehouse/proyecto/fact_ventas.parquet' f
        ...
    """)
    con.sql("FROM ingresos ORDER BY ingresos DESC").show()
    con.sql("FROM ingresos EXCEPT FROM 's3://warehouse/proyecto/referencia.parquet'").show()
    con.sql("FROM 's3://warehouse/proyecto/referencia.parquet' EXCEPT FROM ingresos").show()
    ```

    ??? tip "Pista"
        Es la consulta de la sesión 3, con las rutas del almacén en lugar de las tablas:

        ```sql
        SELECT dp.departamento, sum(f.importe) AS ingresos
        FROM 's3://warehouse/proyecto/fact_ventas.parquet' f
        JOIN 's3://warehouse/proyecto/dim_producto.parquet' dp
          ON ...
        GROUP BY ALL
        ```

    ¿Hace falta que `dim_cliente` lleve el nombre del cliente en esta zona?

5. Amplía la ficha del origen en una celda *Markdown*:
    - Qué has guardado en cada zona y quién debería poder leerlo.

        | Zona | Qué contiene | Quién la lee |
        | --- | --- | --- |
        | `raw-data` |  |  |
        | `processed` |  |  |
        | `warehouse` |  |  |

    - Los pasos que has dado a mano desde la sesión 1 para llegar hasta aquí. ¿Cuáles tendrías que repetir mañana si entran pedidos nuevos? Es lo que automatizaremos con *dlt*, *dbt* y *Airflow*.

!!! abstract "Para ir más allá"
    - Calcula con `list_objects_v2` cuántos objetos tiene el proyecto en cada zona y cuánto ocupan.
    - Consulta con `head_object` la fecha y el *ETag* de `proyecto/orders.parquet`. Vuelve a subir el mismo fichero y repite la consulta. ¿Qué ha cambiado y qué no? ¿Te serviría para saber si un origen trae datos nuevos?

!!! example "¿Y con IA? (opcional, 15-20 min)"
    Pregunta a un asistente cómo particionar los pedidos y comprueba si su propuesta mejora un único fichero. Está en la cápsula [Organizar el lago con ayuda de un asistente](../ia/sesion-04.md).

## En tu aula

!!! tip "Traslado al aula"
    - RA y CE: RABDA.2 (CEBDA.2d) y RABDA.3 (CEBDA.3d).
    - Secuenciación: con el alumnado, la sesión completa ocupa unas 8 h, porque incluye la práctica con *HDFS*. Si hay que recortar, mantén las ideas de *HDFS* y dedica el tiempo a *S3*.
    - Actividades para el alumnado: las de [Almacenamiento distribuido](https://aitor-medrano.github.io/iabd/de/object-storage.html#actividades). Las tres primeras trabajan *HDFS* y las dos últimas, el almacenamiento de objetos.

    Errores típicos:

    - Usar `localhost:9000` desde el cuaderno. Dentro del contenedor, la dirección es `minio:9000`.
    - Olvidar `URL_STYLE 'path'` en el secreto de *DuckDB*.
    - Pensar que renombrar una carpeta es inmediato, cuando hay que copiar y borrar cada objeto.
    - Particionar por una columna con muchos valores distintos.
    - Modificar los datos de `raw-data`.

    Para cerrar la semana 2, elige una de las actividades de estas dos sesiones, adáptala a tu módulo y anota qué RA y CE evaluarías con ella.
