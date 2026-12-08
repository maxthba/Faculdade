-- Exercicio 9 | Procedure de pagamento parcial de fatura
-- Os testes usam fn_limite_disponivel (ex06). Crie a procedure ANTES dos testes.

CREATE OR REPLACE PROCEDURE pr_pagar_fatura (
    p_id_fatura    IN  NUMBER,
    p_valor        IN  NUMBER,
    p_canal        IN  VARCHAR2,
    p_id_pagamento OUT NUMBER
) IS
    c_data CONSTANT DATE := DATE '2025-07-05';
    v_dt_fechamento bn_fatura.dt_fechamento%TYPE;
    v_compras       NUMBER;
    v_pagos         NUMBER;
    v_saldo         NUMBER;
    v_id_pagamento  bn_pagamento.id_pagamento%TYPE;
BEGIN
    SAVEPOINT sp_pagar_fatura;
    p_id_pagamento := NULL;

    -- Validacao dos parametros
    IF p_id_fatura IS NULL OR p_valor IS NULL OR p_canal IS NULL THEN
        RAISE_APPLICATION_ERROR(-20031, 'Fatura, valor e canal sao obrigatorios.');
    END IF;

    IF p_valor <= 0 THEN
        RAISE_APPLICATION_ERROR(-20032, 'O valor deve ser positivo.');
    END IF;

    IF p_valor <> ROUND(p_valor, 2) OR p_valor > 9999999999.99 THEN
        RAISE_APPLICATION_ERROR(-20033,
            'O valor deve ter no maximo duas casas decimais e caber em NUMBER(12,2).');
    END IF;

    IF p_canal NOT IN ('PIX', 'BOLETO') THEN
        RAISE_APPLICATION_ERROR(-20034, 'Canal invalido: ' || p_canal || '. Use PIX ou BOLETO.');
    END IF;

    -- Bloqueia a fatura antes de apurar o saldo
    BEGIN
        SELECT dt_fechamento
          INTO v_dt_fechamento
          FROM bn_fatura
         WHERE id_fatura = p_id_fatura
           FOR UPDATE;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20035, 'Fatura ' || p_id_fatura || ' inexistente.');
    END;

    -- O dia do fechamento ainda conta como aberto
    IF c_data <= v_dt_fechamento THEN
        RAISE_APPLICATION_ERROR(-20036,
            'Fatura ' || p_id_fatura || ' ainda esta aberta (fecha em '
            || TO_CHAR(v_dt_fechamento, 'DD/MM/YYYY') || ').');
    END IF;

    SELECT NVL(SUM(valor), 0)
      INTO v_compras
      FROM bn_compra
     WHERE id_fatura = p_id_fatura
       AND status = 'APROVADA'
       AND dt_compra < c_data + 1;

    SELECT NVL(SUM(valor), 0)
      INTO v_pagos
      FROM bn_pagamento
     WHERE id_fatura = p_id_fatura
       AND dt_pagamento < c_data + 1;

    v_saldo := v_compras - v_pagos;

    IF v_saldo <= 0 THEN
        RAISE_APPLICATION_ERROR(-20037, 'Fatura ' || p_id_fatura || ' nao possui saldo devedor.');
    END IF;

    IF p_valor > v_saldo THEN
        RAISE_APPLICATION_ERROR(-20038,
            'Valor acima do saldo da fatura (saldo: '
            || TO_CHAR(v_saldo, 'FM999G999G990D00') || ').');
    END IF;

    v_id_pagamento := bn_seq_pagamento.NEXTVAL;

    INSERT INTO bn_pagamento (id_pagamento, id_fatura, dt_pagamento, valor, canal)
    VALUES (v_id_pagamento, p_id_fatura, c_data, p_valor, p_canal);

    p_id_pagamento := v_id_pagamento;
    -- Sem COMMIT: quem chama decide.
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK TO sp_pagar_fatura;
        p_id_pagamento := NULL;
        RAISE;
END pr_pagar_fatura;
/

-- Testes ------------------------------------------------------------
SET SERVEROUTPUT ON SIZE UNLIMITED

-- Cenario de sucesso: 60,00 e 140,00 na fatura 2, na mesma transacao
--   apos 60  -> saldo 140, limite do cartao 1 = 590
--   apos 140 -> saldo 0 (PAGA), limite do cartao 1 = 730
DECLARE
    v_id NUMBER;

    FUNCTION saldo_fatura (p_id NUMBER) RETURN NUMBER IS
        v_saldo NUMBER;
    BEGIN
        SELECT (SELECT NVL(SUM(valor), 0) FROM bn_compra
                 WHERE id_fatura = p_id AND status = 'APROVADA')
             - (SELECT NVL(SUM(valor), 0) FROM bn_pagamento
                 WHERE id_fatura = p_id)
          INTO v_saldo
          FROM dual;
        RETURN v_saldo;
    END saldo_fatura;
BEGIN
    DBMS_OUTPUT.PUT_LINE('Inicio  -> saldo fatura 2: ' || saldo_fatura(2)
        || ' | limite cartao 1: ' || fn_limite_disponivel(1));

    pr_pagar_fatura(2, 60, 'PIX', v_id);
    DBMS_OUTPUT.PUT_LINE('Pag. ' || v_id || ' (60)  -> saldo fatura 2: ' || saldo_fatura(2)
        || ' | limite cartao 1: ' || fn_limite_disponivel(1));

    pr_pagar_fatura(2, 140, 'BOLETO', v_id);
    DBMS_OUTPUT.PUT_LINE('Pag. ' || v_id || ' (140) -> saldo fatura 2: ' || saldo_fatura(2)
        || ' | limite cartao 1: ' || fn_limite_disponivel(1));
END;
/

ROLLBACK;

-- Cenarios rejeitados (carga original)
DECLARE
    v_pag_antes  NUMBER;
    v_pag_depois NUMBER;

    PROCEDURE testar (p_desc VARCHAR2, p_fatura NUMBER, p_valor NUMBER, p_canal VARCHAR2) IS
        v_id NUMBER;
    BEGIN
        pr_pagar_fatura(p_fatura, p_valor, p_canal, v_id);
        DBMS_OUTPUT.PUT_LINE(p_desc || ': ACEITO (inesperado) id=' || v_id);
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE(p_desc || ': rejeitado -> ' || SQLERRM);
    END testar;
BEGIN
    SELECT COUNT(*) INTO v_pag_antes FROM bn_pagamento;

    testar('201,00 na fatura 2      ', 2, 201, 'PIX');
    testar('Fatura 7 ainda aberta   ', 7, 50, 'PIX');
    testar('Canal invalido          ', 2, 50, 'CHEQUE');
    testar('Fatura 1 sem divida     ', 1, 10, 'PIX');

    SELECT COUNT(*) INTO v_pag_depois FROM bn_pagamento;
    DBMS_OUTPUT.PUT_LINE('Pagamentos: ' || v_pag_antes || ' -> ' || v_pag_depois);
END;
/

ROLLBACK;
