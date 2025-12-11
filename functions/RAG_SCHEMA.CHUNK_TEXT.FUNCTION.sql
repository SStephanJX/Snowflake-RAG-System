CREATE OR REPLACE FUNCTION CORTEX_RAG_DB.RAG_SCHEMA.CHUNK_TEXT("CONTENT" VARCHAR, "CHUNK_SIZE" NUMBER(38,0), "CHUNK_OVERLAP" NUMBER(38,0))
RETURNS TABLE ("CHUNK_TEXT" VARCHAR, "CHUNK_INDEX" NUMBER(38,0))
LANGUAGE PYTHON
RUNTIME_VERSION = '3.9'
HANDLER = 'chunk_handler'
AS '
class chunk_handler:
    def process(self, content, chunk_size, chunk_overlap):
        if not content:
            return
        
        chunks = []
        start = 0
        chunk_idx = 0
        
        while start < len(content):
            end = min(start + chunk_size, len(content))
            chunk = content[start:end]
            
            # Try to break at sentence boundary
            if end < len(content):
                for delimiter in [''. '', ''.\\n'', ''! '', ''?\\n'']:
                    last_delim = chunk.rfind(delimiter)
                    if last_delim > chunk_size / 2:
                        end = start + last_delim + len(delimiter)
                        chunk = content[start:end]
                        break
            
            if chunk.strip():
                yield (chunk.strip(), chunk_idx)
                chunk_idx += 1
            
            start = end - chunk_overlap
            if start >= len(content):
                break
';