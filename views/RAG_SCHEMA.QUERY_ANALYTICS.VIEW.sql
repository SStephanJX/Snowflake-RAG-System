create or replace view CORTEX_RAG_DB.RAG_SCHEMA.QUERY_ANALYTICS(
	QUERY_DATE,
	TOTAL_QUERIES,
	AVG_RESPONSE_TIME_MS,
	AVG_CHUNKS_RETRIEVED,
	MODEL_USED
) as
SELECT 
    DATE(created_at) as query_date,
    COUNT(*) as total_queries,
    AVG(execution_time_ms) as avg_response_time_ms,
    AVG(retrieved_chunks) as avg_chunks_retrieved,
    model_used
FROM query_logs
GROUP BY DATE(created_at), model_used;