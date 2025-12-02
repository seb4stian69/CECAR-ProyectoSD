Doorkeeper.configure do
  orm :active_record

  # Configurar nombres de tabla con prefijo spree_
  def self.table_name_prefix
    'spree_'
  end

  resource_owner_from_credentials do |routes|
    request_params = ActionController::Parameters.new(request.parameters)
    username = request_params[:username]
    password = request_params[:password]
    
    user = Spree::User.find_for_database_authentication(email: username)
    user if user && user.valid_password?(password)
  end

  grant_flows %w[password]
  
  skip_client_authentication_for_password_grant true
  
  access_token_expires_in 2.hours
  
  skip_authorization do
    true
  end
  
  default_scopes :public
  optional_scopes :admin
end

# Configurar los modelos de Doorkeeper para usar las clases de Spree
Doorkeeper::Application.table_name = 'spree_oauth_applications'
Doorkeeper::AccessGrant.table_name = 'spree_oauth_access_grants'
Doorkeeper::AccessToken.table_name = 'spree_oauth_access_tokens'
