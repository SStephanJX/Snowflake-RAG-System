CREATE OR REPLACE FUNCTION CORTEX_RAG_DB.RAG_SCHEMA.CHUNK_RESUME_SIMPLE("CONTENT" VARCHAR)
RETURNS TABLE ("CHUNK_TEXT" VARCHAR, "CHUNK_INDEX" NUMBER(38,0), "SECTION_NAME" VARCHAR)
LANGUAGE SQL
AS '
WITH doc_lines AS (
    SELECT 
        SEQ4() as line_num,
        INDEX as line_index,
        VALUE as line_text
    FROM TABLE(SPLIT_TO_TABLE(CONTENT, ''
''))
),
section_markers AS (
    SELECT 
        line_num,
        line_text,
        CASE 
            WHEN UPPER(line_text) LIKE ''%PROFESSIONAL SUMMARY%'' THEN ''PROFESSIONAL_SUMMARY''
            WHEN UPPER(line_text) LIKE ''%TECHNICAL SKILL%'' THEN ''TECHNICAL_SKILLS''
            WHEN UPPER(line_text) LIKE ''%EXPERIENCE%'' THEN ''EXPERIENCE''
            WHEN UPPER(line_text) LIKE ''%PROFESSIONAL DEVELOPMENT%'' THEN ''PROFESSIONAL_DEVELOPMENT''
            WHEN UPPER(line_text) LIKE ''%EDUCATION%'' THEN ''EDUCATION''
            ELSE NULL
        END as section_name
    FROM doc_lines
),
section_groups AS (
    SELECT 
        line_num,
        line_text,
        section_name,
        COUNT(section_name) OVER (ORDER BY line_num) as section_group
    FROM section_markers
),
section_contents AS (
    SELECT 
        MAX(section_name) as section_name,
        LISTAGG(line_text, ''
'') WITHIN GROUP (ORDER BY line_num) as section_text,
        MIN(section_group) as section_id
    FROM section_groups
    GROUP BY section_group
    HAVING MAX(section_name) IS NOT NULL
)
SELECT 
    section_text as chunk_text,
    section_id as chunk_index,
    section_name
FROM section_contents
WHERE LENGTH(TRIM(section_text)) > 50
';