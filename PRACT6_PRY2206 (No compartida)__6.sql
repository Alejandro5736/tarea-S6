SET SERVEROUTPUT ON;
DECLARE
    v_status VARCHAR2(100);
    v_total  NUMBER;
    -- Ajuste dinámico: Toma el año actual de tus inserts (2026) y procesa mayo
    v_periodo_test NUMBER := TO_NUMBER(TO_CHAR(SYSDATE, 'YYYY') || '05'); 
BEGIN
    -- Ejecución con UF de pauta ($29.509)
    SP_PROCESAR_GASTOS_MOROSOS(v_periodo_test, 29509, v_status, v_total);
    
    DBMS_OUTPUT.PUT_LINE('===========================================');
    DBMS_OUTPUT.PUT_LINE('INFORME DE PROCESAMIENTO - AINTEGRADI');
    DBMS_OUTPUT.PUT_LINE('===========================================');
    DBMS_OUTPUT.PUT_LINE('Periodo Evaluado: ' || v_periodo_test);
    DBMS_OUTPUT.PUT_LINE('Estado del Proceso: ' || v_status);
    DBMS_OUTPUT.PUT_LINE('Cantidad de Morosos Detectados: ' || v_total);
    DBMS_OUTPUT.PUT_LINE('===========================================');
END;
/

-- Verificación de la tabla requerida en el punto G
PROMPT REGISTROS EN GASTO_COMUN_PAGO_CERO:
SELECT * FROM GASTO_COMUN_PAGO_CERO ORDER BY nombre_edif, nro_depto;

-- Verificación de la actualización de multas
PROMPT ACTUALIZACIÓN EN TABLA GASTO_COMUN:
SELECT anno_mes_pcgc, id_edif, nro_depto, multa_gc, monto_total_gc 
FROM GASTO_COMUN 
WHERE multa_gc > 0;