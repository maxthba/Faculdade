CREATE TABLE ESPECIES(
    CODIGO NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    NOME VARCHAR2(100) NOT NULL UNIQUE,
    PAIS_DE_ORIGEM VARCHAR2(100) NOT NULL
);

INSERT INTO ESPECIES(NOME, PAIS_DE_ORIGEM) 
VALUES('Arara-azul', 'Brasil');
INSERT INTO ESPECIES(NOME, PAIS_DE_ORIGEM)
VALUES('Capivara', 'Brasil');
INSERT INTO ESPECIES(NOME, PAIS_DE_ORIGEM)
VALUES('Gavião Carcará', 'Brasil');
COMMIT;


declare
    v_pais ESPECIES.PAIS_DE_ORIGEM%TYPE;
begin
    SELECT PAIS_DE_ORIGEM INTO v_pais 
    FROM ESPECIES 
    WHERE NOME = 'Arara-azul';
    DBMS_OUTPUT.PUT_LINE('O país de origem da Arara-azul é: ' || v_pais);
end;
/

declare
    r_especie ESPECIES%ROWTYPE;
begin
    SELECT * INTO r_especie
    FROM ESPECIES
    WHERE NOME = 'Arara-azul'; 
    DBMS_OUTPUT.PUT_LINE('Todos os dados da Arara-azul: ');
    DBMS_OUTPUT.PUT_LINE(r_especie.CODIGO || ' - ' || r_especie.NOME || ' - ' || r_especie.PAIS_DE_ORIGEM); 
end;
/


