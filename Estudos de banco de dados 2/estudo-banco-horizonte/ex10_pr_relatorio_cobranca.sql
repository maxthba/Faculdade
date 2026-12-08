-- Exercicio 10 | Procedure de relatorio de cobranca

CREATE OR REPLACE PROCEDURE pr_relatorio_cobranca (
    p_data IN DATE
) IS
    CURSOR c_cobranca (p_dt DATE) IS
        WITH faturas AS (
            SELECT f.id_fatura, f.id_cartao, f.dt_vencimento,
                   (SELECT NVL(SUM(co.valor), 0)
                      FROM bn_compra co
                     WHERE co.id_fatura = f.id_fatura
                       AND co.status = 'APROVADA'
                       AND co.dt_compra < TRUNC(p_dt) + 1)
                 - (SELECT NVL(SUM(pg.valor), 0)
                      FROM bn_pagamento pg
                     WHERE pg.id_fatura = f.id_fatura
                       AND pg.dt_pagamento < TRUNC(p_dt) + 1) AS saldo
              FROM bn_fatura f
             WHERE f.dt_vencimento < TRUNC(p_dt)   -- vencida: data posterior ao vencimento
        )
        SELECT ca.id_cartao,
               cl.nome                              AS titular,
               ca.status,
               COUNT(*)                             AS qtd_vencidas,
               SUM(fa.saldo)                        AS saldo_vencido,
               TRUNC(p_dt) - MIN(fa.dt_vencimento)  AS dias_atraso
          FROM faturas fa
          JOIN bn_cartao  ca ON ca.id_cartao  = fa.id_cartao
          JOIN bn_conta   ct ON ct.id_conta   = ca.id_conta
          JOIN bn_cliente cl ON cl.id_cliente = ct.id_cliente
         WHERE fa.saldo > 0
         GROUP BY ca.id_cartao, cl.nome, ca.status
         ORDER BY saldo_vencido DESC, ca.id_cartao;

    v_prioridade  VARCHAR2(5);
    v_total_geral NUMBER := 0;
    v_qtd_cartoes PLS_INTEGER := 0;
BEGIN
    IF p_data IS NULL THEN
        RAISE_APPLICATION_ERROR(-20041, 'A data do relatorio e obrigatoria.');
    END IF;

    DBMS_OUTPUT.PUT_LINE('Relatorio de cobranca em ' || TO_CHAR(p_data, 'DD/MM/YYYY'));
    DBMS_OUTPUT.PUT_LINE(
        LPAD('Cartao', 7) || '  ' || RPAD('Titular', 22) || RPAD('Status', 11)
        || LPAD('Faturas', 8) || LPAD('Saldo vencido', 16) || LPAD('Dias', 6)
        || '  Prioridade');
    DBMS_OUTPUT.PUT_LINE(RPAD('-', 84, '-'));

    FOR r IN c_cobranca(p_data) LOOP
        v_prioridade :=
            CASE
                WHEN r.dias_atraso >= 60 OR r.saldo_vencido >= 1000 THEN 'ALTA'
                WHEN r.dias_atraso >= 30 OR r.saldo_vencido >= 500  THEN 'MEDIA'
                ELSE 'BAIXA'
            END;

        DBMS_OUTPUT.PUT_LINE(
            LPAD(r.id_cartao, 7) || '  '
            || RPAD(r.titular, 22)
            || RPAD(r.status, 11)
            || LPAD(r.qtd_vencidas, 8)
            || LPAD(TO_CHAR(r.saldo_vencido, 'FM999G999G990D00'), 16)
            || LPAD(r.dias_atraso, 6)
            || '  ' || v_prioridade);

        v_total_geral := v_total_geral + r.saldo_vencido;
        v_qtd_cartoes := v_qtd_cartoes + 1;
    END LOOP;

    IF v_qtd_cartoes = 0 THEN
        DBMS_OUTPUT.PUT_LINE('Nenhum cartao com faturas vencidas em '
            || TO_CHAR(p_data, 'DD/MM/YYYY') || '.');
    ELSE
        DBMS_OUTPUT.PUT_LINE(RPAD('-', 84, '-'));
        DBMS_OUTPUT.PUT_LINE('Cartoes em atraso: ' || v_qtd_cartoes);
        DBMS_OUTPUT.PUT_LINE('Total geral vencido: ' || TO_CHAR(v_total_geral, 'FM999G999G990D00'));
    END IF;
END pr_relatorio_cobranca;
/

-- Testes ------------------------------------------------------------
SET SERVEROUTPUT ON SIZE UNLIMITED

-- Esperado: cartao 1 com 2 faturas, 350,00, 117 dias, ALTA
BEGIN
    pr_relatorio_cobranca(DATE '2025-07-05');
END;
/

-- Esperado: relatorio sem cartoes em atraso
BEGIN
    pr_relatorio_cobranca(DATE '2025-02-10');
END;
/
