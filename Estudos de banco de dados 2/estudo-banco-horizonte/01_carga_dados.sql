-- Banco Horizonte | 2. Carga de dados
-- Executar com F5 depois de 00_estrutura.sql. Executar uma unica vez por esquema.

ALTER SESSION SET NLS_CALENDAR = 'GREGORIAN';

BEGIN
    SAVEPOINT inicio_carga;

    INSERT INTO bn_agencia (id_agencia, codigo, nome, cidade, uf)
    SELECT n, LPAD(n, 4, '0'), 'Agencia Horizonte ' || LPAD(n, 2, '0'),
           CASE MOD(n, 6)
               WHEN 0 THEN 'Curitiba'
               WHEN 1 THEN 'Sao Paulo'
               WHEN 2 THEN 'Rio de Janeiro'
               WHEN 3 THEN 'Belo Horizonte'
               WHEN 4 THEN 'Recife'
               ELSE 'Salvador'
           END,
           CASE MOD(n, 6)
               WHEN 0 THEN 'PR'
               WHEN 1 THEN 'SP'
               WHEN 2 THEN 'RJ'
               WHEN 3 THEN 'MG'
               WHEN 4 THEN 'PE'
               ELSE 'BA'
           END
    FROM (SELECT LEVEL AS n FROM dual CONNECT BY LEVEL <= 12);

    INSERT INTO bn_cliente (id_cliente, nome, email, segmento, dt_cadastro)
    SELECT n, 'Cliente Ficticio ' || LPAD(n, 3, '0'),
           'cliente' || LPAD(n, 3, '0') || '@horizonte.invalid',
           CASE
               WHEN MOD(n, 10) = 0 THEN 'PRIVATE'
               WHEN MOD(n, 3) = 0 THEN 'EXCLUSIVO'
               ELSE 'VAREJO'
           END,
           DATE '2023-01-01' + MOD(n * 7, 365)
    FROM (SELECT LEVEL AS n FROM dual CONNECT BY LEVEL <= 240);

    INSERT INTO bn_conta
        (id_conta, id_cliente, id_agencia, numero, dt_abertura, status, saldo_inicial)
    SELECT n, MOD(n - 1, 240) + 1, MOD(n - 1, 12) + 1,
           LPAD(10000 + n, 8, '0'), DATE '2024-01-01' + MOD(n, 180),
           CASE
               WHEN n = 4 OR MOD(n, 29) = 0 THEN 'ENCERRADA'
               WHEN n = 3 OR MOD(n, 17) = 0 THEN 'BLOQUEADA'
               ELSE 'ATIVA'
           END,
           CASE n
               WHEN 1 THEN 1000
               WHEN 2 THEN 100
               WHEN 3 THEN 500
               WHEN 4 THEN 0
               WHEN 5 THEN 0
               WHEN 6 THEN 50
               ELSE 1000 + MOD(n * 47, 8000)
           END
    FROM (SELECT LEVEL AS n FROM dual CONNECT BY LEVEL <= 360);

    INSERT INTO bn_transferencia (id_transferencia, id_origem, id_destino, dt_transferencia, valor)
    SELECT n,
           7 + MOD(n * 7, 324),
           7 + MOD(n * 7 + 1 + MOD(n * 11, 323), 324),
           DATE '2025-01-01' + MOD(n * 13, 181) + 14/24,
           15 + MOD(n * 19, 180) + MOD(n * 7, 100)/100
    FROM (SELECT LEVEL AS n FROM dual CONNECT BY LEVEL <= 720);

    INSERT INTO bn_movimento
        (id_movimento, id_conta, id_transferencia, dt_movimento, tipo, categoria, valor, descricao)
    SELECT n, 7 + MOD(n - 1, 354), NULL,
           DATE '2025-01-01' + MOD(n * 7, 181) + MOD(n, 24)/24,
           CASE WHEN MOD(n, 5) < 3 THEN 'C' ELSE 'D' END,
           CASE
               WHEN MOD(n, 5) < 3 THEN 'DEPOSITO'
               WHEN MOD(n, 5) = 3 THEN 'SAQUE'
               ELSE 'TARIFA'
           END,
           CASE WHEN MOD(n, 5) = 4 THEN 7 + MOD(n, 20)/10
                ELSE 25 + MOD(n * 31, 600) + MOD(n, 100)/100 END,
           'Movimento simulado'
    FROM (SELECT LEVEL AS n FROM dual CONNECT BY LEVEL <= 4800);

    INSERT ALL
        INTO bn_movimento VALUES
            (10001, 1, NULL, DATE '2025-01-10' + 9/24, 'C', 'DEPOSITO', 300, 'Deposito')
        INTO bn_movimento VALUES
            (10002, 1, NULL, DATE '2025-01-31' + 18/24, 'D', 'SAQUE', 120, 'Saque')
        INTO bn_movimento VALUES
            (10003, 1, NULL, DATE '2025-04-12', 'D', 'SAQUE', 80, 'Saque')
        INTO bn_movimento VALUES
            (10004, 6, NULL, DATE '2025-01-18', 'D', 'TARIFA', 100, 'Tarifa acumulada')
    SELECT 1 FROM dual;

    INSERT INTO bn_movimento
        (id_movimento, id_conta, id_transferencia, dt_movimento, tipo, categoria, valor, descricao)
    SELECT 20000 + 2 * t.id_transferencia + lados.n,
           CASE lados.n WHEN 0 THEN t.id_origem ELSE t.id_destino END,
           t.id_transferencia, t.dt_transferencia,
           CASE lados.n WHEN 0 THEN 'D' ELSE 'C' END,
           'TRANSFERENCIA', t.valor, 'Transferencia entre contas'
    FROM bn_transferencia t
    CROSS JOIN (SELECT 0 AS n FROM dual UNION ALL SELECT 1 FROM dual) lados;

    INSERT INTO bn_estabelecimento (id_estabelecimento, nome, categoria)
    SELECT n, 'Estabelecimento Ficticio ' || LPAD(n, 2, '0'),
           CASE MOD(n, 6)
               WHEN 0 THEN 'MERCADO'
               WHEN 1 THEN 'TRANSPORTE'
               WHEN 2 THEN 'RESTAURANTE'
               WHEN 3 THEN 'SAUDE'
               WHEN 4 THEN 'LAZER'
               ELSE 'SERVICOS'
           END
    FROM (SELECT LEVEL AS n FROM dual CONNECT BY LEVEL <= 60);

    INSERT INTO bn_cartao (id_cartao, id_conta, final_cartao, bandeira, status, limite_total)
    SELECT id_conta, id_conta, LPAD(id_conta, 4, '0'),
           CASE MOD(id_conta, 3) WHEN 0 THEN 'ELO' WHEN 1 THEN 'VISA' ELSE 'MASTERCARD' END,
           CASE
               WHEN id_conta = 3 OR status = 'ENCERRADA' OR MOD(id_conta, 31) = 0
                   THEN 'CANCELADO'
               WHEN id_conta = 2 OR status = 'BLOQUEADA' OR MOD(id_conta, 13) = 0
                   THEN 'BLOQUEADO'
               ELSE 'ATIVO'
           END,
           CASE WHEN id_conta = 1 THEN 1500 ELSE 800 + MOD(id_conta * 131, 8500) END
    FROM bn_conta
    WHERE id_conta <= 300;

    INSERT INTO bn_fatura (id_fatura, id_cartao, competencia, dt_fechamento, dt_vencimento)
    SELECT (c.id_cartao - 1) * 7 + meses.n, c.id_cartao,
           ADD_MONTHS(DATE '2025-01-01', meses.n - 1),
           ADD_MONTHS(DATE '2025-01-01', meses.n) - 1,
           ADD_MONTHS(DATE '2025-01-01', meses.n) + 9
    FROM bn_cartao c
    CROSS JOIN (SELECT LEVEL AS n FROM dual CONNECT BY LEVEL <= 7) meses;

    INSERT INTO bn_compra
        (id_compra, id_fatura, id_estabelecimento, dt_compra, status, valor)
    SELECT f.id_fatura * 10 + itens.n, f.id_fatura,
           1 + MOD(f.id_fatura * 3 + itens.n * 7, 60),
           f.competencia + CASE
               WHEN f.competencia = DATE '2025-07-01' THEN MOD(itens.n - 1, 5)
               ELSE MOD(f.id_fatura + itens.n * 3, 26)
           END + 15/24,
           CASE
               WHEN MOD(f.id_fatura, 19) = 0 OR MOD(f.id_fatura + itens.n, 11) = 0
                   THEN 'CANCELADA'
               WHEN MOD(f.id_fatura + itens.n, 13) = 0 THEN 'RECUSADA'
               ELSE 'APROVADA'
           END,
           12 + MOD(f.id_fatura * 23 + itens.n * 31, 270) + MOD(f.id_fatura + itens.n, 100)/100
    FROM bn_fatura f
    CROSS JOIN (SELECT LEVEL AS n FROM dual CONNECT BY LEVEL <= 6) itens
    WHERE f.id_cartao <> 1
      AND MOD(f.id_fatura, 17) <> 0
      AND itens.n <= 2 + MOD(f.id_fatura, 5);

    INSERT ALL
        INTO bn_compra VALUES (1, 1, 1, DATE '2025-01-05', 'APROVADA', 200)
        INTO bn_compra VALUES (2, 2, 2, DATE '2025-02-07', 'APROVADA', 300)
        INTO bn_compra VALUES (3, 3, 3, DATE '2025-03-09', 'APROVADA', 150)
        INTO bn_compra VALUES (4, 4, 4, DATE '2025-04-11', 'CANCELADA', 75)
        INTO bn_compra VALUES (5, 5, 5, DATE '2025-05-13', 'APROVADA', 400)
        INTO bn_compra VALUES (6, 6, 6, DATE '2025-06-15', 'APROVADA', 500)
        INTO bn_compra VALUES (7, 7, 7, DATE '2025-07-05' + 15/24, 'APROVADA', 120)
        INTO bn_compra VALUES (8, 7, 8, DATE '2025-07-05', 'RECUSADA', 65)
    SELECT 1 FROM dual;

    INSERT INTO bn_pagamento (id_pagamento, id_fatura, dt_pagamento, valor, canal)
    SELECT f.id_fatura, f.id_fatura, f.dt_fechamento + 2 + 10/24,
           CASE
               WHEN MOD(f.id_fatura, 4) = 0 THEN ROUND(t.total * 0.4, 2)
               ELSE t.total
           END,
           CASE WHEN MOD(f.id_fatura, 2) = 0 THEN 'PIX' ELSE 'BOLETO' END
    FROM bn_fatura f
    JOIN (
        SELECT id_fatura, SUM(valor) AS total
        FROM bn_compra
        WHERE status = 'APROVADA'
        GROUP BY id_fatura
    ) t ON t.id_fatura = f.id_fatura
    WHERE f.id_cartao <> 1
      AND f.dt_fechamento + 2 < DATE '2025-07-06'
      AND MOD(f.id_fatura, 3) <> 0;

    INSERT ALL
        INTO bn_pagamento VALUES (5001, 1, DATE '2025-02-05', 120, 'PIX')
        INTO bn_pagamento VALUES (5002, 1, DATE '2025-02-08', 80, 'BOLETO')
        INTO bn_pagamento VALUES (5003, 2, DATE '2025-03-06', 100, 'PIX')
        INTO bn_pagamento VALUES (5004, 5, DATE '2025-06-05', 400, 'PIX')
    SELECT 1 FROM dual;

    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK TO inicio_carga;
        RAISE;
END;
/
