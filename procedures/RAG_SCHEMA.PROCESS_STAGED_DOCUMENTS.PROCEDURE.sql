CREATE OR REPLACE PROCEDURE CORTEX_RAG_DB.RAG_SCHEMA.PROCESS_STAGED_DOCUMENTS("CHUNK_SIZE" NUMBER(38,0) DEFAULT 1000, "CHUNK_OVERLAP" NUMBER(38,0) DEFAULT 200)
RETURNS VARCHAR
LANGUAGE SQL
EXECUTE AS CALLER
AS '
DECLARE
    processed_count INTEGER DEFAULT 0;
    total_chunks INTEGER DEFAULT 0;
    staging_id_var VARCHAR;
    doc_name_var VARCHAR;
    doc_type_var VARCHAR;
    content_var TEXT;
BEGIN
    -- Create a resultset of unprocessed documents
    LET rs RESULTSET := (
        SELECT staging_id, doc_name, doc_type, content 
        FROM document_staging 
        WHERE processed = FALSE
    );
    
    -- Cursor to iterate through unprocessed documents
    LET c1 CURSOR FOR rs;
    
    -- Loop through each document
    FOR record IN c1 DO
        staging_id_var := record.staging_id;
        doc_name_var := record.doc_name;
        doc_type_var := record.doc_type;
        content_var := record.content;
        
        -- Insert chunks with embeddings
        INSERT INTO documents (
            doc_name, 
            doc_type, 
            content, 
            chunk_text, 
            chunk_index, 
            total_chunks,
            embedding
        )
        SELECT 
            :doc_name_var,
            :doc_type_var,
            :content_var,
            chunks.chunk_text,
            chunks.chunk_index,
            (SELECT COUNT(*) FROM TABLE(chunk_text_python(:content_var, :chunk_size, :chunk_overlap))),
            SNOWFLAKE.CORTEX.EMBED_TEXT_768(''snowflake-arctic-embed-m'', chunks.chunk_text)
        FROM TABLE(chunk_text_python(:content_var, :chunk_size, :chunk_overlap)) chunks;
        
        -- Mark as processed
        UPDATE document_staging 
        SET processed = TRUE 
        WHERE staging_id = :staging_id_var;
        
        processed_count := processed_count + 1;
    END FOR;
    
    SELECT COUNT(*) INTO :total_chunks FROM documents;
    
    RETURN ''Processed '' || processed_count || '' documents with '' || total_chunks || '' total chunks'';
END;
';