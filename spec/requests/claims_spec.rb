require "rails_helper"

RSpec.describe "Claims", type: :request do
  let(:sports) { create(:facility, name: "University Sports Centre") }
  let(:yia) { create(:facility, name: "YIA") }
  let(:sports_staff) { create(:staff, facility: sports) }
  let(:yia_staff) { create(:staff, facility: yia) }
  let(:alice) { create(:claimant, name: "Alice") }
  let(:bob) { create(:claimant, name: "Bob") }
  let!(:item) { create(:item, facility: sports, logged_by: sports_staff, title: "Blue bottle") }
  let(:claim_params) { { claim: { evidence: "Dent near the base, climbing sticker", contact_details: "alice@example.test" } } }

  describe "POST /items/:item_id/claims" do
    it "lets a claimant submit a claim and moves the item to claim-pending" do
      sign_in alice
      expect { post item_claims_path(item), params: claim_params }.to change(Claim, :count).by(1)
      expect(item.reload).to be_claim_pending
      expect(response).to redirect_to(claim_path(Claim.last))
    end

    it "rejects a second claim on the same item by the same claimant" do
      sign_in alice
      post item_claims_path(item), params: claim_params
      expect { post item_claims_path(item), params: claim_params }.not_to change(Claim, :count)
      expect(response).to have_http_status(422)
      expect(response.body).to include("has already claimed this item")
    end

    it "rejects a claim on a collected item" do
      item.update!(status: "collected")
      sign_in alice
      expect { post item_claims_path(item), params: claim_params }.not_to change(Claim, :count)
      expect(response).to have_http_status(422)
      expect(response.body).to include("already been collected")
    end

    it "shows validation errors for missing evidence" do
      sign_in alice
      post item_claims_path(item), params: { claim: { evidence: "", contact_details: "" } }
      expect(response).to have_http_status(422)
      expect(response.body).to include("Ownership evidence can&#39;t be blank")
    end

    it "forbids staff from claiming" do
      sign_in sports_staff
      post item_claims_path(item), params: claim_params
      expect(response).to have_http_status(:forbidden)
    end

    it "requires sign in" do
      post item_claims_path(item), params: claim_params
      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe "GET /items/:item_id/claims/new" do
    it "redirects with a message when the item is collected" do
      item.update!(status: "collected")
      sign_in alice
      get new_item_claim_path(item)
      expect(response).to redirect_to(item_path(item))
      expect(flash[:alert]).to eq("This item can no longer be claimed.")
    end

    it "renders the form for an open item" do
      sign_in alice
      get new_item_claim_path(item)
      expect(response).to have_http_status(:ok)
    end
  end

  describe "privacy of evidence" do
    let!(:claim) { create(:claim, item: item, claimant: alice, evidence: "PRIVATE EVIDENCE TEXT", contact_details: "alice-private@example.test") }

    it "is visible to the claimant" do
      sign_in alice
      get claim_path(claim)
      expect(response.body).to include("PRIVATE EVIDENCE TEXT")
    end

    it "is visible to staff of the facility" do
      sign_in sports_staff
      get claim_path(claim)
      expect(response.body).to include("alice-private@example.test")
    end

    it "is forbidden to another claimant" do
      sign_in bob
      get claim_path(claim)
      expect(response).to have_http_status(:forbidden)
      expect(response.body).not_to include("PRIVATE EVIDENCE TEXT")
    end

    it "is forbidden to staff of another facility" do
      sign_in yia_staff
      get claim_path(claim)
      expect(response).to have_http_status(:forbidden)
    end

    it "never appears on the public item page" do
      get item_path(item)
      expect(response.body).not_to include("PRIVATE EVIDENCE TEXT")
      expect(response.body).not_to include("alice-private@example.test")
    end
  end

  describe "GET /claims" do
    let!(:alice_claim) { create(:claim, item: item, claimant: alice) }
    let!(:yia_claim) do
      yia_item = create(:item, facility: yia, logged_by: yia_staff, title: "Brown wallet", category: "Wallets & Cards")
      create(:claim, item: yia_item, claimant: bob)
    end

    it "lists only the claimant's own claims" do
      sign_in alice
      get claims_path
      expect(response.body).to include("Blue bottle")
      expect(response.body).not_to include("Brown wallet")
    end

    it "lists only the staff member's facility claims" do
      sign_in yia_staff
      get claims_path
      expect(response.body).to include("Brown wallet")
      expect(response.body).not_to include("Blue bottle")
    end

    it "filters by status" do
      sign_in alice
      get claims_path(status: "approved")
      expect(response.body).not_to include("Blue bottle")
    end
  end

  describe "reviewing claims" do
    let!(:alice_claim) { create(:claim, item: item, claimant: alice) }
    let!(:bob_claim) { create(:claim, item: item.reload, claimant: bob) }

    it "approving one claim rejects the others" do
      sign_in sports_staff
      patch approve_claim_path(alice_claim), params: { decision_note: "Sticker matches" }
      expect(alice_claim.reload).to be_approved
      expect(alice_claim.decision_note).to eq("Sticker matches")
      expect(bob_claim.reload).to be_rejected
      expect(response).to redirect_to(item_path(item))
    end

    it "rejecting every claim returns the item to available" do
      sign_in sports_staff
      patch reject_claim_path(alice_claim)
      patch reject_claim_path(bob_claim)
      expect(item.reload).to be_available
      follow_redirect!
      expect(response.body).to include("The item is available again.")
    end

    it "forbids staff of another facility from approving (direct request)" do
      sign_in yia_staff
      patch approve_claim_path(alice_claim)
      expect(response).to have_http_status(:forbidden)
      expect(alice_claim.reload).to be_pending
    end

    it "forbids a claimant from approving their own claim" do
      sign_in alice
      patch approve_claim_path(alice_claim)
      expect(response).to have_http_status(:forbidden)
      expect(alice_claim.reload).to be_pending
    end

    it "forbids approving a claim that was already rejected" do
      sign_in sports_staff
      patch approve_claim_path(alice_claim)
      patch approve_claim_path(bob_claim)
      expect(response).to have_http_status(:forbidden)
      expect(bob_claim.reload).to be_rejected
    end
  end
end
