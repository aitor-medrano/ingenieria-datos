---
title: "¿Y con IA? 1. Qué datos puedo darle a un asistente"
description: "Cápsula opcional de 15-20 minutos para la sesión 1 del curso de ingeniería de datos para profesorado"
---

# Qué datos puedo darle a un asistente

Lectura extra de la [sesión 1](../sesiones/sesion-01.md), de entre 15 y 20 minutos. Ninguna sesión depende de ella.

Necesitas un asistente de IA, el que prefieras. Trabajaremos en el cuaderno de la sesión 1, con el fichero de clientes.

## Qué se hace hoy

Los modelos de lenguaje ya no aparecen solo al final del ciclo, en forma de chatbot. Generan datos de prueba, extraen información de documentos durante la ingesta, escriben transformaciones y consultan los datos en nombre de una persona. Los apuntes recogen un ejemplo de cada fase en [LLMs everywhere](https://aitor-medrano.github.io/iabd/de/ciclo.html#llms-everywhere).

Esto abre una pregunta que conviene resolver desde el primer día: qué datos podemos enviar a un asistente. Para pedir ayuda con el código casi nunca necesita las filas. Le basta con el esquema.

## Pruébalo

Obtén el esquema del fichero de clientes:

```python
import duckdb

ORIGEN = "/sample-data/retail_db"
con = duckdb.connect()
con.sql(f"DESCRIBE FROM '{ORIGEN}/retail_db_customers.csv'").show()
```

Pégalo en tu asistente (*Claude*, *ChatGPT*, *Gemini*, ...), sin ninguna fila, junto con esta petición:

```text
Este es el esquema de una tabla de clientes. Quiero compartirla con otro
departamento para analizar las ventas por zona. Clasifica cada columna como
identificador directo, identificador indirecto o dato no personal, y propón
qué hacer con cada una. Justifica cada decisión.
```

Compara su propuesta con lo que has anotado en la ficha del origen.

## Qué revisar

- ¿Llama anonimizar a lo que es seudonimizar? Aplicar un *hash* al identificador no convierte el dato en anónimo.
- ¿Propone un *hash* sin *salt*? Los identificadores son números consecutivos, así que basta con probarlos todos para deshacerlo, como se demuestra en [los apuntes](https://aitor-medrano.github.io/iabd/de/formatos.html#seudonimizar-al-exportar).
- ¿Trata el código postal como identificador indirecto? En nuestros datos hay tres códigos postales con un único cliente:

    ```python
    con.sql(f"""
        SELECT customer_zipcode, count(*) AS total
        FROM '{ORIGEN}/retail_db_customers.csv'
        GROUP BY ALL
        HAVING total = 1
    """).show()
    ```
