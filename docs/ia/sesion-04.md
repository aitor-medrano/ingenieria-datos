---
title: "¿Y con IA? 4. Organizar el lago con ayuda de un asistente"
description: "Cápsula opcional de 15-20 minutos para la sesión 4 del curso de ingeniería de datos para profesorado"
---

# Organizar el lago con ayuda de un asistente

Lectura extra de la [sesión 4](../sesiones/sesion-04.md), de entre 15 y 20 minutos. Ninguna sesión depende de ella.

Necesitas un asistente de IA, el que prefieras. No hay que arrancar ningún contenedor.

## Qué se hace hoy

Un almacén de objetos guarda cualquier contenido, así que los documentos, las imágenes y los audios que usa una aplicación de IA pueden vivir junto a los datos tabulares. También sus *embeddings*, los vectores que representan el significado de cada texto. [S3 Vectors](https://docs.aws.amazon.com/AmazonS3/latest/userguide/s3-vectors.html), disponible en AWS desde diciembre de 2025, permite guardarlos y buscarlos en el propio almacén, sin una base de datos vectorial aparte.

Además, un asistente ayuda a decidir cómo organizar esos ficheros. Conviene darle el tamaño de los datos y las consultas que se van a hacer, porque sin ellos suele contestar con una receta general.

## Pruébalo

```text
Tengo una tabla de pedidos con 68.883 filas de un año: order_id, order_date,
order_customer_id y order_status. Voy a guardarla en Parquet en un almacén
compatible con S3 y consultarla con DuckDB, casi siempre por rango de fechas.
¿Cómo la particiono? Escribe la sentencia COPY.
```

Repite la petición sin decirle el número de filas y compara las dos respuestas.

## Qué revisar

- ¿Ha propuesto particionar por día? Con estos datos quedan 364 ficheros que ocupan casi el doble que uno solo:

    | Organización | Ficheros | Tamaño |
    | --- | --- | --- |
    | Sin particionar | 1 | 494 KB |
    | Por año y mes | 13 | 591 KB |
    | Por día | 364 | 899 KB |

- ¿Se ha planteado no particionar? Con 68.883 filas y medio megabyte, un único fichero es una respuesta razonable.
- ¿Ha escrito las credenciales en el código? Pídele que las lea del entorno.
- ¿Avisa de que hay que filtrar por la columna de partición para aprovecharla?
