module Staff
  # A staff member's view of their own facility: items and claims awaiting review.
  class DashboardController < ApplicationController
    before_action :authenticate_user!

    def show
      raise Pundit::NotAuthorizedError unless current_user.staff?

      @facility = current_user.facility
      @items = policy_scope(Item).recent_first
      @status = params[:status].presence_in(Item.statuses.keys)
      @items = @items.where(status: @status) if @status
      @pending_claims = policy_scope(Claim).pending.includes(:item, :claimant).newest_first
      @counts = policy_scope(Item).group(:status).count
      skip_authorization
    end
  end
end
