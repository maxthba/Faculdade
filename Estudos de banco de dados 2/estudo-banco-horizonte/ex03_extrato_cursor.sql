-- Exercicio 3 | Extrato com cursor explicito
-- Testes (altere as variaveis):
--   conta 1, 01/01/2025 a 31/01/2025 -> 1.000,00 -> 1.300,00 -> 1.180,00
--   conta 1, 01/04/2025 a 30/04/2025 -> inicial 1.180,00, final 1.100,00
--   conta 5, qualquer periodo        -> extrato vazio

SET SERVEROUTPUT ON SIZE UNLIMITED

DECLARE
    v_id_conta   bn_conta.id_conta%TYPE := 1;
    v_dt_inicio  DATE := DATE '2025-01-01';
    v_dt_fim     DATE := DATE '2025-01-31';

    CURSOR c_movimentos IS
        SELECT m.id_movimento, m.dt_movimento, m.descricao, m.tipo, m.valor
          FROM bn_movimento m
         WHERE m.id_conta = v_id_conta
           AND m.dt_movimento >= TRUNC(v_dt_inicio)
           AND m.dt_movimento <  TRUNC(v_dt_fim) + 1
         ORDER BY m.dt_movimento, m.id_movimento;

    r_mov        c_movimentos%ROWTYPE;
    v_saldo      NUMBER;
    v_valor      NUMBER;
    v_qtd        PLS_INTEGER := 0;
BEGIN
    IF v_dt_inicio > v_dt_fim THEN
        DBMS_OUTPUT.PUT_LINE('Periodo invalido: data inicial maior que a final.');
        RETURN;
    END IF;

    -- Saldo imediatamente anterior ao inicio do periodo
    SELECT c.saldo_inicial
           + NVL(SUM(CASE m.tipo WHEN 'C' THEN m.valor ELSE -m.valor END), 0)
      INTO v_saldo
      FROM bn_conta c
      LEFT JOIN bn_movimento m
             ON m.id_conta = c.id_conta
            AND m.dt_movimento < TRUNC(v_dt_inicio)
     WHERE c.id_conta = v_id_conta
     GROUP BY c.saldo_inicial;

    DBMS_OUTPUT.PUT_LINE('Extrato da conta ' || v_id_conta || ' de '
        || TO_CHAR(v_dt_inicio, 'DD/MM/YYYY') || ' a ' || TO_CHAR(v_dt_fim, 'DD/MM/YYYY'));
    DBMS_OUTPUT.PUT_LINE('Saldo anterior: ' || TO_CHAR(v_saldo, 'FM999G999G990D00'));
    DBMS_OUTPUT.PUT_LINE(RPAD('-', 78, '-'));

    OPEN c_movimentos;
    LOOP
        FETCH c_movimentos INTO r_mov;
        EXIT WHEN c_movimentos%NOTFOUND;

        v_qtd   := v_qtd + 1;
        v_valor := CASE r_mov.tipo WHEN 'C' THEN r_mov.valor ELSE -r_mov.valor END;
        v_saldo := v_saldo + v_valor;

        DBMS_OUTPUT.PUT_LINE(
            TO_CHAR(r_mov.dt_movimento, 'DD/MM/YYYY HH24:MI') || '  '
            || RPAD(r_mov.descricao, 30) || ' '
            || LPAD(TO_CHAR(v_valor, 'FMS999G999G990D00'), 14) || ' '
            || LPAD(TO_CHAR(v_saldo, 'FM999G999G990D00'), 14));
    END LOOP;
    CLOSE c_movimentos;

    IF v_qtd = 0 THEN
        DBMS_OUTPUT.PUT_LINE('Nenhum movimento no periodo.');
    END IF;

    DBMS_OUTPUT.PUT_LINE(RPAD('-', 78, '-'));
    DBMS_OUTPUT.PUT_LINE('Saldo final: ' || TO_CHAR(v_saldo, 'FM999G999G990D00'));
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('Conta ' || v_id_conta || ' inexistente.');
    WHEN OTHERS THEN
        IF c_movimentos%ISOPEN THEN
            CLOSE c_movimentos;
        END IF;
        RAISE;
END;
/
