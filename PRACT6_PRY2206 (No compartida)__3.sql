CREATE OR REPLACE FUNCTION FN_CONTAR_MESES_IMPAGOS (
    p_id_edif   IN NUMBER,
    p_nro_depto IN NUMBER,
    p_periodo   IN NUMBER
) RETURN NUMBER IS
    v_meses NUMBER := 0;
BEGIN
    -- Cuenta cuántos meses anteriores al actual no tienen un registro en PAGO_GASTO_COMUN
    SELECT COUNT(*)
    INTO v_meses
    FROM GASTO_COMUN g
    WHERE g.id_edif = p_id_edif
      AND g.nro_depto = p_nro_depto
      AND g.anno_mes_pcgc < p_periodo
      AND NOT EXISTS (
          SELECT 1 FROM PAGO_GASTO_COMUN p
          WHERE p.anno_mes_pcgc = g.anno_mes_pcgc
            AND p.id_edif = g.id_edif
            AND p.nro_depto = g.nro_depto
      );
    RETURN v_meses;
EXCEPTION
    WHEN OTHERS THEN
        RETURN 0;
END FN_CONTAR_MESES_IMPAGOS;
/