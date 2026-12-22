class CartPolicy < ApplicationPolicy
  def self.farms_with_access(user)
    managed_farms = Farm.where(id: Employee.where(user_id: user.id, manager: true).select(:farm_id))
    Farm.where(user_id: user.id).or(managed_farms)
  end

  def show?
    authorized_farm? && !record.approved?
  end

  def create?
    authorized_farm?
  end

  def update?
    authorized_farm?
  end

  def pending?
    true
  end

  def record?
    authorized_farm?
  end

  def destroy?
    record.storage.farm.user == user
  end

  private

  def authorized_farm?
    farm = record&.storage&.farm
    return false unless farm

    self.class.farms_with_access(user).exists?(id: farm.id)
  end

  class Scope < Scope
    def resolve
      scope.joins(:storage).where(storages: { farm_id: CartPolicy.farms_with_access(user).select(:id) })
    end
  end
end
