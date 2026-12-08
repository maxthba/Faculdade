-- Exercicio 4 | Gastos por categoria com cursor parametrizado
-- Testes (cartao 1, altere v_competencia):
--   01/02/2025 -> RESTAURANTE, 1 compra, 300,00
--   01/04/2025 -> total geral 0,00
--   01/07/2025 -> TRANSPORTE, 1 compra, 120,00

SET SERVEROUTPUT ON SIZE UNLIMITED

DECLARE
    v_id_cartao   bn_cartao.id_cartao%TYPE := 1;
    v_competencia bn_fatura.competencia%TYPE := DATE '2025-02-01';
    v_total_geral NUMBER := 0;

    CURSOR c_gastos (p_id_cartao NUMBER, p_competencia DATE) IS
        SELECT e.categoria,
               COUNT(*)      AS qtd_compras,
               SUM(co.valor) AS total
          FROM bn_fatura f
          JOIN bn_compra co         ON co.id_fatura = f.id_fatura
          JOIN bn_estabelecimento e ON e.id_estabelecimento = co.id_estabelecimento
         WHERE f.id_cartao   = p_id_cartao
           AND f.competencia = TRUNC(p_competencia, 'MM')
           AND co.status     = 'APROVADA'
         GROUP BY e.categoria
         ORDER BY total DESC, e.categoria;
BEGIN
    DBMS_OUTPUT.PUT_LINE('Cartao ' || v_id_cartao || ' | competencia '
        || TO_CHAR(v_competencia, 'MM/YYYY'));
    DBMS_OUTPUT.PUT_LINE(RPAD('Categoria', 15) || LPAD('Compras', 9) || LPAD('Total', 16));

    FOR r IN c_gastos(v_id_cartao, v_competencia) LOOP
        DBMS_OUTPUT.PUT_LINE(
            RPAD(r.categoria, 15)
            || LPAD(r.qtd_compras, 9)
            || LPAD(TO_CHAR(r.total, 'FM999G999G990D00'), 16));
        v_total_geral := v_total_geral + r.total;
    END LOOP;

    DBMS_OUTPUT.PUT_LINE('Total geral do mes: ' || TO_CHAR(v_total_geral, 'FM999G999G990D00'));
END;
/
