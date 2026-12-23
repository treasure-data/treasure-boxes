-- Columns for the Adform taxonomy file. Values are produced by build_unique_taxonomy.sql.
-- iab_taxonomy_id is not sent: Adform applies its default to a missing optional column.
SELECT
  ref_id,
  name,
  category,
  ttl,
  frequency,
  fee,
  status,
  data_type
FROM adform_taxonomy_unique
ORDER BY ref_id
