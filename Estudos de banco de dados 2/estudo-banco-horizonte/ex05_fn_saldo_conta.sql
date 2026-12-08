-- Exercicio 5 | Funcao de saldo em uma data

CREATE OR REPLACE FUNCTION fn_saldo_conta (
    p_id_conta NUMBER,
    p_data     DATE
) RETURN NUMBER IS
    v_saldo_inicial bn_conta.saldo_inicial%TYPE;
    v_dt_abertura   bn_conta.dt_abertura%TYPE;
    v_movimentos    NUMBER;
BEGIN
    IF p_id_conta IS NULL OR p_data IS NULL THEN
        RAISE_APPLICATION_ERROR(-20001, 'Conta e data sao obrigatorias.');
    END IF;

    BEGIN
        SELECT saldo_inicial, dt_abertura
          INTO v_saldo_inicial, v_dt_abertura
          FROM bn_conta
         WHERE id_conta = p_id_conta;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20002, 'Conta ' || p_id_conta || ' inexistente.');
    END;

    IF TRUNC(p_data) < TRUNC(v_dt_abertura) THEN
        RAISE_APPLICATION_ERROR(-20003,
            'Data ' || TO_CHAR(p_data, 'DD/MM/YYYY') || ' anterior a abertura da conta ('
            || TO_CHAR(v_dt_abertura, 'DD/MM/YYYY') || ').');
    END IF;

    SELECT NVL(SUM(CASE tipo WHEN 'C' THEN valor ELSE -valor END), 0)
      INTO v_movimentos
      FROM bn_movimento
     WHERE id_conta = p_id_conta
       AND dt_movimento < TRUNC(p_data) + 1;

    RETURN v_saldo_inicial + v_movimentos;
END fn_saldo_conta;
/

-- Testes ------------------------------------------------------------

-- Esperado: 1180
SELECT fn_saldo_conta(1, DATE '2025-01-31') AS saldo FROM dual;

-- Esperado: 1100, 100, 500, 0, 0, -50
SELECT id_conta, status, fn_saldo_conta(id_conta, DATE '2025-07-05') AS saldo
  FROM bn_conta
 WHERE id_conta BETWEEN 1 AND 6
 ORDER BY id_conta;

-- Esperado: ORA-20002 conta inexistente
SELECT fn_saldo_conta(9999, DATE '2025-07-05') FROM dual;

-- Esperado: ORA-20003 data anterior a abertura
SELECT fn_saldo_conta(1, DATE '2023-01-01') FROM dual;

-- Esperado: ORA-20001 parametros obrigatorios
SELECT fn_saldo_conta(NULL, DATE '2025-07-05') FROM dual;
