class StoragePolicy < ApplicationPolicy
  def new?
    user.farms.exists?
  end

  def create?
    # Keep missing-farm submissions on the form so model validation can render its errors.
    record.farm_id.blank? || owned_farm?
  end

  def update?
    owned_farm?
  end

  def destroy?
    update?
  end

  private

  def owned_farm?
    record.farm_id.present? && user.farms.exists?(id: record.farm_id)
  end

  class Scope < Scope
    def resolve
      scope.joins(:farm).where(farm: user.farms)
    end
  end
end
