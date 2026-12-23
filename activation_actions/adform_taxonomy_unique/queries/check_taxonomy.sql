-- Validation: count rows, duplicate ref_id values, and invalid values. Returns one row.
-- If problem_count > 0, the workflow stops before the export (see stop_if_invalid in the .dig file).
WITH s AS (
  SELECT
    count(*) AS total_rows,
    count(DISTINCT ref_id) AS unique_ref_ids,
    count_if(
      ref_id IS NULL OR name IS NULL OR category IS NULL
      OR trim(ref_id) = '' OR trim(name) = '' OR trim(category) = ''
      OR NOT regexp_like(ref_id, '^[A-Za-z0-9._-]+$')
      OR regexp_like(concat(name, category), '[,\t"\r\n]')
    ) AS invalid_rows
  FROM adform_taxonomy_unique
)
SELECT
  total_rows,
  unique_ref_ids,
  total_rows - unique_ref_ids AS duplicate_rows,
  invalid_rows,
  CASE WHEN total_rows = 0 THEN 1 ELSE 0 END AS empty_flag,
  (total_rows - unique_ref_ids) + invalid_rows + CASE WHEN total_rows = 0 THEN 1 ELSE 0 END AS problem_count
FROM s
