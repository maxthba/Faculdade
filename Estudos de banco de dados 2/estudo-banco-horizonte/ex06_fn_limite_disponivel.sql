-- Exercicio 6 | Funcao de limite disponivel no cartao (fotografia de 05/07/2025)

CREATE OR REPLACE FUNCTION fn_limite_disponivel (
    p_id_cartao NUMBER
) RETURN NUMBER IS
    c_data_ref CONSTANT DATE := DATE '2025-07-05';
    v_status    bn_cartao.status%TYPE;
    v_limite    bn_cartao.limite_total%TYPE;
    v_exposicao NUMBER;
BEGIN
    IF p_id_cartao IS NULL THEN
        RAISE_APPLICATION_ERROR(-20011, 'Cartao e obrigatorio.');
    END IF;

    BEGIN
        SELECT status, limite_total
          INTO v_status, v_limite
          FROM bn_cartao
         WHERE id_cartao = p_id_cartao;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20012, 'Cartao ' || p_id_cartao || ' inexistente.');
    END;

    IF v_status <> 'ATIVO' THEN
        RETURN 0;
    END IF;

    -- Saldo em aberto de cada fatura (inclusive a que ainda esta aberta)
    SELECT NVL(SUM(GREATEST(saldo, 0)), 0)
      INTO v_exposicao
      FROM (
            SELECT (SELECT NVL(SUM(co.valor), 0)
                      FROM bn_compra co
                     WHERE co.id_fatura = f.id_fatura
                       AND co.status = 'APROVADA'
                       AND co.dt_compra < c_data_ref + 1)
                 - (SELECT NVL(SUM(pg.valor), 0)
                      FROM bn_pagamento pg
                     WHERE pg.id_fatura = f.id_fatura
                       AND pg.dt_pagamento < c_data_ref + 1) AS saldo
              FROM bn_fatura f
             WHERE f.id_cartao = p_id_cartao
           );

    RETURN GREATEST(v_limite - v_exposicao, 0);
END fn_limite_disponivel;
/

-- Testes ------------------------------------------------------------

-- Esperado: cartao 1 = 530 (exposicao 970); cartoes 2 e 3 = 0
SELECT id_cartao, status, limite_total, fn_limite_disponivel(id_cartao) AS disponivel
  FROM bn_cartao
 WHERE id_cartao IN (1, 2, 3)
 ORDER BY id_cartao;

-- Esperado: ORA-20012 cartao inexistente
SELECT fn_limite_disponivel(9999) FROM dual;

-- Esperado: ORA-20011 parametro nulo
SELECT fn_limite_disponivel(NULL) FROM dual;
