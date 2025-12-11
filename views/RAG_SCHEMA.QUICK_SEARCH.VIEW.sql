create or replace view CORTEX_RAG_DB.RAG_SCHEMA.QUICK_SEARCH(
	DOC_NAME,
	CHUNK_TEXT,
	CHUNK_INDEX,
	METADATA
) as
SELECT 
    doc_name,
    chunk_text,
    chunk_index,
    metadata
FROM documents;