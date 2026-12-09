class ClaimsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_item, only: %i[new create]
  before_action :set_claim, only: %i[show approve reject]

  # Claimants see their own claims; staff see claims for their facility only.
  def index
    authorize Claim
    @status = params[:status].presence_in(Claim.statuses.keys)
    @claims = policy_scope(Claim).includes(item: :facility).newest_first
    @claims = @claims.where(status: @status) if @status
  end

  def show
    authorize @claim
  end

  def new
    @claim = @item.claims.build(claimant: current_user)
    authorize @claim
    return if @claim.item.open_for_claims?

    redirect_to @item, alert: "This item can no longer be claimed."
  end

  def create
    @claim = @item.claims.build(permitted_attributes(Claim))
    @claim.claimant = current_user
    authorize @claim

    saved = Claim.transaction { @item.lock! && @claim.save }
    if saved
      redirect_to @claim, notice: "Claim submitted. Facility staff will review your evidence."
    else
      render :new, status: 422
    end
  rescue ActiveRecord::RecordNotUnique
    @claim.errors.add(:base, "You have already claimed this item")
    render :new, status: 422
  end

  def approve
    authorize @claim
    @claim.approve!(current_user, note: decision_note)
    redirect_to @claim.item, notice: "Claim approved. Other open claims on this item were rejected.", status: :see_other
  end

  def reject
    authorize @claim
    @claim.reject!(current_user, note: decision_note)
    message = @claim.item.reload.available? ? "Claim rejected. The item is available again." : "Claim rejected."
    redirect_to @claim.item, notice: message, status: :see_other
  end

  private

  def set_item
    @item = Item.find(params[:item_id])
  end

  def set_claim
    @claim = Claim.includes(:item).find(params[:id])
  end

  def decision_note
    params[:decision_note].to_s.strip.presence
  end
end
