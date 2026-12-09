-- Banco Horizonte | 3. Conferencia da carga
-- A primeira consulta mostra as linhas por tabela (total 18.991).
-- As outras duas devem retornar zero.

SELECT tabela, linhas
FROM (
    SELECT 'BN_AGENCIA' AS tabela, COUNT(*) AS linhas FROM bn_agencia
    UNION ALL SELECT 'BN_CLIENTE', COUNT(*) FROM bn_cliente
    UNION ALL SELECT 'BN_CONTA', COUNT(*) FROM bn_conta
    UNION ALL SELECT 'BN_TRANSFERENCIA', COUNT(*) FROM bn_transferencia
    UNION ALL SELECT 'BN_MOVIMENTO', COUNT(*) FROM bn_movimento
    UNION ALL SELECT 'BN_ESTABELECIMENTO', COUNT(*) FROM bn_estabelecimento
    UNION ALL SELECT 'BN_CARTAO', COUNT(*) FROM bn_cartao
    UNION ALL SELECT 'BN_FATURA', COUNT(*) FROM bn_fatura
    UNION ALL SELECT 'BN_COMPRA', COUNT(*) FROM bn_compra
    UNION ALL SELECT 'BN_PAGAMENTO', COUNT(*) FROM bn_pagamento
)
ORDER BY tabela;

WITH transferencias_inconsistentes AS (
    SELECT t.id_transferencia
    FROM bn_transferencia t
    LEFT JOIN bn_movimento m ON m.id_transferencia = t.id_transferencia
    GROUP BY t.id_transferencia
    HAVING COUNT(m.id_movimento) <> 2
       OR SUM(CASE WHEN m.tipo = 'D' AND m.id_conta = t.id_origem
                        AND m.valor = t.valor AND m.dt_movimento = t.dt_transferencia
                   THEN 1 ELSE 0 END) <> 1
       OR SUM(CASE WHEN m.tipo = 'C' AND m.id_conta = t.id_destino
                        AND m.valor = t.valor AND m.dt_movimento = t.dt_transferencia
                   THEN 1 ELSE 0 END) <> 1
)
SELECT COUNT(*) AS transferencias_inconsistentes
FROM transferencias_inconsistentes;

WITH compras AS (
    SELECT id_fatura, SUM(valor) AS total
    FROM bn_compra
    WHERE status = 'APROVADA'
    GROUP BY id_fatura
),
pagamentos AS (
    SELECT id_fatura, SUM(valor) AS total
    FROM bn_pagamento
    GROUP BY id_fatura
)
SELECT COUNT(*) AS faturas_com_pagamento_excedente
FROM pagamentos p
LEFT JOIN compras c ON c.id_fatura = p.id_fatura
WHERE p.total > NVL(c.total, 0);
