When("I submit a claim on {string} with evidence {string} and contact {string}") do |title, evidence, contact|
  visit item_path(item_titled(title))
  click_link "Claim this item"
  fill_in "Proof of ownership", with: evidence
  fill_in "Contact details", with: contact
  click_button "Submit claim"
end

When("I approve the claim by {string}") do |name|
  claim = Claim.find_by!(claimant: user_named(name), status: "pending")
  within("#claim_#{claim.id}") { click_button "Approve" }
end

When("I reject the claim by {string}") do |name|
  claim = Claim.find_by!(claimant: user_named(name), status: "pending")
  within("#claim_#{claim.id}") { click_button "Reject" }
end

When("I try to approve the claim by {string} directly") do |name|
  claim = Claim.find_by!(claimant: user_named(name))
  page.driver.submit :patch, approve_claim_path(claim), {}
end

When("I try to view the claim by {string} directly") do |name|
  visit claim_path(Claim.find_by!(claimant: user_named(name)))
end

When("I try to edit the item {string} directly") do |title|
  visit edit_item_path(item_titled(title))
end
