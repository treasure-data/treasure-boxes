-- Columns for the Adform taxonomy file. Values are produced by build_unique_taxonomy.sql.
SELECT
  ref_id,
  name,
  category,
  ttl,
  frequency,
  fee,
  status,
  data_type,
  iab_taxonomy_id
FROM adform_taxonomy_unique
ORDER BY ref_id
