Given("the following facilities exist:") do |table|
  table.hashes.each { |row| create(:facility, name: row["name"]) }
end

Given("{string} is staff at {string}") do |name, facility|
  create(:staff, name: name, email: "#{name.parameterize}@demo.test", facility: facility_named(facility))
end

Given("{string} is a registered claimant") do |name|
  create(:claimant, name: name, email: "#{name.parameterize}@demo.test")
end

Given("{string} at {string} has logged a {string} in category {string}") do |staff_name, facility, title, category|
  create(:item, facility: facility_named(facility), logged_by: user_named(staff_name),
                title: title, category: category, description: "#{title} found on campus",
                private_details: "Private mark for #{title}")
end

Given("{string} has claimed the {string} with evidence {string}") do |name, title, evidence|
  create(:claim, item: item_titled(title), claimant: user_named(name),
                 evidence: evidence, contact_details: "#{name.parameterize}@contact.test")
end

Given("I am signed in as {string}") do |name|
  user = user_named(name)
  visit new_user_session_path
  fill_in "Email", with: user.email
  fill_in "Password", with: "password123"
  click_button "Sign in"
  expect(page).to have_content("Signed in successfully")
end

When("I visit the item page for {string}") do |title|
  visit item_path(item_titled(title))
end

When("I go to the search page") do
  visit items_path
end

When("I fill in {string} with {string}") do |field, value|
  fill_in field, with: value
end

When("I select {string} from {string}") do |value, field|
  select value, from: field
end

When("I press {string}") do |button|
  click_button button
end

When("I follow {string}") do |link|
  click_link link
end

Then("I should see {string}") do |text|
  expect(page).to have_content(text)
end

Then("I should not see {string}") do |text|
  expect(page).not_to have_content(text)
end

Then("the item {string} should be {string}") do |title, status|
  expect(item_titled(title).status).to eq(status.parameterize(separator: "_"))
end

Then("the claim by {string} on {string} should be {string}") do |name, title, status|
  claim = Claim.find_by!(item: item_titled(title), claimant: user_named(name))
  expect(claim.status).to eq(status)
end

Then("I should be denied access") do
  expect(page).to have_content("You are not authorized to perform this action.")
  expect(page.status_code).to eq(403)
end

When("I visit {string}") do |path|
  visit path
end
