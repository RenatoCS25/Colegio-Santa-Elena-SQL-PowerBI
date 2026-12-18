# Análisis de Morosidad y Gestión de Cobranza | Colegio Santa Elena

**SQL Server · Power BI · Power Query · DAX**

Proyecto académico de análisis de datos desarrollado con información simulada de una institución educativa privada de Lima, Perú.

**Periodo analizado:** marzo–septiembre de 2026  
**Fecha de corte:** 24 de octubre de 2026  
**Área de negocio:** Administración y Tesorería

## 1. Descripción del proyecto

El proyecto tiene como objetivo analizar el comportamiento de pago de las pensiones escolares, identificar los principales factores de morosidad y proponer acciones que permitan mejorar la gestión de cobranza.

Para ello, se desarrolló una base de datos relacional en SQL Server y un dashboard interactivo en Power BI, integrando análisis financiero, evolución temporal y seguimiento de familias deudoras.

## 2. Objetivos

- Medir la tasa de morosidad y el porcentaje de recaudación.
- Identificar los meses y niveles educativos con mayores problemas de pago.
- Analizar la concentración de deuda por apoderado.
- Evaluar los resultados registrados de las gestiones de cobranza por canal.
- Identificar pensiones sin seguimiento y priorizar acciones de recuperación.

## 3. Tecnologías utilizadas

| Herramienta | Aplicación |
|---|---|
| SQL Server | Diseño de base de datos, consultas, vistas y procedimientos almacenados. |
| Power BI | Desarrollo de dashboards e indicadores interactivos. |
| Power Query | Importación y preparación de datos. |
| DAX | Construcción de medidas e indicadores. |

## 4. Modelo de datos

La base de datos `ColegioSantaElena` está compuesta por siete tablas relacionadas:

- `Seccion`: niveles, grados y pensiones mensuales.
- `Apoderado`: responsables del pago.
- `Alumno`: información de estudiantes.
- `Matricula`: inscripción de alumnos.
- `Cuota`: obligaciones de pago.
- `Pago`: pagos realizados, incluidos abonos parciales.
- `Gestion_Cobranza`: contactos realizados y resultados de cobranza.

Se implementaron claves primarias, claves foráneas y restricciones para mantener la integridad de los datos.

### Desarrollo SQL

**Vistas**
- `vw_PensionesVencidas`: consolida las pensiones vencidas, pagos y saldos.
- `vw_DeudaPorApoderado`: agrupa la deuda por familia.

**Procedimientos almacenados**
- `sp_ReporteMorosidad`: reporte por mes y nivel educativo.
- `sp_CarteraPrioritaria`: identificación de familias prioritarias y acciones sugeridas.
- `sp_RegistrarPago`: ejemplo de registro transaccional de pagos.

**Técnicas utilizadas:** JOIN, CTE, GROUP BY, funciones de ventana, LAG, RANK, PIVOT, ROLLUP y OUTER APPLY.

## 5. Resultados principales

| Indicador | Resultado |
|---|---:|
| Pensiones vencidas | 420 |
| Pensiones impagas | 163 |
| Tasa de morosidad | 38,8 % |
| Recaudación esperada | S/ 343 805,00 |
| Recaudación cobrada | S/ 223 167,50 |
| Porcentaje de recaudación | 64,9 % |
| Deuda pendiente | S/ 120 637,50 |
| Pensiones sin gestión de cobranza | 69 |
| Deuda asociada a pensiones sin gestión | S/ 51 188,75 |

## 6. Dashboard en Power BI

Se desarrolló un dashboard interactivo de dos páginas.

### Resumen ejecutivo

<img width="1205" height="748" alt="Screenshot 2026-12-17 211442" src="https://github.com/user-attachments/assets/8b5389d5-bac0-4d1f-9169-bf0c1856436a" />

Presenta indicadores generales, evolución mensual de la morosidad, recaudación esperada frente a cobrada y deuda pendiente por mes.

### Gestión de cobranza

<img width="1209" height="748" alt="Screenshot 2026-12-17 211500" src="https://github.com/user-attachments/assets/aa422bf5-9904-4336-a4ae-0ef1eff55592" />

Incluye concentración de deuda en las diez familias principales, resultados de las gestiones por canal, pensiones sin seguimiento y prioridades de cobranza para Tesorería.

Ambas páginas incorporan filtros por mes de pensión y nivel educativo.

## 7. Principales hallazgos

**Incremento de morosidad:** agosto y septiembre presentaron las mayores tasas de morosidad, con 60,0 % y 56,7 %, respectivamente.

**Concentración de deuda:** las diez familias con mayor deuda reunieron el 52,1 % del saldo pendiente.

**Pensiones sin seguimiento:** se identificaron 69 pensiones sin gestión de cobranza, equivalentes a S/ 51 188,75.

**Resultados por canal:** WhatsApp registró un 57,5 % de gestiones con resultado «Pagó», las llamadas un 49,1 % y el correo un 6,1 %. Estos porcentajes corresponden a resultados registrados, no a una medición causal del efecto de cada canal.

## 8. Recomendaciones

1. Priorizar la gestión de las familias con mayor deuda acumulada.
2. Implementar seguimiento a las pensiones vencidas sin contacto registrado.
3. Reforzar las acciones preventivas antes de los meses con mayor morosidad.
4. Evaluar la combinación de WhatsApp y llamadas para mejorar los resultados de cobranza.
5. Mantener indicadores periódicos que faciliten el seguimiento de Tesorería.

## 9. Archivos del repositorio

- `01_Crear_Base_ColegioSantaElena (1).sql`: crea la base de datos, las tablas y carga los datos simulados.
- `02_Reportes_ColegioSantaElena (1).sql`: contiene consultas, análisis, vistas y procedimientos almacenados.
- `SantaElena.pbix`: dashboard desarrollado en Power BI.

### Reproducción del análisis

1. Abrir SQL Server Management Studio y conectarse a una instancia de SQL Server.
2. Ejecutar el primer script para crear y poblar la base de datos.
3. Ejecutar el segundo script para generar las vistas, procedimientos y reportes.
4. Abrir `SantaElena.pbix` en Power BI Desktop.
5. Configurar la conexión del archivo para utilizar la instancia local donde se creó `ColegioSantaElena`.
6. Actualizar los datos y comprobar los indicadores.

**Advertencia:** el primer script elimina y recrea la base `ColegioSantaElena` si ya existe. Debe ejecutarse únicamente en un entorno de prueba. El procedimiento de registro de pagos es demostrativo y requiere validaciones adicionales antes de utilizarse en producción.

## 10. Alcance y consideraciones

Este proyecto es un caso académico de análisis histórico, no un sistema de cobranza en producción.

Los nombres, DNI, teléfonos, correos y demás registros utilizados son ficticios.

La fecha de corte se mantiene fija para conservar el alcance del estudio. Los resultados corresponden al conjunto de datos simulado y no deben interpretarse como información real de una institución educativa.

---

**Autor:** Renato Cahuana Silva  
**LinkedIn:** https://www.linkedin.com/in/renato-cahuana-silva/  
**GitHub:** https://github.com/RenatoCS25

*Proyecto de portafolio orientado a análisis de datos, SQL Server y Business Intelligence.*
