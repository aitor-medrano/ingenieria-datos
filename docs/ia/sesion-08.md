---
title: "¿Y con IA? 8. Qué permisos le doy a un agente"
description: "Cápsula opcional de 15-20 minutos para la sesión 8 del curso de ingeniería de datos para profesorado"
---

# Qué permisos le doy a un agente

Lectura extra de la [sesión 8](../sesiones/sesion-08.md), de entre 15 y 20 minutos. Ninguna sesión depende de ella.

Necesitas un asistente de IA, el que prefieras. No hay que arrancar ningún contenedor.

## Qué se hace hoy

Un agente puede explorar un *lakehouse* a través de su catálogo: qué tablas hay, qué columnas tienen y cuándo cambiaron. Apache Polaris tiene un [servidor MCP](https://github.com/apache/polaris-tools/tree/main/mcp-server) para ello. Con él, el agente puede listar tablas, pero también crearlas, borrarlas y conceder permisos.

Pedirle en el *prompt* que no borre nada no es un control de acceso. Lo que puede hacer lo decide la identidad con la que se conecta. En nuestro *stack* todos los motores usan `root`, así que un agente con esas credenciales podría borrar cualquier tabla.

## Pruébalo

Repasa antes la [cadena de permisos de Polaris](https://aitor-medrano.github.io/iabd/de/lakehouse-iceberg.html#apache-polaris), del privilegio al *principal*. Después, pide:

```text
Tengo un catálogo Iceberg en Apache Polaris llamado iabd, con los namespaces
bronze, silver y gold. Quiero que un agente de IA responda preguntas sobre las
tablas de gold y no pueda hacer nada más. Indica qué principal, qué roles y qué
privilegios creo, y sobre qué recurso concedo cada privilegio.
```

## Qué revisar

- ¿Ha creado un *principal* para el agente o reutiliza `root`? Con uno propio podemos retirarle el acceso sin afectar al resto.
- ¿Qué privilegio concede y dónde? `CATALOG_MANAGE_CONTENT` es una respuesta cómoda y excesiva. Lo hemos comprobado con Polaris 1.9.0:

    | El agente intenta... | `TABLE_READ_DATA` sobre `gold` | `CATALOG_MANAGE_CONTENT` sobre el catálogo |
    | --- | --- | --- |
    | Leer una tabla de gold | Sí | Sí |
    | Leer una tabla de silver | No | Sí |
    | Añadir filas en gold | No | Sí |
    | Borrar una tabla de gold | No | Sí |

- ¿Se ha inventado algún privilegio? Busca cada nombre en la [documentación de Polaris](https://polaris.apache.org/releases/1.7.0/managing-security/access-control/).
- ¿Ha preguntado cómo se accede a los ficheros? En nuestro *stack*, los permisos de Polaris protegen el catálogo, pero no el almacén. Si el agente tiene las claves de MinIO, puede leer los ficheros sin pasar por Polaris.
- ¿Los datos de gold se pueden enviar al proveedor del modelo? Un permiso de lectura también permite sacar los datos de la organización.
