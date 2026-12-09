Feature: Facility staff log found items
  As facility staff in the Library
  I want to log a found item
  So that owners can find it

  Background:
    Given the following facilities exist:
      | name                     |
      | University Library       |
      | University Sports Centre |
    And "Lam" is staff at "University Library"
    And "Chan" is staff at "University Sports Centre"
    And "Alice" is a registered claimant

  Scenario: Logged item appears as available in public search without private details
    Given I am signed in as "Lam"
    When I follow "Log item"
    And I fill in "Title" with "Grey calculator"
    And I select "Electronics" from "Category"
    And I fill in "Public description" with "Scientific calculator in a slide cover"
    And I fill in "Private details" with "Serial ends 4821"
    And I press "Create Item"
    Then I should see "Item logged. It is now listed as available."
    And I should see "Serial ends 4821"
    When I press "Sign out"
    And I go to the search page
    Then I should see "Grey calculator"
    And I should see "Available"
    When I follow "Grey calculator"
    Then I should see "Scientific calculator in a slide cover"
    And I should not see "Serial ends 4821"

  Scenario: Missing required fields are reported
    Given I am signed in as "Lam"
    When I follow "Log item"
    And I press "Create Item"
    Then I should see "Title can't be blank"
    And I should see "Category can't be blank"

  Scenario: Claimants cannot open the log item form
    Given I am signed in as "Alice"
    When I visit "/items/new"
    Then I should be denied access

  Scenario: Staff cannot edit another facility's item
    Given "Lam" at "University Library" has logged a "Black umbrella" in category "Accessories"
    And I am signed in as "Chan"
    When I try to edit the item "Black umbrella" directly
    Then I should be denied access
