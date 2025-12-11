CREATE OR REPLACE PROCEDURE CORTEX_RAG_DB.RAG_SCHEMA.SEARCH_DOCUMENTS("QUERY_TEXT" VARCHAR, "TOP_K" NUMBER(38,0), "MIN_SIMILARITY" FLOAT)
RETURNS TABLE ("DOC_NAME" VARCHAR, "CHUNK_TEXT" VARCHAR, "CHUNK_INDEX" NUMBER(38,0), "SIMILARITY_SCORE" FLOAT, "METADATA" VARIANT)
LANGUAGE SQL
EXECUTE AS OWNER
AS '
BEGIN
    LET result_set RESULTSET := (
        SELECT 
            doc_name,
            chunk_text,
            chunk_index,
            VECTOR_COSINE_SIMILARITY(
                embedding, 
                SNOWFLAKE.CORTEX.EMBED_TEXT_768(''snowflake-arctic-embed-m'', :query_text)
            ) as similarity_score,
            metadata
        FROM documents
        WHERE VECTOR_COSINE_SIMILARITY(
                embedding, 
                SNOWFLAKE.CORTEX.EMBED_TEXT_768(''snowflake-arctic-embed-m'', :query_text)
            ) >= :min_similarity
        ORDER BY similarity_score DESC
        LIMIT :top_k
    );
    
    RETURN TABLE(result_set);
END;
';