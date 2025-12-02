# Definir la clase primero
class CustomAbility
  include CanCan::Ability

  def initialize(user)
    if user.present?
      # Verificar si el usuario tiene el rol 'admin'
      has_admin_role = user.spree_roles.exists?(name: 'admin')
      
      if has_admin_role
        # Dar permisos completos a admins
        can :manage, :all
      end
    end
  end
end

# Registrar después de definir la clase
Rails.application.config.to_prepare do
  Spree::Ability.register_ability(CustomAbility)
end
