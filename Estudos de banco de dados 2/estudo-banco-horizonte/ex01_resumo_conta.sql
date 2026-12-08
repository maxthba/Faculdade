-- Exercicio 1 | Resumo de conta em bloco anonimo
-- Testes (altere v_id_conta e v_data_corte):
--   conta 1    em 31/01/2025 -> credito 300,00 | debito 120,00 | saldo 1.180,00
--   conta 5    em 31/01/2025 -> totais zerados
--   conta 9999                -> mensagem de conta inexistente

SET SERVEROUTPUT ON SIZE UNLIMITED

DECLARE
    v_id_conta      bn_conta.id_conta%TYPE := 1;
    v_data_corte    DATE := DATE '2025-01-31';

    v_titular       bn_cliente.nome%TYPE;
    v_status        bn_conta.status%TYPE;
    v_saldo_inicial bn_conta.saldo_inicial%TYPE;
    v_creditos      NUMBER;
    v_debitos       NUMBER;
    v_saldo         NUMBER;
BEGIN
    SELECT cl.nome, c.status, c.saldo_inicial
      INTO v_titular, v_status, v_saldo_inicial
      FROM bn_conta c
      JOIN bn_cliente cl ON cl.id_cliente = c.id_cliente
     WHERE c.id_conta = v_id_conta;

    SELECT NVL(SUM(CASE WHEN tipo = 'C' THEN valor END), 0),
           NVL(SUM(CASE WHEN tipo = 'D' THEN valor END), 0)
      INTO v_creditos, v_debitos
      FROM bn_movimento
     WHERE id_conta = v_id_conta
       AND dt_movimento < TRUNC(v_data_corte) + 1;

    v_saldo := v_saldo_inicial + v_creditos - v_debitos;

    DBMS_OUTPUT.PUT_LINE('Conta ........: ' || v_id_conta);
    DBMS_OUTPUT.PUT_LINE('Titular ......: ' || v_titular);
    DBMS_OUTPUT.PUT_LINE('Status .......: ' || v_status);
    DBMS_OUTPUT.PUT_LINE('Data de corte : ' || TO_CHAR(v_data_corte, 'DD/MM/YYYY'));
    DBMS_OUTPUT.PUT_LINE('Saldo inicial : ' || TO_CHAR(v_saldo_inicial, 'FM999G999G990D00'));
    DBMS_OUTPUT.PUT_LINE('Creditos .....: ' || TO_CHAR(v_creditos, 'FM999G999G990D00'));
    DBMS_OUTPUT.PUT_LINE('Debitos ......: ' || TO_CHAR(v_debitos, 'FM999G999G990D00'));
    DBMS_OUTPUT.PUT_LINE('Saldo ........: ' || TO_CHAR(v_saldo, 'FM999G999G990D00'));
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('Conta ' || v_id_conta || ' inexistente.');
END;
/
