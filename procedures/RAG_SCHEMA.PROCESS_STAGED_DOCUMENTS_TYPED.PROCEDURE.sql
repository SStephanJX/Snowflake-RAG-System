CREATE OR REPLACE PROCEDURE CORTEX_RAG_DB.RAG_SCHEMA.PROCESS_STAGED_DOCUMENTS_TYPED()
RETURNS VARCHAR
LANGUAGE SQL
AS $$
DECLARE
    resume_count INTEGER DEFAULT 0;
    general_count INTEGER DEFAULT 0;
    total_chunks_var INTEGER;
    staging_id_var VARCHAR;
    doc_name_var VARCHAR;
    doc_type_var VARCHAR;
    content_var VARCHAR;
    type_name_var VARCHAR;
    chunk_size_var INTEGER;
    chunk_overlap_var INTEGER;
BEGIN
    -- Create resultset of documents to process
    LET docs RESULTSET := (
        SELECT s.staging_id, s.doc_name, s.doc_type, s.content, t.type_name, t.chunk_size, t.chunk_overlap
        FROM document_staging s
        JOIN rag_document_type t ON s.document_type_id = t.typeid
        WHERE s.processed = FALSE AND t.is_active = TRUE
    );
    
    -- Create cursor from resultset
    LET c CURSOR FOR docs;
    
    -- Loop through each document
    FOR record IN c DO
        staging_id_var := record.staging_id;
        doc_name_var := record.doc_name;
        doc_type_var := record.doc_type;
        content_var := record.content;
        type_name_var := record.type_name;
        chunk_size_var := record.chunk_size;
        chunk_overlap_var := record.chunk_overlap;
        
        IF (type_name_var = 'Resume') THEN
            -- Get total chunks for resume
            SELECT COUNT(*) INTO total_chunks_var
            FROM TABLE(RAG_SCHEMA.CHUNK_RESUME_SIMPLE(:content_var));
            
            -- Insert resume chunks
            INSERT INTO documents (doc_name, doc_type, content, chunk_text, chunk_index, total_chunks, embedding, metadata)
            SELECT 
                :doc_name_var,
                :doc_type_var,
                :content_var,
                chunk_text,
                chunk_index,
                :total_chunks_var,
                SNOWFLAKE.CORTEX.EMBED_TEXT_768('snowflake-arctic-embed-m', chunk_text),
                OBJECT_CONSTRUCT('chunking_method', 'resume_sections', 'section_name', section_name, 'document_type', 'Resume')
            FROM TABLE(RAG_SCHEMA.CHUNK_RESUME_SIMPLE(:content_var));
            
            resume_count := resume_count + 1;
            
        ELSEIF (type_name_var = 'General') THEN
            -- Get total chunks for general doc
            SELECT COUNT(*) INTO total_chunks_var
            FROM TABLE(RAG_SCHEMA.CHUNK_TEXT_PYTHON(:content_var, :chunk_size_var, :chunk_overlap_var));
            
            -- Insert general chunks
            INSERT INTO documents (doc_name, doc_type, content, chunk_text, chunk_index, total_chunks, embedding, metadata)
            SELECT 
                :doc_name_var,
                :doc_type_var,
                :content_var,
                chunk_text,
                chunk_index,
                :total_chunks_var,
                SNOWFLAKE.CORTEX.EMBED_TEXT_768('snowflake-arctic-embed-m', chunk_text),
                OBJECT_CONSTRUCT('chunking_method', 'general', 'document_type', 'General', 'chunk_size', :chunk_size_var, 'chunk_overlap', :chunk_overlap_var)
            FROM TABLE(RAG_SCHEMA.CHUNK_TEXT_PYTHON(:content_var, :chunk_size_var, :chunk_overlap_var));
            
            general_count := general_count + 1;
        END IF;
        
        -- Mark individual document as processed
        UPDATE document_staging 
        SET processed = TRUE 
        WHERE staging_id = :staging_id_var;
        
    END FOR;
    
    RETURN 'Processed ' || resume_count || ' resumes and ' || general_count || ' general documents';
END;
$$;