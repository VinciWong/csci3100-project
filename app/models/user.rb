class User < ApplicationRecord
  devise :database_authenticatable, :registerable, :rememberable, :validatable

  enum :role, { claimant: "claimant", staff: "staff" }, default: "claimant", validate: true

  belongs_to :facility, optional: true
  has_many :claims, foreign_key: :claimant_id, inverse_of: :claimant, dependent: :destroy
  has_many :logged_items, class_name: "Item", foreign_key: :logged_by_id, inverse_of: :logged_by,
                          dependent: :restrict_with_error

  validates :name, presence: true, length: { maximum: 80 }
  validates :facility, presence: { message: "must be set for staff" }, if: :staff?
  validate :claimants_have_no_facility

  def staff_of?(facility_or_id)
    return false unless staff? && facility_id

    id = facility_or_id.respond_to?(:id) ? facility_or_id.id : facility_or_id
    facility_id == id
  end

  private

  def claimants_have_no_facility
    errors.add(:facility, "can only be set for staff") if claimant? && facility_id.present?
  end
end
