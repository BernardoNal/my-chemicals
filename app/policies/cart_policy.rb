class CartPolicy < ApplicationPolicy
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

    farm.user_id == user.id || Employee.exists?(farm_id: farm.id, user_id: user.id, manager: true)
  end

  class Scope < Scope
    def resolve
      managed_farms = Farm.where(
        id: Employee.where(user_id: user.id, manager: true).select(:farm_id)
      )
      authorized_farms = Farm.where(user_id: user.id).or(managed_farms)

      scope.joins(:storage).where(storages: { farm_id: authorized_farms.select(:id) })
    end
  end
end
