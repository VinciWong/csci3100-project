# Public listings are open to everyone (visitors included); only staff of the
# item's own facility may change it or see its private details.
class ItemPolicy < ApplicationPolicy
  def index? = true

  # Public fields of any item (including collected ones) are visible to everyone;
  # private details and claims are gated separately below.
  def show? = true

  def create?
    user&.staff? && user.facility_id.present? &&
      (record.is_a?(Class) || record.facility_id.nil? || user.staff_of?(record.facility_id))
  end

  def update? = manage?
  def confirm_collection? = manage?
  def view_private_details? = manage?
  def view_claims? = manage?

  def claim?
    user.present? && user.claimant? && record.open_for_claims?
  end

  def permitted_attributes
    %i[title category description location_found found_on private_details]
  end

  # Items a staff member manages: their own facility only.
  class Scope < ApplicationPolicy::Scope
    def resolve
      return scope.none unless user&.staff?

      scope.where(facility_id: user.facility_id)
    end
  end

  private

  def manage?
    user.present? && user.staff_of?(record.facility_id)
  end
end
