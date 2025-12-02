module Spree
  module AbilityExtensions
    def initialize(user, store = nil)
      @user = user
      
      if user && user.spree_roles.exists?(name: 'admin')
        can :manage, :all
      else
        # Permisos por defecto para usuarios no admin
        can :read, Spree::Product
      end
    end
  end
end

# Aplicar el extension
Spree::Ability.prepend(Spree::AbilityExtensions)
