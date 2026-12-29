---
title: "¿Y con IA? 7. Un DAG escrito por un asistente"
description: "Cápsula opcional de 15-20 minutos para la sesión 7 del curso de ingeniería de datos para profesorado"
---

# Un DAG escrito por un asistente

Lectura extra de la [sesión 7](../sesiones/sesion-07.md), de entre 15 y 20 minutos. Ninguna sesión depende de ella.

Necesitas un asistente de IA, el que prefieras. No hay que arrancar ningún contenedor. Si quieres ejecutar el DAG, usa el entorno de Airflow de la sesión 7.

## Qué se hace hoy

La IA aparece en la orquestación de dos formas. La primera es escribir los DAG, que siguen una estructura muy repetida. La segunda es ejecutar modelos dentro de ellos. Airflow tiene un [proveedor oficial](https://airflow.apache.org/blog/common-ai-provider/) con tareas que llaman a un modelo, por ejemplo para clasificar textos o comparar esquemas. Una de sus opciones detiene el DAG hasta que una persona aprueba la respuesta.

Esa pausa tiene sentido cuando el siguiente paso no se puede deshacer, como publicar un informe o borrar datos. Para comprobar una regla que ya conocemos, como que no haya importes negativos, basta con una prueba de calidad: es más barata y siempre responde lo mismo.

## Pruébalo

```text
Escribe un DAG de Airflow que cada día cargue en DuckDB los pedidos de ese día
desde un fichero CSV, ejecute las pruebas de calidad y publique el resultado.
Debe poder repetirse para fechas pasadas.
```

No le digas qué versión de Airflow usas y observa si te lo pregunta.

## Qué revisar

- ¿Es código de Airflow 2? Los modelos han visto muchos ejemplos antiguos. En la versión del *stack* (3.4.0) ocurre esto:

    | Código | Resultado |
    | --- | --- |
    | `schedule_interval="@daily"` | Error: el parámetro ya no existe, ahora es `schedule` |
    | `from airflow.utils.dates import days_ago` | Error al importar |
    | `from airflow.operators.dummy import DummyOperator` | Error al importar |
    | `from airflow.operators.bash import BashOperator` | Funciona, pero avisa de que está obsoleto |

- ¿Qué fecha usa para elegir los pedidos? Con `date.today()`, repetir los días 25, 26 y 27 de julio de 2013 termina sin errores y no carga ningún pedido. Hay que usar la [fecha lógica](https://aitor-medrano.github.io/iabd/de/airflow.html#programacion-y-fecha-logica) de la ejecución.
- ¿Qué ocurre si el mismo día se ejecuta dos veces? En esos tres días hay 614 pedidos. Si la tarea solo añade filas y repetimos el día 27, quedan 816. Pregúntale cómo consigue que la carga sea [idempotente](https://aitor-medrano.github.io/iabd/de/airflow.html#idempotencia).
- ¿La publicación depende de las pruebas? Si las dos tareas salen de la carga en paralelo, los datos se publican aunque las pruebas fallen.

Cuando termines, repite la petición indicando la versión de Airflow y pidiendo que la carga sea idempotente. Compara los dos DAG.
