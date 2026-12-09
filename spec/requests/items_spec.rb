require "rails_helper"

RSpec.describe "Items", type: :request do
  let(:library) { create(:facility, name: "University Library") }
  let(:sports) { create(:facility, name: "University Sports Centre") }
  let(:library_staff) { create(:staff, facility: library, name: "Lib Staff") }
  let(:sports_staff) { create(:staff, facility: sports, name: "Sports Staff") }
  let(:claimant) { create(:claimant) }
  let!(:item) do
    create(:item, facility: library, logged_by: library_staff, title: "Black umbrella",
                  private_details: "SERIAL-XYZ-123")
  end

  describe "GET /items (public search)" do
    it "is open to visitors and hides private details" do
      get items_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Black umbrella")
      expect(response.body).not_to include("SERIAL-XYZ-123")
    end

    it "applies filters" do
      create(:item, facility: sports, logged_by: sports_staff, title: "Racket", category: "Sports Equipment")
      get items_path, params: { facility_id: sports.id }
      expect(response.body).to include("Racket")
      expect(response.body).not_to include("Black umbrella")
    end
  end

  describe "search filter chips" do
    it "renders a chip per facility and keeps the chosen one selected" do
      get items_path, params: { facility_id: library.id }
      checked = Nokogiri::HTML(response.body).at_css("input[name=facility_id][checked]")
      expect(checked["value"]).to eq(library.id.to_s)
      expect(response.body).to include("Last 7 days")
    end
  end

  describe "GET /items/:id" do
    it "shows public fields only to visitors" do
      get item_path(item)
      expect(response.body).to include("Black umbrella")
      expect(response.body).not_to include("SERIAL-XYZ-123")
    end

    it "shows private details to staff of the item's facility" do
      sign_in library_staff
      get item_path(item)
      expect(response.body).to include("SERIAL-XYZ-123")
    end

    it "does not show private details or claims to staff of another facility" do
      create(:claim, item: item, claimant: claimant, contact_details: "secret-contact@example.test")
      sign_in sports_staff
      get item_path(item)
      expect(response.body).not_to include("SERIAL-XYZ-123")
      expect(response.body).not_to include("secret-contact@example.test")
    end

    it "returns 404 for a missing item" do
      get item_path(id: 0)
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "logging an item" do
    let(:params) do
      { item: { title: "Calculator", category: "Electronics", description: "Grey calculator",
                found_on: Date.current.iso8601, private_details: "Sticker on back" } }
    end

    it "lets staff log an item for their own facility" do
      sign_in library_staff
      expect { post items_path, params: params }.to change(library.items, :count).by(1)
      item = Item.last
      expect(item).to be_available
      expect(item.logged_by).to eq(library_staff)
      expect(response).to redirect_to(item_path(item))
    end

    it "ignores a facility_id smuggled into the form" do
      sign_in library_staff
      post items_path, params: { item: params[:item].merge(facility_id: sports.id) }
      expect(Item.last.facility).to eq(library)
    end

    it "re-renders the form with errors on invalid input" do
      sign_in library_staff
      expect { post items_path, params: { item: { title: "" } } }.not_to change(Item, :count)
      expect(response).to have_http_status(422)
      expect(response.body).to include("Title can&#39;t be blank")
    end

    it "forbids claimants" do
      sign_in claimant
      expect { post items_path, params: params }.not_to change(Item, :count)
      expect(response).to have_http_status(:forbidden)
    end

    it "redirects visitors to sign in" do
      post items_path, params: params
      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe "editing an item" do
    it "lets staff of the facility update it" do
      sign_in library_staff
      patch item_path(item), params: { item: { title: "Navy umbrella" } }
      expect(item.reload.title).to eq("Navy umbrella")
    end

    it "forbids staff of another facility via a direct request" do
      sign_in sports_staff
      patch item_path(item), params: { item: { title: "Hacked" } }
      expect(response).to have_http_status(:forbidden)
      expect(item.reload.title).to eq("Black umbrella")
    end

    it "forbids staff of another facility from opening the edit page" do
      sign_in sports_staff
      get edit_item_path(item)
      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "PATCH /items/:id/confirm_collection" do
    let!(:claim) { create(:claim, item: item, claimant: claimant) }

    it "marks the item collected after an approved claim" do
      claim.approve!(library_staff)
      sign_in library_staff
      patch confirm_collection_item_path(item)
      expect(item.reload).to be_collected
    end

    it "refuses without an approved claim and explains why" do
      sign_in library_staff
      patch confirm_collection_item_path(item)
      expect(item.reload).to be_claim_pending
      follow_redirect!
      expect(response.body).to include("Only items with an approved claim can be marked as collected.")
    end

    it "forbids staff of another facility" do
      claim.approve!(library_staff)
      sign_in sports_staff
      patch confirm_collection_item_path(item)
      expect(response).to have_http_status(:forbidden)
      expect(item.reload).to be_claim_pending
    end

    it "forbids the claimant" do
      claim.approve!(library_staff)
      sign_in claimant
      patch confirm_collection_item_path(item)
      expect(response).to have_http_status(:forbidden)
    end
  end
end
