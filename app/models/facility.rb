# A campus facility (library, sports centre, ...). Each facility is a separate
# organization: it owns its items, and its staff review only its claims.
class Facility < ApplicationRecord
  has_many :staff_members, -> { where(role: "staff") }, class_name: "User", inverse_of: :facility
  has_many :items, dependent: :restrict_with_error
  has_many :claims, through: :items

  validates :name, presence: true, uniqueness: { case_sensitive: false }
  validates :slug, presence: true, uniqueness: true,
                   format: { with: /\A[a-z0-9-]+\z/, message: "only allows lowercase letters, digits and dashes" }

  before_validation :set_slug

  scope :ordered, -> { order(:name) }

  private

  def set_slug
    self.slug = name.to_s.parameterize if slug.blank?
  end
end
