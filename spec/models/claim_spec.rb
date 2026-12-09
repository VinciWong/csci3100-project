require "rails_helper"

RSpec.describe Claim, type: :model do
  let(:facility) { create(:facility) }
  let(:staff) { create(:staff, facility: facility) }
  let(:item) { create(:item, facility: facility, logged_by: staff) }
  let(:alice) { create(:claimant, name: "Alice") }
  let(:bob) { create(:claimant, name: "Bob") }

  describe "submitting a claim" do
    it "moves an available item to claim_pending" do
      expect { create(:claim, item: item, claimant: alice) }
        .to change { item.reload.status }.from("available").to("claim_pending")
    end

    it "requires evidence and contact details" do
      claim = build(:claim, item: item, evidence: "", contact_details: "")
      expect(claim).not_to be_valid
      expect(claim.errors.attribute_names).to include(:evidence, :contact_details)
    end

    it "requires evidence of at least 10 characters" do
      expect(build(:claim, item: item, evidence: "mine")).not_to be_valid
    end

    it "lets several claimants claim the same item" do
      create(:claim, item: item, claimant: alice)
      expect(build(:claim, item: item.reload, claimant: bob)).to be_valid
    end

    it "lets one claimant hold several claims on different items at once" do
      create(:claim, item: item, claimant: alice)
      other = create(:item, facility: facility, logged_by: staff, title: "Keys", category: "Keys")
      expect(build(:claim, item: other, claimant: alice)).to be_valid
    end

    it "does not allow the same claimant to claim the same item twice" do
      create(:claim, item: item, claimant: alice)
      duplicate = build(:claim, item: item, claimant: alice)
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:claimant_id]).to include("has already claimed this item")
    end

    it "is also blocked by the unique database index" do
      create(:claim, item: item, claimant: alice)
      duplicate = build(:claim, item: item, claimant: alice)
      expect { duplicate.save!(validate: false) }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "cannot be made for a collected item" do
      item.update!(status: "collected")
      claim = build(:claim, item: item, claimant: alice)
      expect(claim).not_to be_valid
      expect(claim.errors[:base].join).to match(/already been collected/)
    end

    it "cannot be made once another claim has been approved" do
      create(:claim, item: item, claimant: alice).approve!(staff)
      claim = build(:claim, item: item.reload, claimant: bob)
      expect(claim).not_to be_valid
      expect(claim.errors[:base]).to include("This item already has an approved claim")
    end

    it "cannot be made by a staff account" do
      claim = build(:claim, item: item, claimant: create(:staff))
      expect(claim).not_to be_valid
      expect(claim.errors[:base]).to include("Only claimant accounts can submit claims")
    end
  end

  describe "#approve!" do
    let!(:alice_claim) { create(:claim, item: item, claimant: alice) }
    let!(:bob_claim) { create(:claim, item: item.reload, claimant: bob) }

    it "approves the claim and records the reviewer" do
      alice_claim.approve!(staff, note: "Matches")
      alice_claim.reload
      expect(alice_claim).to be_approved
      expect(alice_claim.reviewed_by).to eq(staff)
      expect(alice_claim.reviewed_at).to be_present
      expect(alice_claim.decision_note).to eq("Matches")
    end

    it "automatically rejects every other open claim on the item" do
      alice_claim.approve!(staff)
      expect(bob_claim.reload).to be_rejected
      expect(bob_claim.decision_note).to match(/another claim was approved/)
    end

    it "leaves the item claim_pending until collection is confirmed" do
      alice_claim.approve!(staff)
      expect(item.reload).to be_claim_pending
    end

    it "cannot approve a claim that is no longer pending" do
      alice_claim.approve!(staff)
      expect { bob_claim.reload.approve!(staff) }.to raise_error(Item::InvalidTransition)
    end

    it "keeps at most one approved claim per item at the database level" do
      alice_claim.approve!(staff)
      expect { bob_claim.reload.update_columns(status: "approved") }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "fails validation for a second approved claim" do
      alice_claim.approve!(staff)
      bob_claim.reload.status = "approved"
      expect(bob_claim).not_to be_valid
      expect(bob_claim.errors[:base]).to include("This item already has an approved claim")
    end
  end

  describe "#reject!" do
    it "returns the item to available when every claim has been rejected" do
      a = create(:claim, item: item, claimant: alice)
      b = create(:claim, item: item.reload, claimant: bob)
      a.reject!(staff)
      expect(item.reload).to be_claim_pending
      b.reload.reject!(staff, note: "Evidence does not match")
      expect(item.reload).to be_available
      expect(b.reload.decision_note).to eq("Evidence does not match")
    end

    it "cannot reject a claim twice" do
      a = create(:claim, item: item, claimant: alice)
      a.reject!(staff)
      expect { a.reload.reject!(staff) }.to raise_error(Item::InvalidTransition)
    end
  end
end
