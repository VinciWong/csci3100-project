# Ownership evidence and contact details are private: only the claimant and
# staff of the item's facility can see a claim.
class ClaimPolicy < ApplicationPolicy
  def index? = user.present?

  def show?
    return false if user.nil?

    record.claimant_id == user.id || facility_staff?
  end

  def create?
    user.present? && user.claimant?
  end

  def approve? = facility_staff? && record.pending?
  def reject? = facility_staff? && record.pending?

  def permitted_attributes
    %i[evidence contact_details]
  end

  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none if user.nil?
      return scope.for_facility(user.facility_id) if user.staff?

      scope.where(claimant_id: user.id)
    end
  end

  private

  def facility_staff?
    user.present? && user.staff_of?(record.item.facility_id)
  end
end
