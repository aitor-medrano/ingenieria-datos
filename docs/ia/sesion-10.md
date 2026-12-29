---
title: "¿Y con IA? 10. Un agente que construye el pipeline"
description: "Cápsula opcional de 15-20 minutos para la sesión 10 del curso de ingeniería de datos para profesorado"
---

# Un agente que construye el pipeline

Lectura extra de la [sesión 10](../sesiones/sesion-10.md), de entre 15 y 20 minutos. Ninguna sesión depende de ella.

Necesitas un asistente de IA, el que prefieras. Para ejecutar el código, usa el entorno de Spark de la sesión 10.

## Qué se hace hoy

Las plataformas de datos incorporan agentes que construyen un *pipeline* completo a partir de una descripción. En Databricks, [Genie Code](https://docs.databricks.com/aws/en/ldp/de-agent) busca las tablas, propone un plan, escribe el código, lo ejecuta y corrige los errores. Pide permiso antes de ejecutar y trabaja con los permisos de la persona que lo usa.

Un agente corrige lo que falla. El problema está en lo que termina bien con un resultado incorrecto.

## Pruébalo

```text
Escribe un pipeline medallion en PySpark con los CSV de una tienda: orders,
order_items, products, categories y departments. En silver, limpia los datos.
En gold, calcula los ingresos por departamento.
```

La petición es ambigua a propósito: no dice qué significa «limpiar». Antes de ejecutar el código, apunta qué ha decidido el asistente por su cuenta.

## Qué revisar

- ¿Limpia los nulos con `dropna()`? En el CSV de productos, la descripción está vacía en todas las filas:

    ```python
    products.count(), products.dropna().count()
    # (1345, 0)
    ```

    Silver se queda sin productos y gold sin departamentos, pero el *pipeline* termina sin errores. Hay que indicar qué columnas son obligatorias.

- ¿Qué hace con las filas que no pasan la limpieza? Si las descarta sin guardarlas, nadie sabrá cuántas faltan. Los apuntes las envían a una [tabla de cuarentena](https://aitor-medrano.github.io/iabd/spark/medallion.html#la-cuarentena).
- ¿Ha filtrado pedidos por su estado en silver? Decidir qué cuenta como venta es una regla de negocio y corresponde a gold. Si se aplica antes, silver ya no sirve para analizar las cancelaciones.
- ¿Repetir la carga duplica las filas de bronze?
- ¿Comprueba el total antes de publicar? Los ingresos de gold deben coincidir con los de silver. Sin filtrar por estado, son 34.322.619,93.

Para terminar, reescribe la petición con el [contrato de cada capa](https://aitor-medrano.github.io/iabd/spark/medallion.html#el-contrato-de-cada-capa): qué guarda, cómo se escribe y qué se comprueba. Compara el resultado con el primero. La diferencia entre las dos peticiones es el trabajo que sigue haciendo una persona.
