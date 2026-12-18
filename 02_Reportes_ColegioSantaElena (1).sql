/* =====================================================================
   COLEGIO SANTA ELENA - PARTE 2 DE 2: REPORTES Y ANALISIS
   ---------------------------------------------------------------------
   Requisito: haber ejecutado una vez la PARTE 1 (01_Crear_Base_...).
   Este archivo NO borra ni crea la base: solo consulta, crea las vistas
   y los procedimientos. Ejecuta bloque por bloque (selecciona y F5).
   ===================================================================== */

USE ColegioSantaElena;
GO

/* ---------------------------------------------------------------------
   4. CONSULTAS DE VERIFICACIÓN
   --------------------------------------------------------------------- */

-- Cantidad de registros por tabla (todas deben tener 20 o más)
SELECT 'Seccion' AS Tabla, COUNT(*) AS Registros FROM Seccion
UNION ALL SELECT 'Apoderado', COUNT(*) FROM Apoderado
UNION ALL SELECT 'Alumno',    COUNT(*) FROM Alumno
UNION ALL SELECT 'Matricula', COUNT(*) FROM Matricula
UNION ALL SELECT 'Cuota',     COUNT(*) FROM Cuota
UNION ALL SELECT 'Pago',      COUNT(*) FROM Pago
UNION ALL SELECT 'Gestion_Cobranza', COUNT(*) FROM Gestion_Cobranza;
GO

-- Cuotas por estado: cuántas están pagadas, pendientes y vencidas
SELECT Estado, COUNT(*) AS Cuotas, SUM(Monto) AS Monto_Total
FROM Cuota
GROUP BY Estado;
GO

/* =====================================================================
   5. ANÁLISIS DE LA MOROSIDAD
   Cada bloque responde a uno de los indicadores del proyecto. Debajo de
   cada consulta se anota qué muestra el resultado y qué significa para
   el colegio.

   Fecha de corte: 24/10/2026. Se escribe fija en la vista base (y no con
   GETDATE()) porque los datos son de prueba; así los resultados no
   cambian según el día en que se ejecute el script.
   ===================================================================== */

/* ---------------------------------------------------------------------
   5.1 VISTA BASE: vw_PensionesVencidas
   Junta en una sola tabla virtual todo lo que se necesita para analizar
   cada pensión ya vencida: nivel, alumno, apoderado, cuánto se pagó,
   cuánto falta y la fecha del último pago.
   Solo considera pensiones (no la matrícula) con vencimiento anterior a
   la fecha de corte, es decir, de marzo a septiembre.
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW vw_PensionesVencidas
AS
SELECT
    c.Id_Cuota,
    c.Mes,
    c.Monto,
    c.Estado,
    c.Fecha_Vencimiento,
    s.Nivel,
    s.Grado,
    s.Letra,
    al.Id_Alumno,
    al.Nombres                        AS Alumno,
    a.Id_Apoderado,
    a.Nombres                         AS Apoderado,
    a.Telefono,
    ISNULL(p.Total_Pagado, 0)         AS Monto_Pagado,
    c.Monto - ISNULL(p.Total_Pagado, 0) AS Saldo,
    p.Ultimo_Pago
FROM Cuota c
INNER JOIN Matricula m ON m.Id_Matricula = c.Id_Matricula
INNER JOIN Seccion   s ON s.Id_Seccion   = m.Id_Seccion
INNER JOIN Alumno   al ON al.Id_Alumno   = m.Id_Alumno
INNER JOIN Apoderado a ON a.Id_Apoderado = al.Id_Apoderado
LEFT JOIN (   -- Una cuota puede tener varios pagos: se suman antes de unir
    SELECT Id_Cuota,
           SUM(Monto_Pagado) AS Total_Pagado,
           MAX(Fecha_Pago)   AS Ultimo_Pago
    FROM Pago
    GROUP BY Id_Cuota
) p ON p.Id_Cuota = c.Id_Cuota
WHERE c.Concepto = N'Pensión'
  AND c.Fecha_Vencimiento < '2026-10-24';
GO

/* ---------------------------------------------------------------------
   5.2 INDICADOR 1: TASA DE MOROSIDAD GENERAL (agrupación)
   --------------------------------------------------------------------- */
SELECT
    COUNT(*) AS Pensiones_Vencidas_a_la_Fecha,
    SUM(CASE WHEN Estado = N'Vencida' THEN 1 ELSE 0 END) AS Pensiones_Impagas,
    CAST(100.0 * SUM(CASE WHEN Estado = N'Vencida' THEN 1 ELSE 0 END) / COUNT(*)
         AS DECIMAL(5,1)) AS Tasa_Morosidad_Pct,
    SUM(Monto)        AS Monto_Esperado,
    SUM(Monto_Pagado) AS Monto_Cobrado,
    SUM(Saldo)        AS Saldo_Por_Cobrar,
    CAST(100.0 * SUM(Monto_Pagado) / SUM(Monto) AS DECIMAL(5,1)) AS Pct_Cobrado
FROM vw_PensionesVencidas;
GO
/* Lectura: de 420 pensiones que ya vencieron, 163 siguen impagas (38.8 %).
   De S/ 343,805 que se debían cobrar entre marzo y septiembre, solo
   ingresaron S/ 223,167.50 (64.9 %). Faltan S/ 120,637.50. */

/* ---------------------------------------------------------------------
   5.3 INDICADOR 2a: MOROSIDAD POR MES (agrupación + función de ventana LAG)
   LAG trae el valor del mes anterior para ver cuánto sube o baja la
   cantidad de pensiones impagas de un mes a otro.
   --------------------------------------------------------------------- */
WITH PorMes AS (
    SELECT
        Mes,
        COUNT(*) AS Pensiones,
        SUM(CASE WHEN Estado = N'Vencida' THEN 1 ELSE 0 END) AS Impagas,
        SUM(Saldo) AS Saldo
    FROM vw_PensionesVencidas
    GROUP BY Mes
)
SELECT
    CHOOSE(Mes, 'Ene','Feb','Mar','Abr','May','Jun',
                'Jul','Ago','Set','Oct','Nov','Dic') AS Mes_Pension,
    Pensiones,
    Impagas,
    CAST(100.0 * Impagas / Pensiones AS DECIMAL(5,1)) AS Tasa_Pct,
    Saldo,
    Impagas - LAG(Impagas) OVER (ORDER BY Mes) AS Variacion_vs_Mes_Anterior
FROM PorMes
ORDER BY Mes;
GO
/* Lectura: de marzo a julio la morosidad se mantiene entre 28 % y 33 %.
   En agosto se duplica: pasa de 18 a 36 pensiones impagas (+18) y la tasa
   llega a 60 %. Septiembre sigue igual de alto (56.7 %). El problema
   empieza después de las vacaciones de julio. */

/* ---------------------------------------------------------------------
   5.4 INDICADOR 2b: PENSIONES IMPAGAS POR NIVEL Y MES (PIVOT)
   PIVOT convierte los meses en columnas para ver la tabla de un vistazo.
   --------------------------------------------------------------------- */
SELECT
    Nivel,
    [Mar], [Abr], [May], [Jun], [Jul], [Ago], [Set],
    [Mar] + [Abr] + [May] + [Jun] + [Jul] + [Ago] + [Set] AS Total
FROM (
    SELECT
        Nivel,
        CHOOSE(Mes, 'Ene','Feb','Mar','Abr','May','Jun',
                'Jul','Ago','Set','Oct','Nov','Dic') AS Mes_Pension,
        Id_Cuota
    FROM vw_PensionesVencidas
    WHERE Estado = N'Vencida'
) AS Origen
PIVOT (
    COUNT(Id_Cuota)
    FOR Mes_Pension IN ([Mar], [Abr], [May], [Jun], [Jul], [Ago], [Set])
) AS Tabla_Pivot
ORDER BY CASE Nivel WHEN N'Inicial' THEN 1 WHEN N'Primaria' THEN 2 ELSE 3 END;
GO
/* Lectura: el salto de agosto se repite en los tres niveles, así que no
   es un problema de un solo nivel sino del colegio en general. Primaria
   concentra más casos porque tiene más alumnos. */

-- Complemento: tasa de morosidad por nivel
SELECT
    Nivel,
    COUNT(*) AS Pensiones,
    SUM(CASE WHEN Estado = N'Vencida' THEN 1 ELSE 0 END) AS Impagas,
    CAST(100.0 * SUM(CASE WHEN Estado = N'Vencida' THEN 1 ELSE 0 END) / COUNT(*)
         AS DECIMAL(5,1)) AS Tasa_Pct,
    SUM(Saldo) AS Saldo
FROM vw_PensionesVencidas
GROUP BY Nivel
ORDER BY Tasa_Pct DESC;
GO

/* ---------------------------------------------------------------------
   5.5 INDICADOR 3: APODERADOS CON MAYOR DEUDA
   Vista vw_DeudaPorApoderado + funciones de ventana RANK y SUM() OVER.
   El porcentaje acumulado muestra cuánto de la deuda total se explica
   con los primeros apoderados del ranking.
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW vw_DeudaPorApoderado
AS
SELECT
    Id_Apoderado,
    Apoderado,
    Telefono,
    COUNT(*)                  AS Cuotas_Vencidas,
    COUNT(DISTINCT Id_Alumno) AS Hijos_con_Deuda,
    SUM(Saldo)                AS Deuda_Vencida,
    MIN(Fecha_Vencimiento)    AS Debe_Desde
FROM vw_PensionesVencidas
WHERE Estado = N'Vencida'
GROUP BY Id_Apoderado, Apoderado, Telefono;
GO

SELECT
    RANK() OVER (ORDER BY Deuda_Vencida DESC) AS Puesto,
    Apoderado,
    Hijos_con_Deuda,
    Cuotas_Vencidas,
    Deuda_Vencida,
    CAST(100.0 * SUM(Deuda_Vencida) OVER (ORDER BY Deuda_Vencida DESC, Id_Apoderado
                                          ROWS UNBOUNDED PRECEDING)
         / SUM(Deuda_Vencida) OVER () AS DECIMAL(5,1)) AS Pct_Acumulado
FROM vw_DeudaPorApoderado
ORDER BY Deuda_Vencida DESC, Id_Apoderado;
GO
/* Lectura: 36 de los 48 apoderados tienen al menos una pensión vencida,
   pero los 10 primeros del ranking concentran el 52.1 % del saldo.
   Cobrarle a pocas familias resuelve más de la mitad del problema. */

/* ---------------------------------------------------------------------
   5.6 INDICADOR 4: DÍAS PROMEDIO DE ATRASO (agrupación con ROLLUP)
   Solo para pensiones ya pagadas: compara la fecha del último pago con
   la fecha de vencimiento. ROLLUP agrega una fila con el total.
   --------------------------------------------------------------------- */
SELECT
    ISNULL(Nivel, N'Total colegio') AS Nivel,
    COUNT(*) AS Pensiones_Pagadas,
    SUM(CASE WHEN DATEDIFF(DAY, Fecha_Vencimiento, Ultimo_Pago) > 0
             THEN 1 ELSE 0 END) AS Pagadas_con_Atraso,
    CAST(100.0 * SUM(CASE WHEN DATEDIFF(DAY, Fecha_Vencimiento, Ultimo_Pago) > 0
                          THEN 1 ELSE 0 END) / COUNT(*)
         AS DECIMAL(5,1)) AS Pct_con_Atraso,
    CAST(AVG(CASE WHEN DATEDIFF(DAY, Fecha_Vencimiento, Ultimo_Pago) > 0
                  THEN 1.0 * DATEDIFF(DAY, Fecha_Vencimiento, Ultimo_Pago) END)
         AS DECIMAL(5,1)) AS Dias_Promedio_Atraso
FROM vw_PensionesVencidas
WHERE Estado = N'Pagada'
GROUP BY ROLLUP (Nivel)
ORDER BY GROUPING(Nivel), Nivel;
GO
/* Lectura: incluso entre las pensiones que sí se pagaron, más de un
   tercio se pagó tarde, en promedio unos 40 días después del vencimiento.
   El colegio recibe ese dinero con más de un mes de retraso. */

/* ---------------------------------------------------------------------
   5.7 INDICADOR 5: RECAUDACIÓN ESPERADA VS. COBRADA POR MES
   SUM() OVER acumula la brecha mes a mes.
   --------------------------------------------------------------------- */
SELECT
    CHOOSE(Mes, 'Ene','Feb','Mar','Abr','May','Jun',
                'Jul','Ago','Set','Oct','Nov','Dic') AS Mes_Pension,
    SUM(Monto)        AS Esperado,
    SUM(Monto_Pagado) AS Cobrado,
    SUM(Saldo)        AS Brecha,
    CAST(100.0 * SUM(Monto_Pagado) / SUM(Monto) AS DECIMAL(5,1)) AS Pct_Cobrado,
    SUM(SUM(Saldo)) OVER (ORDER BY Mes ROWS UNBOUNDED PRECEDING) AS Brecha_Acumulada
FROM vw_PensionesVencidas
GROUP BY Mes
ORDER BY Mes;
GO
/* Lectura: hasta julio se cobra entre 66 % y 77 % de lo esperado cada
   mes. En agosto y septiembre baja a 43 % y 48 %: solo esos dos meses
   suman más de S/ 53 mil de los S/ 120 mil que faltan. */

/* ---------------------------------------------------------------------
   5.8 INDICADOR 6: EFECTIVIDAD DE LAS GESTIONES DE COBRANZA
   Se considera efectiva una gestión cuando después de ella la familia
   pagó la cuota (Resultado = 'Pagó').
   --------------------------------------------------------------------- */
SELECT
    Canal,
    COUNT(*) AS Gestiones,
    CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,1)) AS Pct_de_Gestiones,
    SUM(CASE WHEN Resultado = N'Pagó' THEN 1 ELSE 0 END) AS Terminaron_en_Pago,
    CAST(100.0 * SUM(CASE WHEN Resultado = N'Pagó' THEN 1 ELSE 0 END) / COUNT(*)
         AS DECIMAL(5,1)) AS Efectividad_Pct
FROM Gestion_Cobranza
GROUP BY Canal
ORDER BY Efectividad_Pct DESC;
GO
/* Lectura: el correo es el canal más usado (más de la mitad de las
   gestiones), pero casi nunca termina en pago (6.1 %). WhatsApp y las
   llamadas logran el pago en cerca de la mitad de los casos. */

-- ¿Cuánta deuda vencida nunca fue gestionada?
SELECT
    COUNT(*)   AS Cuotas_sin_Gestion,
    SUM(v.Saldo) AS Saldo_sin_Gestion,
    CAST(100.0 * SUM(v.Saldo)
         / (SELECT SUM(Saldo) FROM vw_PensionesVencidas WHERE Estado = N'Vencida')
         AS DECIMAL(5,1)) AS Pct_del_Saldo_Vencido
FROM vw_PensionesVencidas v
WHERE v.Estado = N'Vencida'
  AND NOT EXISTS (SELECT 1 FROM Gestion_Cobranza g WHERE g.Id_Cuota = v.Id_Cuota);
GO
/* Lectura: 69 pensiones vencidas (S/ 51,188.75, el 42.4 % del saldo)
   nunca recibieron ni un correo. No hay un seguimiento ordenado. */

/* =====================================================================
   6. PROCEDIMIENTOS ALMACENADOS PARA TESORERÍA
   Dejan listos los reportes para que Tesorería los ejecute cuando lo
   necesite, sin tener que escribir las consultas otra vez.
   ===================================================================== */

/* ---------------------------------------------------------------------
   6.1 sp_ReporteMorosidad: morosidad por mes, de todo el colegio o de
   un nivel en particular.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE sp_ReporteMorosidad
    @Nivel NVARCHAR(20) = NULL   -- NULL = todo el colegio
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        ISNULL(@Nivel, N'Todo el colegio') AS Nivel,
        CHOOSE(Mes, 'Ene','Feb','Mar','Abr','May','Jun',
                'Jul','Ago','Set','Oct','Nov','Dic') AS Mes_Pension,
        COUNT(*) AS Pensiones,
        SUM(CASE WHEN Estado = N'Vencida' THEN 1 ELSE 0 END) AS Impagas,
        CAST(100.0 * SUM(CASE WHEN Estado = N'Vencida' THEN 1 ELSE 0 END) / COUNT(*)
             AS DECIMAL(5,1)) AS Tasa_Pct,
        SUM(Saldo) AS Saldo
    FROM vw_PensionesVencidas
    WHERE @Nivel IS NULL OR Nivel = @Nivel
    GROUP BY Mes
    ORDER BY Mes;
END;
GO

EXEC sp_ReporteMorosidad;                      -- Todo el colegio
EXEC sp_ReporteMorosidad @Nivel = N'Inicial';  -- Solo inicial
GO

/* ---------------------------------------------------------------------
   6.2 sp_CarteraPrioritaria: lista de las familias con más deuda, con
   su teléfono, su última gestión y la acción sugerida. Es la lista de
   trabajo semanal para Tesorería.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE sp_CarteraPrioritaria
    @TopN INT = 10
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP (@TopN)
        RANK() OVER (ORDER BY d.Deuda_Vencida DESC) AS Prioridad,
        d.Apoderado,
        d.Telefono,
        d.Cuotas_Vencidas,
        d.Deuda_Vencida,
        sg.Cuotas_sin_Gestion,
        ug.Fecha_Gestion AS Ultima_Gestion,
        ug.Canal         AS Canal_Ultima_Gestion,
        ug.Resultado     AS Resultado_Ultima_Gestion,
        CASE
            WHEN ug.Fecha_Gestion IS NULL
                THEN N'Primer contacto por WhatsApp'
            WHEN ug.Resultado = N'Compromiso incumplido'
                THEN N'Llamada y propuesta de fraccionamiento'
            WHEN ug.Canal = N'Correo'
                THEN N'Cambiar a WhatsApp o llamada'
            ELSE N'Seguimiento por WhatsApp'
        END AS Accion_Sugerida
    FROM vw_DeudaPorApoderado d
    OUTER APPLY (   -- Última gestión hecha a cualquier cuota de la familia
        SELECT TOP 1 g.Fecha_Gestion, g.Canal, g.Resultado
        FROM Gestion_Cobranza g
        INNER JOIN Cuota     c  ON c.Id_Cuota      = g.Id_Cuota
        INNER JOIN Matricula m  ON m.Id_Matricula  = c.Id_Matricula
        INNER JOIN Alumno    al ON al.Id_Alumno    = m.Id_Alumno
        WHERE al.Id_Apoderado = d.Id_Apoderado
        ORDER BY g.Fecha_Gestion DESC, g.Id_Gestion DESC
    ) ug
    OUTER APPLY (   -- Cuotas vencidas de la familia que nadie ha gestionado
        SELECT COUNT(*) AS Cuotas_sin_Gestion
        FROM vw_PensionesVencidas v
        WHERE v.Id_Apoderado = d.Id_Apoderado
          AND v.Estado = N'Vencida'
          AND NOT EXISTS (SELECT 1 FROM Gestion_Cobranza g2
                          WHERE g2.Id_Cuota = v.Id_Cuota)
    ) sg
    ORDER BY d.Deuda_Vencida DESC, d.Id_Apoderado;
END;
GO

EXEC sp_CarteraPrioritaria @TopN = 10;
GO

/* ---------------------------------------------------------------------
   6.3 sp_RegistrarPago: registra un pago y actualiza el estado de la
   cuota en una sola transacción. Si algo falla, no se guarda nada.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE sp_RegistrarPago
    @Id_Cuota   INT,
    @Monto      DECIMAL(10,2),
    @Medio_Pago NVARCHAR(30),
    @Fecha_Pago DATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM Cuota WHERE Id_Cuota = @Id_Cuota)
        THROW 50001, N'La cuota indicada no existe.', 1;

    IF @Monto <= 0
        THROW 50002, N'El monto del pago debe ser mayor a cero.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @Id_Pago INT;
        SELECT @Id_Pago = ISNULL(MAX(Id_Pago), 0) + 1
        FROM Pago WITH (UPDLOCK, HOLDLOCK);

        INSERT INTO Pago (Id_Pago, Id_Cuota, Fecha_Pago, Monto_Pagado, Medio_Pago)
        VALUES (@Id_Pago, @Id_Cuota, @Fecha_Pago, @Monto, @Medio_Pago);

        -- Si con este pago se completa el monto, la cuota pasa a Pagada
        UPDATE c
        SET Estado = N'Pagada'
        FROM Cuota c
        WHERE c.Id_Cuota = @Id_Cuota
          AND (SELECT SUM(Monto_Pagado) FROM Pago
               WHERE Id_Cuota = @Id_Cuota) >= c.Monto;

        COMMIT TRANSACTION;

        SELECT c.Id_Cuota, c.Monto,
               (SELECT SUM(Monto_Pagado) FROM Pago
                WHERE Id_Cuota = c.Id_Cuota) AS Total_Pagado,
               c.Estado
        FROM Cuota c
        WHERE c.Id_Cuota = @Id_Cuota;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

/* Ejemplo de uso. Se deja comentado para que el script no modifique los
   datos del análisis. Para probarlo, quitar los guiones y ejecutar:

-- EXEC sp_RegistrarPago @Id_Cuota = 10, @Monto = 850.00,
--      @Medio_Pago = N'Yape', @Fecha_Pago = '2026-10-24';
*/
