-- Build one Adform taxonomy row per segment.
--
-- Input: ${activation_actions_table} (fully qualified database.table, passed by Activation Actions).
-- The database for this query is set in _export in the .dig file.
-- Output Mapping must contain two String Builder columns:
--   taxonomy_ref_id  (String Builder value: Segment Id)
--   taxonomy_name    (String Builder value: Segment Name)
-- Every profile row carries the same segment values, so DISTINCT returns one row per segment.
--
-- Taxonomy values shared by all audiences are defined here, not in the .dig file.
SELECT DISTINCT
  CAST(taxonomy_ref_id AS VARCHAR) AS ref_id,
  CAST(taxonomy_name AS VARCHAR) AS name,
  'Treasure AI/Segments' AS category,   -- parent category path; levels separated by "/"
  CAST(21 AS BIGINT) AS ttl,            -- time to live, in days (positive integer)
  CAST(1 AS BIGINT) AS frequency,       -- positive integer
  CAST(0 AS DOUBLE) AS fee,             -- long or double; DOUBLE avoids truncating values such as 0.5
  'Active' AS status,                   -- Active or Inactive
  CAST(1 AS BIGINT) AS data_type,       -- 1, 2, or 3
  CAST(NULL AS VARCHAR) AS iab_taxonomy_id   -- NULL: the Adform default applies
FROM ${activation_actions_table}
WHERE taxonomy_ref_id IS NOT NULL
