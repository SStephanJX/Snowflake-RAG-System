CREATE OR REPLACE FUNCTION CORTEX_RAG_DB.RAG_SCHEMA.CHUNK_TEXT_PYTHON("CONTENT" VARCHAR, "CHUNK_SIZE" NUMBER(38,0), "CHUNK_OVERLAP" NUMBER(38,0))
RETURNS TABLE ("CHUNK_TEXT" VARCHAR, "CHUNK_INDEX" NUMBER(38,0))
LANGUAGE PYTHON
RUNTIME_VERSION = '3.10'
HANDLER = 'ChunkText'
AS '
class ChunkText:
    def process(self, content: str, chunk_size: int, chunk_overlap: int):
        if not content or not content.strip():
            return
            
        start = 0
        chunk_idx = 0
        content_length = len(content)
        
        while start < content_length:
            # Calculate end position
            end = min(start + chunk_size, content_length)
            
            # Extract chunk
            chunk = content[start:end]
            
            # Try to break at natural boundaries if we''re not at the end
            if end < content_length:
                # Prefer sentence boundaries
                for delimiter in [''. '', ''.\\n'', ''! '', ''? '', ''\\n\\n'', ''\\n'']:
                    last_delim = chunk.rfind(delimiter)
                    if last_delim > chunk_size * 0.4:  # 40% threshold for breaking
                        end = start + last_delim + len(delimiter)
                        chunk = content[start:end]
                        break
            
            # Only yield non-empty chunks
            clean_chunk = chunk.strip()
            if clean_chunk:
                yield (clean_chunk, chunk_idx)
                chunk_idx += 1
            
            # Move start position, considering overlap
            start = end - chunk_overlap
            
            # Safety check to prevent infinite loops
            if start >= content_length or chunk_idx > 1000:  # Max 1000 chunks per doc
                break
';