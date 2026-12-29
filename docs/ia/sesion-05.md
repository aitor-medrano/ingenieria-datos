---
title: "¿Y con IA? 5. Un pipeline de dlt escrito por un asistente"
description: "Cápsula opcional de 15-20 minutos para la sesión 5 del curso de ingeniería de datos para profesorado"
---

# Un pipeline de dlt escrito por un asistente

Lectura extra de la [sesión 5](../sesiones/sesion-05.md), de entre 15 y 20 minutos. Ninguna sesión depende de ella.

Necesitas un asistente de IA, el que prefieras. Para ejecutar el código, arranca la receta `fuentes`, que incluye MySQL y `lab`.

## Qué se hace hoy

Un asistente escribe un *pipeline* de dlt en segundos, porque es código muy repetitivo. Conoce la librería, pero no sabe qué tablas has cargado ni con qué tipos. dltHub publica un [servidor MCP](https://pypi.org/project/dlt-mcp/) que le da esa información: los *pipelines* que has ejecutado, el esquema de cada tabla y el último valor del cursor incremental. Para cargar una API desde cero, ofrece también un [conjunto de guías para asistentes](https://dlthub.com/docs/hub/features/ai).

El trabajo se desplaza de escribir el código a comprobar que la carga hace lo que necesitamos.

## Pruébalo

No hace falta instalar el servidor MCP. Copia esta petición en tu asistente:

```text
Escribe un pipeline de dlt que cargue las tablas orders y order_items de una
base de datos MySQL en DuckDB. La primera ejecución debe traer todas las filas
y las siguientes, solo lo que haya cambiado. Las credenciales no deben
aparecer en el código. Explica qué cursor y qué write_disposition has elegido.
```

Antes de ejecutarlo, busca en el código qué columna ha elegido como cursor.

## Qué revisar

- ¿Ha avisado de que las tablas no tienen una fecha de modificación? Con `order_id` o `order_date` como cursor solo llegan los pedidos nuevos. Compruébalo: ejecuta el *pipeline*, cambia el estado de un pedido en MySQL y vuelve a ejecutarlo.

    ```sql
    UPDATE orders SET order_status = 'COMPLETE' WHERE order_id = 2;
    ```

    La segunda carga termina sin errores, pero en DuckDB el pedido 2 sigue en `PENDING_PAYMENT`. Al acabar, devuélvelo a su estado original en MySQL.

- ¿Cree que `merge` lo resuelve? Con `merge` se actualizan las filas que llegan, y esta no llega. Los apuntes explican [qué debe cumplir el cursor](https://aitor-medrano.github.io/iabd/de/dlt.html#cargando-varias-tablas).
- ¿Con qué tipo han llegado los importes? En MySQL son `FLOAT` y dlt los carga como `DOUBLE`. Hay que convertirlos a `DECIMAL(10,2)`, como hicimos en la sesión 2.
- ¿Ha dejado la contraseña en el código o en un fichero que se subirá al repositorio?
