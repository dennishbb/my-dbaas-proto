class DbInventory < ApplicationRecord
  self.table_name  = 'dbaasinv.db_inventory'
  self.primary_key = 'id'

  scope :active, -> { where(deleted: [false, nil]) }

  def attributes_json
    v = read_attribute(:attributes)
    v.is_a?(Hash) ? v : (v || {})
  end

  def endpoint       = attributes_json['endpoint']
  def engine         = attributes_json['engine']
  def engine_version = attributes_json['engine_version']

  # Advanced FTS + trigram fallback
  def self.search_fts(q:, environment: nil, resource_type: nil, limit: 100)
    rel = active
    rel = rel.where(environment: environment) if environment.present?
    rel = rel.where(resource_type: resource_type) if resource_type.present?
    return rel.limit(limit) if q.blank?

    sql = <<-SQL.squish
      WITH params AS (
        SELECT
          unaccent(:q)                                     AS uq,
          unaccent(regexp_replace(:q, '[._-]', ' ', 'g')) AS uq_norm,
          CASE WHEN length(:q) < 3 THEN true ELSE false END AS short_q
      ),
      q1 AS (SELECT websearch_to_tsquery('english', uq) AS tsq FROM params),
      q2 AS (SELECT plainto_tsquery('simple', uq_norm)  AS tsq FROM params),
      q3 AS (SELECT to_tsquery('simple', uq || ':*')    AS tsq FROM params WHERE (SELECT short_q FROM params))
      SELECT i.*
      FROM dbaasinv.db_inventory i, q1, q2
      WHERE i.deleted IS NOT TRUE
        AND (i.tsv_document @@ (q1.tsq || q2.tsq)
             OR (EXISTS (SELECT 1 FROM q3) AND i.tsv_document @@ (SELECT tsq FROM q3)))
      ORDER BY ts_rank(i.tsv_document, (q1.tsq || q2.tsq)) DESC NULLS LAST
      LIMIT :lim
    SQL

    results = find_by_sql([sql, { q:, lim: limit }])
    if results.empty?
      rel
        .where("similarity(unaccent(resource_name), unaccent(?)) > 0.1", q)
        .order(Arel.sql("similarity(unaccent(resource_name), unaccent(#{connection.quote(q)})) DESC"))
        .limit(limit)
    else
      where(id: results.map(&:id))
    end
  end
end
