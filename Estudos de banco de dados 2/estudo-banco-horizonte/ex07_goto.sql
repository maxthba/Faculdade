-- Exercicio 7 | Encerramento antecipado com GOTO
-- Testes (altere v_id_final):
--   1 a 5 -> conta 3, BLOQUEADA, 3 contas examinadas
--   1 a 2 -> nenhuma ocorrencia
-- Regra do GOTO: pode sair de um LOOP para um rotulo fora dele,
-- mas nao pode entrar em um LOOP/IF/bloco. O rotulo precisa vir antes
-- de uma instrucao executavel.

SET SERVEROUTPUT ON SIZE UNLIMITED

DECLARE
    v_id_inicial bn_conta.id_conta%TYPE := 1;
    v_id_final   bn_conta.id_conta%TYPE := 5;

    v_id_encontrado bn_conta.id_conta%TYPE;
    v_status        bn_conta.status%TYPE;
    v_examinadas    PLS_INTEGER := 0;

    CURSOR c_contas (p_ini NUMBER, p_fim NUMBER) IS
        SELECT id_conta, status
          FROM bn_conta
         WHERE id_conta BETWEEN p_ini AND p_fim
         ORDER BY id_conta;
BEGIN
    FOR r IN c_contas(v_id_inicial, v_id_final) LOOP
        v_examinadas := v_examinadas + 1;

        IF r.status IN ('BLOQUEADA', 'ENCERRADA') THEN
            v_id_encontrado := r.id_conta;
            v_status        := r.status;
            GOTO emitir_resultado;
        END IF;
    END LOOP;

    -- Chegou ao fim do laco sem encontrar restricao
    DBMS_OUTPUT.PUT_LINE('Nenhuma conta bloqueada ou encerrada entre '
        || v_id_inicial || ' e ' || v_id_final
        || ' (' || v_examinadas || ' contas examinadas).');
    GOTO fim;

    <<emitir_resultado>>
    DBMS_OUTPUT.PUT_LINE('Primeira restricao: conta ' || v_id_encontrado
        || ' com status ' || v_status
        || ' apos examinar ' || v_examinadas || ' contas.');

    <<fim>>
    NULL;
END;
/
