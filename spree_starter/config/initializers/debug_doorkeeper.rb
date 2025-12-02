# Debug temporal para Doorkeeper
Rails.application.config.after_initialize do
  Spree::Api::V2::BaseController.class_eval do
    def spree_current_user
      return @spree_current_user if defined?(@spree_current_user)

      @spree_current_user ||= ActiveRecord::Base.connected_to(role: :writing) do
        doorkeeper_authorize!
        
        user = doorkeeper_token&.resource_owner
        
        Rails.logger.info "=" * 60
        Rails.logger.info "DOORKEEPER DEBUG:"
        Rails.logger.info "  Token: #{doorkeeper_token&.token&.[](0..20)}"
        Rails.logger.info "  resource_owner_id: #{doorkeeper_token&.resource_owner_id}"
        Rails.logger.info "  User: #{user&.email}"
        Rails.logger.info "  User roles: #{user&.spree_roles&.pluck(:name)}"
        Rails.logger.info "=" * 60
        
        user
      end
    end
  end
end
