class ActivityPolicy < ApplicationPolicy
  def show?
    record.farm.user == user
  end
  def new?
    user.farms.exists?
  end

  def create?
    record.farm_id.present? && user.farms.exists?(id: record.farm_id)
  end

  def edit?
    record.farm.user == user
  end

  def update?
    record.farm.user == user
  end

  def destroy?
    update?
  end

  class Scope < Scope
    def resolve
      scope.joins(:farm).where(farm: user.farms)
    end
  end
end
