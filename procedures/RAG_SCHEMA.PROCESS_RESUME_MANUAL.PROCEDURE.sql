CREATE OR REPLACE PROCEDURE CORTEX_RAG_DB.RAG_SCHEMA.PROCESS_RESUME_MANUAL("DOCUMENT_NAME" VARCHAR)
RETURNS VARCHAR
LANGUAGE SQL
AS '
DECLARE
    doc_content VARCHAR;
    chunk_count INTEGER DEFAULT 0;
BEGIN
    -- Get the document content
    SELECT content INTO doc_content 
    FROM document_staging 
    WHERE doc_name = :DOCUMENT_NAME;
    
    -- Clear existing chunks
    DELETE FROM documents WHERE doc_name = :DOCUMENT_NAME;
    
    -- Process using cursor for the chunks
    INSERT INTO documents (doc_name, doc_type, content, chunk_text, chunk_index, total_chunks, embedding, metadata)
    SELECT 
        s.doc_name,
        s.doc_type,
        s.content,
        chunks.chunk_text,
        chunks.chunk_index,
        (SELECT COUNT(*) FROM TABLE(RAG_SCHEMA.CHUNK_RESUME_SIMPLE(s.content))),
        SNOWFLAKE.CORTEX.EMBED_TEXT_768(''snowflake-arctic-embed-m'', chunks.chunk_text),
        OBJECT_CONSTRUCT(''chunking_method'', ''resume_sections'', ''section_name'', chunks.section_name, ''document_type'', ''Resume'')
    FROM document_staging s
    WHERE s.doc_name = :DOCUMENT_NAME
      AND s.content = :doc_content;
    
    -- Get the actual count
    SELECT COUNT(*) INTO chunk_count 
    FROM documents 
    WHERE doc_name = :DOCUMENT_NAME;
    
    -- Mark as processed
    UPDATE document_staging SET processed = TRUE WHERE doc_name = :DOCUMENT_NAME;
    
    RETURN ''Processed '' || :DOCUMENT_NAME || '' into '' || chunk_count || '' section-based chunks'';
END;
';