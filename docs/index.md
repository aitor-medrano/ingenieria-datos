---
title: Ingeniería de Datos para Profesorado
description: Este curso está diseñado para el profesorado de los cursos de especialización en Inteligencia Artificial y Big Data y en Aprendizaje automático, y tiene como objetivo que el profesorado adquiera los conocimientos necesarios para poder trasladar los contenidos de ingeniería de datos al aula.
---

# Ingeniería de Datos para Profesorado

Este curso está diseñado para el profesorado de los cursos de especialización en *Inteligencia Artificial y Big Data* y en *Aprendizaje automático*, y tiene como objetivo que el profesorado adquiera los conocimientos necesarios para poder trasladar los contenidos de ingeniería de datos al aula.

Este sitio es la guía del curso. Cada sesión tiene una hoja de ruta con sus ideas clave, la receta del *stack* que hay que arrancar, qué leer de los [apuntes de IABD](https://aitor-medrano.github.io/iabd/), la actividad de la sesión y cómo trasladarla al aula. Los contenidos completos están en los apuntes, y aquí solo se enlazan.

Cada página de apuntes está organizada de la misma manera: explicaciones con ejemplos guiados o casos de uso que van desarrollando la tecnología de forma progresiva, un apartado de FAQ para autoevaluar los conocimientos y un apartado de actividades para practicar. Las sesiones de los apuntes están pensadas para utilizarse en el aula con el alumnado, y por tanto, son más extensas de lo que vamos a cubrir en cada sesión de este curso.

Por ello, en cada sesión, se enlazan los apartados de los apuntes que se van a cubrir, aunque siempre que se pueda, conviene leerlos todos para tener una visión completa de la sesión y del curso.

Finalmente, cada sesión tiene una cápsula opcional, *¿Y con IA?*, de 15-20 minutos, que plantea qué uso se puede hacer con *IA* de lo que se ha visto en ella. No cuenta en la duración de la sesión. Están reunidas en su propio apartado del menú, y pueden servir de inspiración para trasladar los contenidos del curso al aula.

## Objetivos

1.  Levantar, mantener y reiniciar el stack *Docker* del curso, y resolver sus fallos típicos en el aula.
2.  Construir un pipeline ELT completo (*dlt* → *dbt* → *Airflow*) sobre *retail_db*, con *DuckDB* y almacenamiento de objetos en *Silo / MinIO*.
3.  Diseñar un esquema en estrella y reconstruirlo de forma industrializada y con tests.
4.  Argumentar cuándo compensa Spark frente a *DuckDB* y reescribir una transformación en *PySpark*.
5.  Explicar la arquitectura medallion con *Iceberg* y un catálogo REST (*Polaris*) y situar *Kafka* y el streaming en el ecosistema.
6.  Incorporar gobernanza, observabilidad y coste como parte del diseño, no como un añadido final.

## El ciclo del dato
 
Durante el curso construiremos este recorrido completo. En ELT cargamos primero los datos en crudo con *dlt*, después los transformamos con *dbt* y, por último, los comprobamos. *Airflow* encadena y programa los tres pasos. En las últimas sesiones repetimos el recorrido con *Iceberg* y *Spark*.

<figure markdown="1">
  <picture>
    <source media="(max-width: 600px)" srcset="images/01portada-ciclo-dato-movil.svg">
    <img src="images/01portada-ciclo-dato.svg" alt="Ciclo del dato del curso: orígenes, ingesta con dlt, almacenamiento, transformación con dbt, calidad y análisis con DuckDB, orquestado con Airflow y repetido con Iceberg y Spark">
  </picture>
  <figcaption>El ciclo del dato y la sesión en la que se trabaja cada parte</figcaption>
</figure>

## Organización

El curso tiene una duración de 35 h, repartidas en cinco semanas con una carga estimada de 6 h, repartidas en dos sesiones de 3 h, y una última semana de 5 h para resolver dudas y terminar el proyecto del curso (el cual se desarrollará a lo largo de las sesiones).

<div class="grid cards" markdown>

-   :lucide-container: Semana 1 · 1-5 feb

    ---

    [1. Stack, ciclo de vida y formatos](sesiones/sesion-01.md)

    [2. SQL analítico con DuckDB](sesiones/sesion-02.md)

-   :lucide-star: Semana 2 · 8-12 feb

    ---

    [3. Modelado dimensional](sesiones/sesion-03.md)

    [4. Almacenamiento de objetos](sesiones/sesion-04.md)

-   :lucide-workflow: Semana 3 · 15-19 feb

    ---

    [5. Extracción y carga con dlt](sesiones/sesion-05.md)

    [6. Transformación con dbt](sesiones/sesion-06.md)

-   :lucide-snowflake: Semana 4 · 22-26 feb

    ---

    [7. Calidad y orquestación con Airflow](sesiones/sesion-07.md)

    [8. Lakehouse con Iceberg](sesiones/sesion-08.md)

-   :lucide-zap: Semana 5 · 1-5 mar

    ---

    [9. Spark: fundamentos, DataFrames y fuentes](sesiones/sesion-09.md)

    [10. Medallion con Spark](sesiones/sesion-10.md)

-   :lucide-message-circle-question: Semana 6 · 8-12 mar

    ---

    Dudas y finalización de proyecto (5 h)

    Extra: [Ventas en tiempo real con Kafka](extras/kafka.md)

</div>

## Requisitos

- *Docker Desktop* o *Docker Engine con Compose*, 16 GB de RAM (10-12 GB asignados a Docker) y unos 30 GB libres en disco.
- *SQL* y *Python* a nivel medio, línea de comandos y *Git*.

## Evaluación

Para superar el curso hay que completar un proyecto final, que consiste en construir un pipeline completo de ingesta, transformación y análisis de datos que iremos realizando a lo largo de las diferentes sesiones.

En cada página de apuntes hay un apartado de actividades diseñadas para el alumnado. Estas actividades no son necesarias para la evaluación de este curso, pero son útiles para practicar. Realizar estas actividades durante el curso implica una carga lectiva mucho mayor, y por ello, quedan a disponibilidad del profesorado para que las proponga a su alumnado en el aula.

Durante cada sesión, al final de la misma, se propone la actividad que sí que hay que ir desarrollando para completar el proyecto final.
