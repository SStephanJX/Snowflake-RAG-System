CREATE OR REPLACE FUNCTION CORTEX_RAG_DB.RAG_SCHEMA.CHUNK_TEXT_SQL("CONTENT" VARCHAR, "CHUNK_SIZE" NUMBER(38,0), "CHUNK_OVERLAP" NUMBER(38,0))
RETURNS TABLE ("CHUNK_TEXT" VARCHAR, "CHUNK_INDEX" NUMBER(38,0))
LANGUAGE SQL
AS '
WITH chunks AS (
    SELECT 
        SUBSTR(content, 
               GREATEST(1, (seq - 1) * (chunk_size - chunk_overlap) + 1), 
               chunk_size) as chunk_text,
        seq as chunk_index
    FROM (
        SELECT SEQ4() as seq
        FROM TABLE(GENERATOR(ROWCOUNT => 100))  -- Max 100 chunks per doc
        WHERE (seq - 1) * (chunk_size - chunk_overlap) + 1 <= LENGTH(content)
    )
)
SELECT chunk_text, chunk_index
FROM chunks
WHERE LENGTH(TRIM(chunk_text)) > 0
';