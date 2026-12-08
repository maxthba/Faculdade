-- Exercicio 8 | Procedure de transferencia
-- Depende de fn_saldo_conta (ex05). Crie a procedure ANTES de rodar os testes,
-- pois o CREATE (DDL) confirma a transacao.

CREATE OR REPLACE PROCEDURE pr_transferir (
    p_id_origem        IN  NUMBER,
    p_id_destino       IN  NUMBER,
    p_valor            IN  NUMBER,
    p_id_transferencia OUT NUMBER
) IS
    c_data CONSTANT DATE := DATE '2025-07-05';
    v_id_transf bn_transferencia.id_transferencia%TYPE;
    v_saldo     NUMBER;

    -- Bloqueia a linha da conta e valida existencia, abertura e status
    PROCEDURE travar_e_validar (p_id_conta IN NUMBER) IS
        v_status      bn_conta.status%TYPE;
        v_dt_abertura bn_conta.dt_abertura%TYPE;
    BEGIN
        SELECT status, dt_abertura
          INTO v_status, v_dt_abertura
          FROM bn_conta
         WHERE id_conta = p_id_conta
           FOR UPDATE;

        IF v_dt_abertura > c_data THEN
            RAISE_APPLICATION_ERROR(-20027,
                'Conta ' || p_id_conta || ' ainda nao estava aberta na data da operacao.');
        END IF;

        IF v_status <> 'ATIVA' THEN
            RAISE_APPLICATION_ERROR(-20028,
                'Conta ' || p_id_conta || ' com status ' || v_status || '.');
        END IF;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(-20026, 'Conta ' || p_id_conta || ' inexistente.');
    END travar_e_validar;
BEGIN
    SAVEPOINT sp_transferir;
    p_id_transferencia := NULL;

    -- Validacao dos parametros
    IF p_id_origem IS NULL OR p_id_destino IS NULL OR p_valor IS NULL THEN
        RAISE_APPLICATION_ERROR(-20021, 'Origem, destino e valor sao obrigatorios.');
    END IF;

    IF p_id_origem = p_id_destino THEN
        RAISE_APPLICATION_ERROR(-20022, 'Origem e destino devem ser contas distintas.');
    END IF;

    IF p_valor <= 0 THEN
        RAISE_APPLICATION_ERROR(-20023, 'O valor deve ser positivo.');
    END IF;

    IF p_valor <> ROUND(p_valor, 2) THEN
        RAISE_APPLICATION_ERROR(-20024, 'O valor deve ter no maximo duas casas decimais.');
    END IF;

    IF p_valor > 9999999999.99 THEN
        RAISE_APPLICATION_ERROR(-20025, 'O valor excede o limite de NUMBER(12,2).');
    END IF;

    -- Bloqueio em ordem crescente de ID (evita deadlock)
    travar_e_validar(LEAST(p_id_origem, p_id_destino));
    travar_e_validar(GREATEST(p_id_origem, p_id_destino));

    -- Saldo so depois do bloqueio
    v_saldo := fn_saldo_conta(p_id_origem, c_data);
    IF v_saldo < p_valor THEN
        RAISE_APPLICATION_ERROR(-20029,
            'Saldo insuficiente na conta ' || p_id_origem || ' (saldo: '
            || TO_CHAR(v_saldo, 'FM999G999G990D00') || ').');
    END IF;

    -- Registro da transferencia e dos dois movimentos
    v_id_transf := bn_seq_transferencia.NEXTVAL;

    INSERT INTO bn_transferencia (id_transferencia, id_origem, id_destino, dt_transferencia, valor)
    VALUES (v_id_transf, p_id_origem, p_id_destino, c_data, p_valor);

    INSERT INTO bn_movimento
        (id_movimento, id_conta, id_transferencia, dt_movimento, tipo, categoria, valor, descricao)
    VALUES
        (bn_seq_movimento.NEXTVAL, p_id_origem, v_id_transf, c_data, 'D',
         'TRANSFERENCIA', p_valor, 'Transferencia enviada');

    INSERT INTO bn_movimento
        (id_movimento, id_conta, id_transferencia, dt_movimento, tipo, categoria, valor, descricao)
    VALUES
        (bn_seq_movimento.NEXTVAL, p_id_destino, v_id_transf, c_data, 'C',
         'TRANSFERENCIA', p_valor, 'Transferencia recebida');

    p_id_transferencia := v_id_transf;
    -- Sem COMMIT: quem chama decide.
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK TO sp_transferir;
        p_id_transferencia := NULL;
        RAISE;
END pr_transferir;
/

-- Testes ------------------------------------------------------------
SET SERVEROUTPUT ON SIZE UNLIMITED

-- Cenario de sucesso: 250,00 da conta 1 para a 2 -> saldos 850 e 350
DECLARE
    v_id NUMBER;
BEGIN
    pr_transferir(1, 2, 250, v_id);
    DBMS_OUTPUT.PUT_LINE('Transferencia criada: ' || v_id);
    DBMS_OUTPUT.PUT_LINE('Saldo conta 1: ' || fn_saldo_conta(1, DATE '2025-07-05'));
    DBMS_OUTPUT.PUT_LINE('Saldo conta 2: ' || fn_saldo_conta(2, DATE '2025-07-05'));

    FOR m IN (SELECT id_movimento, id_conta, tipo, valor
                FROM bn_movimento
               WHERE id_transferencia = v_id
               ORDER BY id_movimento) LOOP
        DBMS_OUTPUT.PUT_LINE('  movimento ' || m.id_movimento || ' conta ' || m.id_conta
            || ' ' || m.tipo || ' ' || m.valor);
    END LOOP;
END;
/

ROLLBACK;

-- Cenarios rejeitados: as contagens devem ficar iguais
DECLARE
    v_transf_antes NUMBER;
    v_mov_antes    NUMBER;
    v_transf_depois NUMBER;
    v_mov_depois    NUMBER;

    PROCEDURE testar (p_desc VARCHAR2, p_origem NUMBER, p_destino NUMBER, p_valor NUMBER) IS
        v_id NUMBER;
    BEGIN
        pr_transferir(p_origem, p_destino, p_valor, v_id);
        DBMS_OUTPUT.PUT_LINE(p_desc || ': ACEITA (inesperado) id=' || v_id);
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE(p_desc || ': rejeitada -> ' || SQLERRM);
    END testar;
BEGIN
    SELECT COUNT(*) INTO v_transf_antes FROM bn_transferencia;
    SELECT COUNT(*) INTO v_mov_antes    FROM bn_movimento;

    testar('Origem igual ao destino', 1, 1, 100);
    testar('Valor zero             ', 1, 2, 0);
    testar('Valor 2.000,00         ', 1, 2, 2000);
    testar('Destino bloqueado (3)  ', 1, 3, 100);

    SELECT COUNT(*) INTO v_transf_depois FROM bn_transferencia;
    SELECT COUNT(*) INTO v_mov_depois    FROM bn_movimento;

    DBMS_OUTPUT.PUT_LINE('Transferencias: ' || v_transf_antes || ' -> ' || v_transf_depois);
    DBMS_OUTPUT.PUT_LINE('Movimentos    : ' || v_mov_antes || ' -> ' || v_mov_depois);
END;
/

ROLLBACK;
