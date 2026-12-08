-- Exercicio 2 | Classificacao das faturas com CASE WHEN
-- Compras e pagamentos sao agregados separadamente antes do join,
-- para que a fatura 1 (dois pagamentos) nao duplique o total de compras.
-- Esperado para o cartao 1 em 05/07/2025:
--   1 PAGA | 2 VENCIDA | 3 VENCIDA | 4 SEM_CONSUMO | 5 PAGA | 6 A_VENCER | 7 ABERTA

WITH parametros AS (
    SELECT 1 AS id_cartao, DATE '2025-07-05' AS dt_corte FROM dual
),
compras AS (
    SELECT co.id_fatura, SUM(co.valor) AS total
      FROM bn_compra co
     CROSS JOIN parametros p
     WHERE co.status = 'APROVADA'
       AND co.dt_compra < TRUNC(p.dt_corte) + 1
     GROUP BY co.id_fatura
),
pagamentos AS (
    SELECT pg.id_fatura, SUM(pg.valor) AS total
      FROM bn_pagamento pg
     CROSS JOIN parametros p
     WHERE pg.dt_pagamento < TRUNC(p.dt_corte) + 1
     GROUP BY pg.id_fatura
),
base AS (
    SELECT f.id_fatura, f.competencia, f.dt_fechamento, f.dt_vencimento,
           NVL(c.total, 0) AS total_aprovado,
           NVL(pg.total, 0) AS total_pago,
           p.dt_corte
      FROM bn_fatura f
      JOIN parametros p ON p.id_cartao = f.id_cartao
      LEFT JOIN compras c ON c.id_fatura = f.id_fatura
      LEFT JOIN pagamentos pg ON pg.id_fatura = f.id_fatura
)
SELECT id_fatura,
       TO_CHAR(competencia, 'MM/YYYY') AS competencia,
       dt_vencimento                  AS vencimento,
       total_aprovado,
       total_pago,
       total_aprovado - total_pago    AS saldo,
       CASE
           WHEN total_aprovado = 0                THEN 'SEM_CONSUMO'
           WHEN total_aprovado - total_pago <= 0  THEN 'PAGA'
           WHEN TRUNC(dt_corte) <= dt_fechamento  THEN 'ABERTA'
           WHEN TRUNC(dt_corte) > dt_vencimento   THEN 'VENCIDA'
           ELSE 'A_VENCER'
       END AS situacao
  FROM base
 ORDER BY competencia;
