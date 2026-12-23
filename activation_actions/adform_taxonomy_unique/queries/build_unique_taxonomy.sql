-- Build one Adform taxonomy row per segment.
--
-- Input: ${activation_actions_table} (fully qualified database.table, passed by Activation Actions).
-- The database for this query is set in _export in the .dig file.
-- Output Mapping must contain these String Builder columns:
--   ref_id, name, category, ttl, frequency, fee, status, data_type
-- ref_id and name use the value types Segment Id and Segment Name.
-- The other columns use the String value type. Their values are set in Output Mapping,
-- not in this file. This query only casts them to the types Adform expects.
-- Every profile row carries the same values, so DISTINCT returns one row per segment.
SELECT DISTINCT
  CAST(ref_id AS VARCHAR) AS ref_id,
  CAST(name AS VARCHAR) AS name,
  CAST(category AS VARCHAR) AS category,   -- parent category path; levels separated by "/"
  CAST(ttl AS BIGINT) AS ttl,              -- time to live, in days (positive integer)
  CAST(frequency AS BIGINT) AS frequency,  -- positive integer
  CAST(fee AS DOUBLE) AS fee,              -- long or double; DOUBLE avoids truncating values such as 0.5
  CAST(status AS VARCHAR) AS status,       -- Active or Inactive
  CAST(data_type AS BIGINT) AS data_type   -- 1, 2, or 3
FROM ${activation_actions_table}
WHERE ref_id IS NOT NULL
