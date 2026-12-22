class CartChemicalPolicy < ApplicationPolicy
  def create?
    CartPolicy.farms_with_access(user).exists?(id: record.cart.storage.farm_id)
  end

  def destroy?
    record.cart.storage.farm.user == user
  end

  class Scope < Scope
    # NOTE: Be explicit about which records you allow access to!
    # def resolve
    #   scope.all
    # end
  end
end
