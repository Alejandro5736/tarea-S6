CREATE OR REPLACE PROCEDURE SP_GRABAR_MOROSO (
    p_reg GASTO_COMUN_PAGO_CERO%ROWTYPE
) IS
    e_duplicado EXCEPTION;
    PRAGMA EXCEPTION_INIT(e_duplicado, -1); -- Error de llave primaria duplicada
BEGIN
    INSERT INTO GASTO_COMUN_PAGO_CERO VALUES p_reg;
EXCEPTION
    WHEN e_duplicado THEN
        DBMS_OUTPUT.PUT_LINE('Aviso: Registro duplicado para depto ' || p_reg.nro_depto);
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Error al insertar: ' || SQLERRM);
END SP_GRABAR_MOROSO;
/