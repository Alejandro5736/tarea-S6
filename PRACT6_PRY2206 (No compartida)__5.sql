CREATE OR REPLACE PROCEDURE SP_PROCESAR_GASTOS_MOROSOS (
    p_periodo_actual IN NUMBER,
    p_valor_uf       IN NUMBER,
    p_estado_final   OUT VARCHAR2,
    p_cont_procesado OUT NUMBER
) IS
    e_uf_invalida EXCEPTION;
    
    -- Cursor con ordenamiento solicitado en punto 1.e (Pág. 8)
    CURSOR c_morosos IS
        SELECT gc.anno_mes_pcgc, e.id_edif, e.nombre_edif, 
               a.numrun_adm, a.pnombre_adm || ' ' || a.appaterno_adm as nom_adm,
               gc.nro_depto, r.numrun_rpgc, r.pnombre_rpgc || ' ' || r.appaterno_rpgc as nom_resp,
               gc.monto_total_gc,
               -- Se proyecta la fecha de corte sumando 5 días al vencimiento (Pág. 8)
               (gc.fecha_pago_gc + 5) as fecha_corte 
        FROM GASTO_COMUN gc
        JOIN EDIFICIO e ON gc.id_edif = e.id_edif
        JOIN ADMINISTRADOR a ON e.numrun_adm = a.numrun_adm
        JOIN RESPONSABLE_PAGO_GASTO_COMUN r ON gc.numrun_rpgc = r.numrun_rpgc
        WHERE gc.anno_mes_pcgc = (p_periodo_actual - 1)
        AND NOT EXISTS (
            SELECT 1 FROM PAGO_GASTO_COMUN p 
            WHERE p.anno_mes_pcgc = gc.anno_mes_pcgc 
              AND p.id_edif = gc.id_edif
              AND p.nro_depto = gc.nro_depto
        )
        ORDER BY e.nombre_edif ASC, gc.nro_depto ASC;

    v_meses_atraso NUMBER;
    v_multa        NUMBER;
    v_obs          VARCHAR2(250);
    v_registro     GASTO_COMUN_PAGO_CERO%ROWTYPE;

BEGIN
    -- Validación de parámetro técnico
    IF p_valor_uf <= 0 THEN RAISE e_uf_invalida; END IF;
    p_cont_procesado := 0;

    FOR reg IN c_morosos LOOP
        -- Función del archivo __3
        v_meses_atraso := FN_CONTAR_MESES_IMPAGOS(reg.id_edif, reg.nro_depto, p_periodo_actual);
        
        -- Lógica de Negocio (Pág. 7 y 8)
        IF v_meses_atraso = 1 THEN
            v_multa := ROUND(p_valor_uf * 2); -- Regla 1.c
            v_obs := 'Se dará aviso de corte de combustible y agua.';
        ELSIF v_meses_atraso > 1 THEN
            v_multa := ROUND(p_valor_uf * 4); -- Regla 1.d
            -- REGLA PÁG 8: Indicar fecha de corte explícita
            v_obs := 'Corte de combustible y agua el día: ' || TO_CHAR(reg.fecha_corte, 'DD/MM/YYYY');
        ELSE
            v_multa := 0;
            v_obs := 'Sin multas adicionales.';
        END IF;

        -- Poblar registro para tabla de auditoría
        v_registro.anno_mes_pcgc := p_periodo_actual;
        v_registro.id_edif := reg.id_edif;
        v_registro.nombre_edif := reg.nombre_edif;
        v_registro.run_administrador := reg.numrun_adm;
        v_registro.nombre_admnistrador := reg.nom_adm;
        v_registro.nro_depto := reg.nro_depto;
        v_registro.run_responsable_pago_gc := reg.numrun_rpgc;
        v_registro.nombre_responsable_pago_gc := reg.nom_resp;
        v_registro.valor_multa_pago_cero := v_multa;
        v_registro.observacion := v_obs;

        -- Procedimiento del archivo __4
        SP_GRABAR_MOROSO(v_registro);
        
        -- Actualizar Gasto Común actual (Pág. 9)
        UPDATE GASTO_COMUN 
        SET multa_gc = v_multa,
            monto_total_gc = monto_total_gc + v_multa
        WHERE anno_mes_pcgc = p_periodo_actual 
          AND id_edif = reg.id_edif
          AND nro_depto = reg.nro_depto;

        p_cont_procesado := p_cont_procesado + 1;
    END LOOP;

    p_estado_final := 'PROCESO FINALIZADO EXITOSAMENTE';
    COMMIT;

EXCEPTION
    WHEN e_uf_invalida THEN
        p_estado_final := 'ERROR: VALOR UF DEBE SER POSITIVO';
    WHEN OTHERS THEN
        p_estado_final := 'ERROR SISTEMA: ' || SQLERRM;
        ROLLBACK;
END SP_PROCESAR_GASTOS_MOROSOS;
/