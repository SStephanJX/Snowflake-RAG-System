CREATE OR REPLACE PROCEDURE CORTEX_RAG_DB.RAG_SCHEMA.EXECUTE_RAG("USER_QUESTION" VARCHAR, "TOP_K" NUMBER(38,0) DEFAULT 5, "MODEL_NAME" VARCHAR DEFAULT 'llama3-8b')
RETURNS TABLE ("ANSWER" VARCHAR, "SOURCES" ARRAY)
LANGUAGE SQL
EXECUTE AS OWNER
AS '
DECLARE
    start_time TIMESTAMP;
    end_time TIMESTAMP;
    rag_result RESULTSET;
    
    -- Variables to hold the output for logging
    final_answer TEXT;
    final_sources ARRAY;
    chunks_retrieved INTEGER;
BEGIN
    -- 1. Start Timer
    start_time := CURRENT_TIMESTAMP();

    -- 2. Run the RAG Function
    rag_result := (
        SELECT answer, sources 
        FROM TABLE(ask_question(:user_question, :top_k, :model_name))
    );
    
    -- 3. Extract results into variables for logging
    LET c1 CURSOR FOR rag_result;
    OPEN c1;
    FETCH c1 INTO final_answer, final_sources;
    CLOSE c1;

    -- 4. Calculate chunks count (based on sources array length)
    chunks_retrieved := ARRAY_SIZE(final_sources);

    -- 5. Stop Timer
    end_time := CURRENT_TIMESTAMP();

    -- 6. Log the interaction
    INSERT INTO query_logs (
        user_query, 
        retrieved_chunks, 
        response_text, 
        execution_time_ms, 
        model_used
    )
    VALUES (
        :user_question,
        :chunks_retrieved,
        :final_answer,
        DATEDIFF(MILLISECOND, :start_time, :end_time),
        :model_name
    );

    -- 7. Return results to user
    RETURN TABLE(rag_result);
END;
';