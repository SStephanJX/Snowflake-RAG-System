create or replace view CORTEX_RAG_DB.RAG_SCHEMA.DOCUMENT_STATS(
	DOC_NAME,
	CHUNK_COUNT,
	AVG_CHUNK_LENGTH,
	FIRST_INDEXED,
	LAST_UPDATED
) as
SELECT 
    doc_name,
    COUNT(*) as chunk_count,
    AVG(LENGTH(chunk_text)) as avg_chunk_length,
    MIN(created_at) as first_indexed,
    MAX(updated_at) as last_updated
FROM documents
GROUP BY doc_name
ORDER BY last_updated DESC;