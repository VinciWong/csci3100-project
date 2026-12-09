require "rails_helper"

RSpec.describe ClaimPolicy, type: :policy do
  subject { described_class }

  let(:library) { create(:facility) }
  let(:sports) { create(:facility) }
  let(:library_staff) { create(:staff, facility: library) }
  let(:sports_staff) { create(:staff, facility: sports) }
  let(:owner) { create(:claimant) }
  let(:stranger) { create(:claimant) }
  let(:item) { create(:item, facility: library, logged_by: library_staff) }
  let(:claim) { create(:claim, item: item, claimant: owner) }

  permissions :show? do
    it "allows the claimant and staff of the item's facility" do
      expect(subject).to permit(owner, claim)
      expect(subject).to permit(library_staff, claim)
    end

    it "keeps evidence private from other claimants, other facilities and visitors" do
      expect(subject).not_to permit(stranger, claim)
      expect(subject).not_to permit(sports_staff, claim)
      expect(subject).not_to permit(nil, claim)
    end
  end

  permissions :create? do
    it "allows claimants only" do
      expect(subject).to permit(owner, Claim.new(item: item))
      expect(subject).not_to permit(library_staff, Claim.new(item: item))
      expect(subject).not_to permit(nil, Claim.new(item: item))
    end
  end

  permissions :approve?, :reject? do
    it "allows only staff of the item's facility" do
      expect(subject).to permit(library_staff, claim)
      expect(subject).not_to permit(sports_staff, claim)
      expect(subject).not_to permit(owner, claim)
    end

    it "denies once the claim has been decided" do
      claim.reject!(library_staff)
      expect(subject).not_to permit(library_staff, claim.reload)
    end
  end

  describe "Scope" do
    let!(:sports_item) { create(:item, facility: sports, logged_by: sports_staff) }
    let!(:sports_claim) { create(:claim, item: sports_item, claimant: stranger) }

    it "gives claimants only their own claims" do
      claim
      expect(ClaimPolicy::Scope.new(owner, Claim).resolve).to contain_exactly(claim)
    end

    it "gives staff only their facility's claims" do
      claim
      expect(ClaimPolicy::Scope.new(library_staff, Claim).resolve).to contain_exactly(claim)
      expect(ClaimPolicy::Scope.new(sports_staff, Claim).resolve).to contain_exactly(sports_claim)
    end

    it "gives visitors nothing" do
      expect(ClaimPolicy::Scope.new(nil, Claim).resolve).to be_empty
    end
  end
end
