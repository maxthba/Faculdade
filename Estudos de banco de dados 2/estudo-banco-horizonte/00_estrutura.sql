-- Banco Horizonte | 1. Estrutura
-- Executar com F5 (Executar Script) no SQL Developer, uma unica vez por esquema.

CREATE TABLE bn_agencia (
    id_agencia NUMBER(6) CONSTRAINT pk_bn_agencia PRIMARY KEY,
    codigo     VARCHAR2(4) CONSTRAINT nn_bn_agencia_cod NOT NULL,
    nome       VARCHAR2(80) NOT NULL,
    cidade     VARCHAR2(60) NOT NULL,
    uf         CHAR(2) NOT NULL,
    CONSTRAINT uq_bn_agencia_cod UNIQUE (codigo)
);

CREATE TABLE bn_cliente (
    id_cliente NUMBER(8) CONSTRAINT pk_bn_cliente PRIMARY KEY,
    nome       VARCHAR2(100) NOT NULL,
    email      VARCHAR2(120) NOT NULL,
    segmento   VARCHAR2(12) NOT NULL,
    dt_cadastro DATE NOT NULL,
    CONSTRAINT uq_bn_cliente_email UNIQUE (email),
    CONSTRAINT ck_bn_cliente_seg CHECK (segmento IN ('VAREJO', 'EXCLUSIVO', 'PRIVATE'))
);

CREATE TABLE bn_conta (
    id_conta      NUMBER(8) CONSTRAINT pk_bn_conta PRIMARY KEY,
    id_cliente    NUMBER(8) NOT NULL REFERENCES bn_cliente (id_cliente),
    id_agencia    NUMBER(6) NOT NULL REFERENCES bn_agencia (id_agencia),
    numero        VARCHAR2(12) NOT NULL,
    dt_abertura   DATE NOT NULL,
    status        VARCHAR2(10) NOT NULL,
    saldo_inicial NUMBER(14,2) DEFAULT 0 NOT NULL,
    CONSTRAINT uq_bn_conta_num UNIQUE (id_agencia, numero),
    CONSTRAINT ck_bn_conta_status CHECK (status IN ('ATIVA', 'BLOQUEADA', 'ENCERRADA')),
    CONSTRAINT ck_bn_conta_saldo CHECK (saldo_inicial >= 0)
);

CREATE TABLE bn_transferencia (
    id_transferencia NUMBER(10) CONSTRAINT pk_bn_transferencia PRIMARY KEY,
    id_origem        NUMBER(8) NOT NULL REFERENCES bn_conta (id_conta),
    id_destino       NUMBER(8) NOT NULL REFERENCES bn_conta (id_conta),
    dt_transferencia DATE NOT NULL,
    valor            NUMBER(12,2) NOT NULL,
    CONSTRAINT ck_bn_transf_contas CHECK (id_origem <> id_destino),
    CONSTRAINT ck_bn_transf_valor CHECK (valor > 0)
);

CREATE TABLE bn_movimento (
    id_movimento     NUMBER(12) CONSTRAINT pk_bn_movimento PRIMARY KEY,
    id_conta         NUMBER(8) NOT NULL REFERENCES bn_conta (id_conta),
    id_transferencia NUMBER(10) REFERENCES bn_transferencia (id_transferencia),
    dt_movimento     DATE NOT NULL,
    tipo             CHAR(1) NOT NULL,
    categoria        VARCHAR2(15) NOT NULL,
    valor            NUMBER(12,2) NOT NULL,
    descricao        VARCHAR2(100) NOT NULL,
    CONSTRAINT ck_bn_mov_tipo CHECK (tipo IN ('C', 'D')),
    CONSTRAINT ck_bn_mov_valor CHECK (valor > 0),
    CONSTRAINT ck_bn_mov_categoria CHECK (
        (categoria = 'TRANSFERENCIA' AND id_transferencia IS NOT NULL)
        OR (categoria = 'DEPOSITO' AND tipo = 'C' AND id_transferencia IS NULL)
        OR (categoria IN ('SAQUE', 'TARIFA') AND tipo = 'D' AND id_transferencia IS NULL)
    )
);

CREATE TABLE bn_estabelecimento (
    id_estabelecimento NUMBER(8) CONSTRAINT pk_bn_estab PRIMARY KEY,
    nome               VARCHAR2(100) NOT NULL,
    categoria          VARCHAR2(20) NOT NULL,
    CONSTRAINT ck_bn_estab_cat CHECK (
        categoria IN ('MERCADO', 'TRANSPORTE', 'RESTAURANTE', 'SAUDE', 'LAZER', 'SERVICOS')
    )
);

CREATE TABLE bn_cartao (
    id_cartao     NUMBER(8) CONSTRAINT pk_bn_cartao PRIMARY KEY,
    id_conta      NUMBER(8) NOT NULL REFERENCES bn_conta (id_conta),
    final_cartao  CHAR(4) NOT NULL,
    bandeira      VARCHAR2(12) NOT NULL,
    status        VARCHAR2(10) NOT NULL,
    limite_total  NUMBER(12,2) NOT NULL,
    CONSTRAINT ck_bn_cartao_status CHECK (status IN ('ATIVO', 'BLOQUEADO', 'CANCELADO')),
    CONSTRAINT ck_bn_cartao_limite CHECK (limite_total > 0)
);

CREATE TABLE bn_fatura (
    id_fatura      NUMBER(10) CONSTRAINT pk_bn_fatura PRIMARY KEY,
    id_cartao      NUMBER(8) NOT NULL REFERENCES bn_cartao (id_cartao),
    competencia    DATE NOT NULL,
    dt_fechamento  DATE NOT NULL,
    dt_vencimento  DATE NOT NULL,
    CONSTRAINT uq_bn_fatura_comp UNIQUE (id_cartao, competencia),
    CONSTRAINT ck_bn_fatura_datas CHECK (
        competencia <= dt_fechamento AND dt_fechamento < dt_vencimento
    )
);

CREATE TABLE bn_compra (
    id_compra          NUMBER(12) CONSTRAINT pk_bn_compra PRIMARY KEY,
    id_fatura          NUMBER(10) NOT NULL REFERENCES bn_fatura (id_fatura),
    id_estabelecimento NUMBER(8) NOT NULL REFERENCES bn_estabelecimento (id_estabelecimento),
    dt_compra          DATE NOT NULL,
    status             VARCHAR2(10) NOT NULL,
    valor              NUMBER(12,2) NOT NULL,
    CONSTRAINT ck_bn_compra_status CHECK (status IN ('APROVADA', 'CANCELADA', 'RECUSADA')),
    CONSTRAINT ck_bn_compra_valor CHECK (valor > 0)
);

CREATE TABLE bn_pagamento (
    id_pagamento NUMBER(12) CONSTRAINT pk_bn_pagamento PRIMARY KEY,
    id_fatura    NUMBER(10) NOT NULL REFERENCES bn_fatura (id_fatura),
    dt_pagamento DATE NOT NULL,
    valor        NUMBER(12,2) NOT NULL,
    canal        VARCHAR2(10) NOT NULL,
    CONSTRAINT ck_bn_pag_valor CHECK (valor > 0),
    CONSTRAINT ck_bn_pag_canal CHECK (canal IN ('PIX', 'BOLETO'))
);

CREATE INDEX ix_bn_conta_cliente ON bn_conta (id_cliente);
CREATE INDEX ix_bn_transf_origem ON bn_transferencia (id_origem);
CREATE INDEX ix_bn_transf_destino ON bn_transferencia (id_destino);
CREATE INDEX ix_bn_mov_conta_data ON bn_movimento (id_conta, dt_movimento);
CREATE INDEX ix_bn_mov_transf ON bn_movimento (id_transferencia);
CREATE INDEX ix_bn_cartao_conta ON bn_cartao (id_conta);
CREATE INDEX ix_bn_compra_fatura ON bn_compra (id_fatura);
CREATE INDEX ix_bn_compra_estab ON bn_compra (id_estabelecimento);
CREATE INDEX ix_bn_pag_fatura ON bn_pagamento (id_fatura);

CREATE SEQUENCE bn_seq_transferencia START WITH 1000000 INCREMENT BY 1;
CREATE SEQUENCE bn_seq_movimento START WITH 1000000 INCREMENT BY 1;
CREATE SEQUENCE bn_seq_pagamento START WITH 1000000 INCREMENT BY 1;
