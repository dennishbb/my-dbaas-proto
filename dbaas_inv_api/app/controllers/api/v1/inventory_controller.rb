module Api
  module V1
    class InventoryController < ApplicationController
      def index
        q     = params[:q]
        env   = params[:environment]
        rtype = params[:resource_type]
        items = DbInventory.search_fts(q: q.to_s, environment: env, resource_type: rtype, limit: (params[:limit] || 100).to_i)
        render json: items.map { |i|
          {
            id: i.id,
            resource_name: i.resource_name,
            environment: i.environment,
            provider: i.provider,
            resource_type: i.resource_type,
            app_name: i.app_name,
            engine: i.engine,
            engine_version: i.engine_version,
            endpoint: i.endpoint,
            deleted: i.deleted,
            last_updated: i.last_updated
          }
        }
      end

      def show
        i = DbInventory.find(params[:id])
        render json: {
          id: i.id,
          resource_name: i.resource_name,
          environment: i.environment,
          provider: i.provider,
          resource_type: i.resource_type,
          app_name: i.app_name,
          attributes: i.read_attribute(:attributes),
          tags: i.tags,
          create_time: i.create_time,
          last_updated: i.last_updated,
          deleted: i.deleted,
          updated_by: i.updated_by
        }
      end
    end
  end
end
