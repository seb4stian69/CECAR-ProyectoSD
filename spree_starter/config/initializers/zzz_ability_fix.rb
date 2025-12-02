# Monkey patch para Spree::Ability
# Se llama zzz para que se cargue al final

Rails.application.config.after_initialize do
  Spree::Ability.class_eval do
    def initialize(user, store = nil)
      @user = user
      @store = store
      
      if user && user.spree_roles.exists?(name: 'admin')
        # Admin puede hacer TODO
        can :manage, :all
      else
        # Permisos por defecto
        can :read, Spree::Product
      end
    end
  end
end
