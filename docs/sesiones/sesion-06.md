---
title: "Sesión 6. Transformación con dbt"
description: "La estrella del proyecto como modelos de dbt: fuentes, staging, marts, dependencias, pruebas y linaje"
---

# Sesión 6. Transformación con dbt

En la sesión 3 construimos la estrella con sentencias SQL que había que ejecutar en orden. En esta sesión las convertimos en un proyecto de dbt, que deduce ese orden, deja escrito lo que sabemos de los datos y lo comprueba cada vez que se lo pedimos.

## Objetivos

Al terminar la sesión, serás capaz de:

- Organizar las transformaciones de un proyecto en `staging` y `marts`.
- Declarar las dependencias entre modelos con `source()` y `ref()`.
- Elegir entre una vista y una tabla para cada capa.
- Documentar y probar un modelo, e interpretar una prueba que falla.

## Dónde estamos

<figure markdown="1">
  <picture>
    <source media="(max-width: 600px)" srcset="../images/06ciclo-dato-movil.svg">
    <img src="../images/06ciclo-dato.svg" alt="Ciclo del dato del curso, con la parte de esta sesión resaltada: Transformación con dbt">
  </picture>
  <figcaption>En color, lo que trabajamos hoy. En tono suave, lo que ya hemos visto. En gris, lo que veremos más adelante.</figcaption>
</figure>

## Plan de la sesión

Igual que en las sesiones anteriores, hay un bloque de teoría, una actividad y un bloque de traslado al aula. La actividad continúa el proyecto del curso. Esta vez el trabajo principal son los ficheros de un proyecto de *dbt*, y el cuaderno *Jupyter* sirve para consultar el resultado.

La sesión está planificada para 3h de duración, con tiempo para la lectura y la propuesta de actividad.

| Tiempo | Qué hacemos |
| --- | --- |
| 30 min | Qué aporta dbt y cómo se organiza un proyecto |
| 45 min | De las fuentes a la estrella: *staging*, dimensiones, hecho y *mart* |
| 30 min | Documentación, pruebas y linaje |
| 75 min | Actividad |

La cápsula [¿Y con IA?](../ia/sesion-06.md) es opcional y no cuenta en las 3 h.

## Antes de empezar

Seguimos con la receta `fuentes`:

```bash
docker compose --profile fuentes up -d
```

Comprueba que dbt está disponible. Deben aparecer dbt Core 1.12 y el adaptador `duckdb`:

```bash
docker compose exec lab dbt --version
```

Puede avisar de que hay versiones más recientes. En el curso usamos las del *stack*.

Para la actividad necesitas dos ficheros de `/workspace/notebooks/proyecto`: la base de datos `retail_elt.duckdb`, que creaste con *dlt* en la [actividad de la sesión 5](sesion-05.md#actividad-de-la-sesion), y `referencia.parquet`.

## Orden de lectura

Igual que en las sesiones anteriores, la columna "En la sesión" indica los apartados que se van a leer y comentar, y la columna "Para profundizar", los que conviene leer después.

Comenzaremos con el problema que resuelve *dbt*, mantener un conjunto de consultas que dependen unas de otras, y con las carpetas y ficheros que forman un proyecto. A continuación, seguiremos el caso 1, que construye la misma estrella de la sesión 3: declararemos las tablas de origen, las limpiaremos en `staging` y crearemos las dimensiones, el hecho y un informe. Finalmente, describiremos los modelos, añadiremos pruebas y veremos el linaje en el sitio de documentación.

| Apuntes | En la sesión | Para profundizar |
| --- | --- | --- |
| [Proyecto de dbt](https://aitor-medrano.github.io/iabd/de/dbt.html) | [*Analytics engineering*](https://aitor-medrano.github.io/iabd/de/dbt.html#analytics-engineering), [las tres zonas](https://aitor-medrano.github.io/iabd/de/dbt.html#las-tres-zonas), [configuración](https://aitor-medrano.github.io/iabd/de/dbt.html#configuracion-dbt_projectyml) y [conexión](https://aitor-medrano.github.io/iabd/de/dbt.html#conexion-profilesyml) | [dbt Core y dbt Cloud](https://aitor-medrano.github.io/iabd/de/dbt.html#dbt-core-y-dbt-cloud) |
| [Caso 1: creando la estrella](https://aitor-medrano.github.io/iabd/de/dbt.html#caso-1-creando-la-estrella) | [Fuentes de datos](https://aitor-medrano.github.io/iabd/de/dbt.html#fuentes-de-datos), [el primer modelo](https://aitor-medrano.github.io/iabd/de/dbt.html#el-primer-modelo), [`ref()`](https://aitor-medrano.github.io/iabd/de/dbt.html#creando-una-dimension-con-ref), [el hecho y el *mart*](https://aitor-medrano.github.io/iabd/de/dbt.html#el-hecho-y-el-mart) y [ejecutando el proyecto](https://aitor-medrano.github.io/iabd/de/dbt.html#ejecutando-el-proyecto) | [Caso 2: incorporando otra fuente](https://aitor-medrano.github.io/iabd/de/dbt.html#caso-2-incorporando-otra-fuente) |
| [Caso 3: documentación y prueba](https://aitor-medrano.github.io/iabd/de/dbt.html#caso-3-documentacion-y-prueba) | [Describimos los modelos](https://aitor-medrano.github.io/iabd/de/dbt.html#describimos-los-modelos), [primeras pruebas](https://aitor-medrano.github.io/iabd/de/dbt.html#primeras-pruebas) y [el sitio de documentación](https://aitor-medrano.github.io/iabd/de/dbt.html#el-sitio-de-documentacion) | [Corregimos las pruebas](https://aitor-medrano.github.io/iabd/de/dbt.html#corregimos-las-pruebas) y [recapitulando](https://aitor-medrano.github.io/iabd/de/dbt.html#recapitulando) |

Los elementos más importantes vienen resumidos en las [diapositivas de la sesión](../slides/slides-06.pdf). Conviene leerlas después de la sesión para repasar los conceptos.

<iframe src="../slides/slides-06.pdf#navpanes=0&view=FitH"
        title="Diapositivas de la sesión 6" loading="lazy"
        style="width: 100%; aspect-ratio: 16 / 10; border: 0;"></iframe>

## Ideas clave

1. *dbt* no mueve datos. Envía sentencias SQL al motor que ya los tiene, en nuestro caso *DuckDB*.
2. Un modelo es un `SELECT` guardado en un fichero. *dbt* lo convierte en una vista o en una tabla.
3. `source()` apunta a las tablas en crudo y `ref()`, a otro modelo. Con esas llamadas *dbt* deduce el orden de ejecución y dibuja el linaje.
4. En `staging` se renombran columnas y se corrigen tipos. Las decisiones de negocio van en `marts`.
5. Una vista muestra siempre lo último que hay en el origen. Una tabla se queda como estaba hasta la siguiente ejecución.
6. Una prueba deja por escrito lo que creemos saber de los datos. Si falla, puede estar mal el dato, el modelo o la propia prueba.
7. Las pruebas solo vigilan lo que hemos declarado. Que todas pasen no significa que los datos estén bien.

## Actividad de la sesión

En la sesión 5 dejamos los datos en crudo en `retail_elt.duckdb`. Ahora reconstruimos encima la estrella y el informe de ingresos por departamento, esta vez como un proyecto que se ejecuta con una sola orden.

El proyecto estará en `/workspace/dbt/proyecto_retail`, separado del proyecto `iabd_retail` de los apuntes. Los ficheros se pueden crear y editar desde *JupyterLab*. Las órdenes se ejecutan en un terminal (*File → New → Terminal*):

```bash
mkdir -p /workspace/dbt/iabd
mkdir -p /workspace/dbt/proyecto_retail/models/staging
mkdir -p /workspace/dbt/proyecto_retail/models/marts
cd /workspace/dbt/proyecto_retail
```

1. Crea los dos ficheros de configuración. La conexión va en `/workspace/dbt/iabd/profiles.yml`. Si ya lo tienes, porque has seguido los apuntes, añade este bloque sin borrar el otro:

    ```yaml
    proyecto_retail:
      target: dev
      outputs:
        dev:
          type: duckdb
          path: /workspace/notebooks/proyecto/retail_elt.duckdb
          schema: main
          threads: 4
    ```

    En `/workspace/dbt/proyecto_retail/dbt_project.yml`, declara el proyecto y completa cómo se materializa cada carpeta:

    ```yaml
    name: 'proyecto_retail'
    version: '1.0.0'
    profile: 'proyecto_retail'

    model-paths: ["models"]

    models:
      proyecto_retail:
        staging:
          +materialized: ...
        marts:
          +materialized: ...
    ```

    Comprueba la conexión con `dbt debug`.

2. Declara las seis tablas como fuentes y crea sus modelos de `staging`, a partir de los de los apuntes. En el fichero de fuentes, la base de datos es ahora `retail_elt`. Además, corrige aquí el tipo de los tres importes, que *dlt* ha cargado como `DOUBLE`, y conviértelos a `DECIMAL(10,2)`. ¿Por qué se hace en esta capa y no en `fact_ventas`?

3. Crea las dimensiones, el hecho y el *mart* `ingresos_por_departamento`, y ejecuta el proyecto:

    ```bash
    dbt run
    ```

    Desde un cuaderno nuevo, `/workspace/notebooks/sesion-06.ipynb`, compara el informe con la referencia:

    ```python
    import duckdb

    PROYECTO = "/workspace/notebooks/proyecto"
    con = duckdb.connect(f"{PROYECTO}/retail_elt.duckdb", read_only=True)

    con.sql(f"""
        SELECT departamento, ingresos FROM ingresos_por_departamento
        EXCEPT
        FROM '{PROYECTO}/referencia.parquet'
    """).show()
    con.close()
    ```

    Con el modelo de los apuntes no coincide ningún departamento. Busca qué ha contado cada uno como ingreso y adapta el modelo a la definición que escribiste en la ficha en la sesión 2.

    !!! tip "Cierra la conexión"
        *DuckDB* no permite que *dbt* escriba mientras otro proceso tiene abierto el fichero. Termina cada consulta del cuaderno con `con.close()`.

4. Describe `fact_ventas` en `models/marts/_marts_models.yml`, con su grano, y declara al menos cuatro pruebas: que su clave no se repite, que no tiene nulos, que cada producto existe en la dimensión y que no aparecen estados desconocidos. Ejecútalas:

    ```bash
    dbt test
    ```

5. Llega una venta con un producto que no está en el catálogo. Añádela en *MySQL*, desde un terminal de tu equipo:

    ```bash
    docker compose exec mysql-retail mysql -u iabd -piabd retail_db
    ```

    ```sql
    INSERT INTO order_items (order_item_order_id, order_item_product_id,
        order_item_quantity, order_item_subtotal, order_item_product_price)
    VALUES (1, 9999, 1, 100, 100);
    ```

    Carga los datos con `carga.py`, desde la carpeta `/workspace/notebooks/proyecto`. Antes de ejecutar *dbt*, cuenta las filas de `stg_order_items` y de `fact_ventas`. ¿Por qué no coinciden?

    Vuelve a la carpeta del proyecto de *dbt*, ejecuta `dbt run` y `dbt test`, y repite la comparación con la referencia. ¿Dónde está la venta nueva? ¿Te ha avisado alguna prueba?

6. Borra la línea en *MySQL*, repite la carga y la transformación, y comprueba que vuelves a la referencia:

    ```sql
    DELETE FROM order_items WHERE order_item_product_id = 9999;
    ```

7. Genera la documentación y ábrela en <http://localhost:8081>. Localiza en el grafo el camino que va desde la tabla `order_items` hasta el informe. ¿Qué modelos habría que reconstruir si cambiara `stg_products`? Para detener el servidor, pulsa ++ctrl+c++:

    ```bash
    dbt docs generate
    dbt docs serve --host 0.0.0.0 --port 8080
    ```

8. Amplía la ficha del origen en una celda *Markdown*:
    - Qué órdenes hay que lanzar ahora para actualizar el informe, y en qué orden. Compáralas con los pasos que anotaste en la sesión 4.
    - Qué ocurre si falla la carga y nadie se da cuenta antes de lanzar *dbt*. Lo resolveremos en la sesión 7 con *Airflow*.

!!! abstract "Para ir más allá"
    - Añade al informe una columna `cobrado`, con los ingresos de los pedidos en estado `COMPLETE` y `CLOSED`, sin perder la de `ingresos`. Documenta la diferencia entre las dos.
    - Averigua con `dbt ls` qué modelos dependen de `stg_products` y reconstruye solo esos.

!!! example "¿Y con IA? (opcional, 15-20 min)"
    Pide a un asistente las pruebas de `fact_ventas` y comprueba si ha entendido cuál es el grano. Está en la cápsula [Pruebas de dbt escritas por un asistente](../ia/sesion-06.md).

## En tu aula

!!! tip "Traslado al aula"
    - RA y CE: RABDA.1 (CEBDA.1d y CEBDA.1e) y RABDA.5 (CEBDA.5b y CEBDA.5d).
    - Secuenciación: con el alumnado, la sesión completa ocupa unas 4 h. Conviene que antes hayan construido la estrella a mano, como en la sesión 3, para que reconozcan el SQL y se centren en lo que añade *dbt*. Si hay que recortar, el caso 2 puede quedar como ampliación.
    - Actividades para el alumnado: las de [Transformación con dbt](https://aitor-medrano.github.io/iabd/de/dbt.html#actividades). La primera pide completar los tres casos, así que cuenta con ese tiempo. La cuarta, documentar y probar las devoluciones, sirve para comprobar si han entendido el grano.

    Errores típicos:

    - Escribir el nombre de la tabla en lugar de `ref()`. El modelo funciona, pero *dbt* pierde la dependencia y puede ejecutarlo antes de tiempo.
    - Combinar tablas o filtrar por reglas de negocio en `staging`.
    - Tener un cuaderno conectado a la base de datos y que `dbt run` falle por el bloqueo.
    - Declarar `unique` sobre `pedido_id`, cuando el grano es la línea de pedido.
    - Cambiar la prueba que falla para que pase, sin averiguar la causa.

    Para cerrar la semana 3, elige una de las actividades de estas dos sesiones, adáptala a tu módulo y anota qué RA y CE evaluarías con ella.
