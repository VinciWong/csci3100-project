# A claimant's request to collect an item, with private ownership evidence.
class Claim < ApplicationRecord
  enum :status, { pending: "pending", approved: "approved", rejected: "rejected" },
       default: "pending", validate: true

  belongs_to :item
  belongs_to :claimant, class_name: "User"
  belongs_to :reviewed_by, class_name: "User", optional: true

  has_one :facility, through: :item

  validates :evidence, presence: true, length: { minimum: 10, maximum: 2000 }
  validates :contact_details, presence: true, length: { maximum: 200 }
  validates :decision_note, length: { maximum: 500 }
  validates :claimant_id, uniqueness: { scope: :item_id, message: "has already claimed this item" }
  validate :only_one_approved_claim_per_item
  validate :claimant_must_be_claimant_role, on: :create
  validate :item_must_be_open, on: :create

  scope :newest_first, -> { order(created_at: :desc) }
  scope :for_facility, ->(facility) { joins(:item).where(items: { facility_id: facility }) }

  after_create :mark_item_claim_pending

  # Approving a claim automatically rejects every other open claim on the same item.
  def approve!(reviewer, note: nil)
    transaction do
      item.lock!
      raise Item::InvalidTransition, "Only pending claims can be approved." unless pending?
      raise Item::InvalidTransition, "This item already has an approved claim." if item.claims.approved.exists?

      update!(status: "approved", reviewed_by: reviewer, reviewed_at: Time.current, decision_note: note)
      item.claims.pending.where.not(id: id).find_each do |other|
        other.update!(status: "rejected", reviewed_by: reviewer, reviewed_at: Time.current,
                      decision_note: "Automatically rejected: another claim was approved.")
      end
    end
    true
  end

  # Rejecting the last open claim returns the item to "available".
  def reject!(reviewer, note: nil)
    transaction do
      item.lock!
      raise Item::InvalidTransition, "Only pending claims can be rejected." unless pending?

      update!(status: "rejected", reviewed_by: reviewer, reviewed_at: Time.current, decision_note: note)
      item.refresh_status_after_rejection!
    end
    true
  end

  private

  def only_one_approved_claim_per_item
    return unless approved? && item_id

    others = Claim.approved.where(item_id: item_id)
    others = others.where.not(id: id) if persisted?
    errors.add(:base, "This item already has an approved claim") if others.exists?
  end

  def claimant_must_be_claimant_role
    errors.add(:base, "Only claimant accounts can submit claims") if claimant && !claimant.claimant?
  end

  def item_must_be_open
    return unless item

    if item.collected?
      errors.add(:base, "This item has already been collected and can no longer be claimed")
    elsif item.claims.approved.exists?
      errors.add(:base, "This item already has an approved claim")
    end
  end

  def mark_item_claim_pending
    item.update!(status: "claim_pending") if item.available?
  end
end
