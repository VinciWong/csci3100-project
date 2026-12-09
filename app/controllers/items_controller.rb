class ItemsController < ApplicationController
  before_action :authenticate_user!, except: %i[index show]
  before_action :set_item, only: %i[show edit update confirm_collection]

  # Public search: visitors, claimants and staff all see only non-sensitive fields here.
  def index
    authorize Item
    @facilities = Facility.ordered
    @filters = search_params
    @items = Item.search(@filters).includes(:facility).recent_first
    @open_count = Item.where(status: Item::PUBLIC_STATUSES).count
    @returned_count = Item.collected.count
  end

  def show
    authorize @item
    @claims = @item.claims.includes(:claimant).newest_first if policy(@item).view_claims?
    @my_claim = @item.claims.find_by(claimant: current_user) if current_user&.claimant?
  end

  def new
    @item = Item.new(facility: current_user.facility, found_on: Date.current)
    authorize @item
  end

  def create
    # The facility always comes from the signed-in staff member, never from the form.
    @item = Item.new(permitted_attributes(Item))
    @item.facility = current_user.facility
    @item.logged_by = current_user
    authorize @item

    if @item.save
      redirect_to @item, notice: "Item logged. It is now listed as available."
    else
      render :new, status: 422
    end
  end

  def edit
    authorize @item
  end

  def update
    authorize @item
    if @item.update(permitted_attributes(@item))
      redirect_to @item, notice: "Item updated."
    else
      render :edit, status: 422
    end
  end

  def confirm_collection
    authorize @item
    @item.confirm_collection!
    redirect_to @item, notice: "Collection confirmed. The item is now marked as collected.", status: :see_other
  end

  private

  def set_item
    @item = Item.find(params[:id])
  end

  def search_params
    params.permit(:q, :facility_id, :category, :status, :found_within, :found_from, :found_to).to_h
  end
end
