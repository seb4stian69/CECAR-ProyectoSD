# Agregar método resource_owner a Doorkeeper::AccessToken
module Doorkeeper
  class AccessToken
    def resource_owner
      return @resource_owner if defined?(@resource_owner)
      
      if resource_owner_id
        @resource_owner = Spree::User.find_by(id: resource_owner_id)
      else
        @resource_owner = nil
      end
      
      @resource_owner
    end
  end
end

# Fix para el helper de locale de Spree
Rails.application.config.to_prepare do
  Spree::Api::V2::BaseController.class_eval do
    private
    
    def try_spree_current_user
      spree_current_user
    rescue StandardError
      nil
    end
  end
end
