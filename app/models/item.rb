# A found item logged by facility staff.
#
# State flow: available -> claim_pending -> collected
#   * available      -> claim_pending : first claim is submitted
#   * claim_pending  -> available     : every claim on the item has been rejected
#   * claim_pending  -> collected     : staff confirm collection of an approved claim
class Item < ApplicationRecord
  CATEGORIES = %w[Electronics Bags Wallets\ &\ Cards Keys Clothing Bottles Books\ &\ Stationery Accessories Sports\ Equipment Other].freeze
  PUBLIC_STATUSES = %w[available claim_pending].freeze
  # Quick date filters shown as chips in public search (value => label).
  FOUND_WITHIN = {
    "today" => "Today",
    "7" => "Last 7 days",
    "30" => "Last 30 days",
    "older" => "More than 30 days ago"
  }.freeze

  enum :status, { available: "available", claim_pending: "claim_pending", collected: "collected" },
       default: "available", validate: true

  belongs_to :facility
  belongs_to :logged_by, class_name: "User"
  has_many :claims, dependent: :restrict_with_error

  validates :title, presence: true, length: { maximum: 100 }
  validates :category, presence: true, inclusion: { in: CATEGORIES }
  validates :description, presence: true, length: { maximum: 1000 }
  validates :location_found, length: { maximum: 120 }
  validates :private_details, length: { maximum: 1000 }
  validates :found_on, presence: true
  validate :found_on_not_in_future
  validate :logged_by_staff_of_facility, on: :create

  scope :recent_first, -> { order(found_on: :desc, created_at: :desc) }

  # Public search. Every filter is optional; blank values are ignored.
  def self.search(params)
    params = (params || {}).to_h.with_indifferent_access
    scope = all
    scope = scope.where(facility_id: params[:facility_id]) if params[:facility_id].present?
    scope = scope.where(category: params[:category]) if params[:category].present?
    scope = if params[:status].present? && statuses.key?(params[:status])
              scope.where(status: params[:status])
            else
              scope.where(status: PUBLIC_STATUSES)
            end
    scope = filter_found_within(scope, params[:found_within])
    if (from = parse_date(params[:found_from]))
      scope = scope.where(found_on: from..)
    end
    if (to = parse_date(params[:found_to]))
      scope = scope.where(found_on: ..to)
    end
    if params[:q].present?
      term = "%#{sanitize_sql_like(params[:q].to_s.strip.downcase)}%"
      scope = scope.where("LOWER(items.title) LIKE :t OR LOWER(items.description) LIKE :t", t: term)
    end
    scope
  end

  def self.filter_found_within(scope, value)
    case value.to_s
    when "today" then scope.where(found_on: Date.current)
    when "7", "30" then scope.where(found_on: (Date.current - value.to_i)..)
    when "older" then scope.where(found_on: ...(Date.current - 30))
    else scope
    end
  end

  def self.parse_date(value)
    Date.iso8601(value.to_s) if value.present?
  rescue Date::Error
    nil
  end

  def approved_claim
    claims.approved.first
  end

  def open_for_claims?
    !collected? && !claims.approved.exists?
  end

  # Called after a claim is rejected: an item with no remaining open claims goes back to available.
  def refresh_status_after_rejection!
    return unless claim_pending?
    return if claims.where(status: %w[pending approved]).exists?

    update!(status: "available")
  end

  def confirm_collection!
    with_lock do
      raise InvalidTransition, "Only items with an approved claim can be marked as collected." unless claim_pending? && claims.approved.exists?

      update!(status: "collected", collected_at: Time.current)
    end
  end

  class InvalidTransition < StandardError; end

  private

  def found_on_not_in_future
    errors.add(:found_on, "can't be in the future") if found_on.present? && found_on > Date.current
  end

  def logged_by_staff_of_facility
    return if logged_by.nil? || facility.nil?

    errors.add(:base, "Only staff of this facility can log items") unless logged_by.staff? && logged_by.facility == facility
  end
end
