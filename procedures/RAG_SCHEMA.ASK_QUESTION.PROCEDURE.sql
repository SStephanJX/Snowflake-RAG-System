CREATE OR REPLACE PROCEDURE CORTEX_RAG_DB.RAG_SCHEMA.ASK_QUESTION("USER_QUESTION" VARCHAR, "TOP_K" NUMBER(38,0), "MODEL_NAME" VARCHAR)
RETURNS TABLE ("ANSWER" VARCHAR, "SOURCES" ARRAY, "QUERY" VARCHAR)
LANGUAGE SQL
EXECUTE AS OWNER
AS '
DECLARE
    context_text TEXT DEFAULT '''';
    sources_array ARRAY;
    final_answer TEXT;
BEGIN
    -- Create temp table for relevant chunks
    CREATE TEMPORARY TABLE IF NOT EXISTS temp_chunks AS
        SELECT 
            doc_name,
            chunk_text,
            chunk_index,
            VECTOR_COSINE_SIMILARITY(
                embedding, 
                SNOWFLAKE.CORTEX.EMBED_TEXT_768(''snowflake-arctic-embed-m'', :user_question)
            ) as similarity_score
        FROM documents
        WHERE VECTOR_COSINE_SIMILARITY(
                embedding, 
                SNOWFLAKE.CORTEX.EMBED_TEXT_768(''snowflake-arctic-embed-m'', :user_question)
            ) >= 0.3
        ORDER BY similarity_score DESC
        LIMIT :top_k;
    
    -- Aggregate context and sources
    LET aggregated RESULTSET := (
        SELECT 
            LISTAGG(
                ''[Source: '' || doc_name || '', Chunk '' || chunk_index || '']\\n'' || chunk_text, 
                ''\\n\\n''
            ) as full_context,
            ARRAY_AGG(
                OBJECT_CONSTRUCT(
                    ''document'', doc_name,
                    ''chunk'', chunk_index,
                    ''similarity'', ROUND(similarity_score, 3)
                )
            ) as all_sources
        FROM temp_chunks
    );
    
    -- Extract results
    LET c CURSOR FOR aggregated;
    OPEN c;
    FETCH c INTO context_text, sources_array;
    CLOSE c;
    
    -- Generate answer
    final_answer := SNOWFLAKE.CORTEX.COMPLETE(
        :model_name,
        ''You are a helpful assistant. Answer the question based only on the following context. '' ||
        ''If the answer is not in the context, say "I cannot find this information in the provided documents."\\n\\n'' ||
        ''Context:\\n'' || IFNULL(:context_text, '''') || 
        ''\\n\\nQuestion: '' || :user_question || 
        ''\\n\\nAnswer:''
    );
    
    -- Clean up temp table
    DROP TABLE IF EXISTS temp_chunks;
    
    -- Return results
    LET final_result RESULTSET := (
        SELECT 
            :final_answer as answer,
            :sources_array as sources,
            :user_question as query
    );
    
    RETURN TABLE(final_result);
END;
';