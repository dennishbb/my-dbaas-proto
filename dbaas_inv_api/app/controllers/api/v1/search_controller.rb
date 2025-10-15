module Api
  module V1
    class SearchController < ApplicationController
      def index
        q     = params[:q].to_s.strip
        env   = params[:environment].presence
        rtype = params[:resource_type].presence
        limit = (params[:limit] || 100).to_i.clamp(1, 500)

        sql = <<-SQL.squish
          WITH params AS (
            SELECT
              unaccent(:q) AS uq,
              unaccent(regexp_replace(:q, '[._-]', ' ', 'g')) AS uq_norm,
              CASE WHEN length(:q) < 3 THEN true ELSE false END AS short_q
          ),
          q1 AS (SELECT websearch_to_tsquery('english', uq) AS tsq FROM params),
          q2 AS (SELECT plainto_tsquery('simple', uq_norm)   AS tsq FROM params),
          q3 AS (SELECT to_tsquery('simple', uq || ':*')     AS tsq FROM params WHERE (SELECT short_q FROM params))
          SELECT
            i.id, i.resource_name, i.environment, i.provider, i.resource_type, i.app_name,
            i.last_updated, i.deleted,
            ts_headline('english', i.resource_name, (q1.tsq || q2.tsq), 'ShortWord=2, MaxFragments=2') AS hit_name
          FROM dbaasinv.db_inventory i, q1, q2
          WHERE i.deleted IS NOT TRUE
            #{'AND i.environment = :env' if env}
            #{'AND i.resource_type = :rtype' if rtype}
            AND (i.tsv_document @@ (q1.tsq || q2.tsq)
                 OR (EXISTS (SELECT 1 FROM q3) AND i.tsv_document @@ (SELECT tsq FROM q3)))
          ORDER BY ts_rank(i.tsv_document, (q1.tsq || q2.tsq)) DESC NULLS LAST
          LIMIT :lim
        SQL

        binds = { q:, lim: limit }
        binds[:env] = env if env
        binds[:rtype] = rtype if rtype

        rows = ActiveRecord::Base.connection.select_all(ActiveRecord::Base.send(:sanitize_sql_array, [sql, binds])).to_a

        if rows.empty? && q.present?
          rel = DbInventory.active
          rel = rel.where(environment: env) if env
          rel = rel.where(resource_type: rtype) if rtype
          rows = rel
            .where("similarity(unaccent(resource_name), unaccent(?)) > 0.1", q)
            .order(Arel.sql("similarity(unaccent(resource_name), unaccent(#{ActiveRecord::Base.connection.quote(q)})) DESC"))
            .limit(limit)
            .pluck(:id, :resource_name, :environment, :provider, :resource_type, :app_name, :last_updated, :deleted)
            .map { |id, name, environment, provider, resource_type, app_name, last_updated, deleted|
              { "id"=>id, "resource_name"=>name, "environment"=>environment, "provider"=>provider,
                "resource_type"=>resource_type, "app_name"=>app_name, "last_updated"=>last_updated, "deleted"=>deleted,
                "hit_name"=>name }
            }
        end

        render json: rows
      end
    end
  end
end
