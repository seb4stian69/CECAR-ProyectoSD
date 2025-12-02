Rails.application.config.to_prepare do
  Spree::Api::V2::Platform::ProductsController.class_eval do
    rescue_from StandardError do |exception|
      Rails.logger.error "=" * 80
      Rails.logger.error "EXCEPTION: #{exception.class}"
      Rails.logger.error "MESSAGE: #{exception.message}"
      Rails.logger.error "BACKTRACE:"
      Rails.logger.error exception.backtrace.first(30).join("\n")
      Rails.logger.error "=" * 80
      
      render json: { 
        error: exception.message,
        class: exception.class.to_s,
        backtrace: exception.backtrace.first(15)
      }, status: :bad_request
    end
    
    def create
      Rails.logger.info "=" * 60
      Rails.logger.info "INICIANDO CREACIÓN DE PRODUCTO"
      Rails.logger.info "Params: #{permitted_resource_params.inspect}"
      Rails.logger.info "User: #{spree_current_user&.email}"
      Rails.logger.info "Can create? #{current_ability.can?(:create, Spree::Product)}"
      Rails.logger.info "=" * 60
      
      super
    end
  end
end
