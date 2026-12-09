Feature: Claimants claim items with proof of ownership
  As a claimant
  I want to claim an item with proof of ownership
  So that I can get my belongings back

  Background:
    Given the following facilities exist:
      | name                     |
      | University Sports Centre |
    And "Chan" is staff at "University Sports Centre"
    And "Chan" at "University Sports Centre" has logged a "Blue water bottle" in category "Bottles"
    And "Alice" is a registered claimant
    And "Bob" is a registered claimant

  Scenario: Submitting a claim makes the item claim-pending
    Given I am signed in as "Alice"
    When I submit a claim on "Blue water bottle" with evidence "Dent near the base and a climbing sticker" and contact "alice@phone.test"
    Then I should see "Claim submitted"
    And I should see "Dent near the base and a climbing sticker"
    And the item "Blue water bottle" should be "claim pending"

  Scenario: Evidence is private to the claimant and facility staff
    Given "Alice" has claimed the "Blue water bottle" with evidence "Dent near the base and a climbing sticker"
    And I am signed in as "Bob"
    When I try to view the claim by "Alice" directly
    Then I should be denied access
    And I should not see "climbing sticker"

  Scenario: Visitors see the item but not the evidence
    Given "Alice" has claimed the "Blue water bottle" with evidence "Dent near the base and a climbing sticker"
    When I visit the item page for "Blue water bottle"
    Then I should see "Claim pending"
    And I should not see "climbing sticker"
    And I should see "Sign in to claim this item"

  Scenario: A claimant cannot claim the same item twice
    Given "Alice" has claimed the "Blue water bottle" with evidence "Dent near the base and a climbing sticker"
    And I am signed in as "Alice"
    When I visit the item page for "Blue water bottle"
    Then I should see "You claimed this item"
    And I should not see "Claim this item"

  Scenario: A collected item cannot be claimed
    Given "Alice" has claimed the "Blue water bottle" with evidence "Dent near the base and a climbing sticker"
    And I am signed in as "Chan"
    And I visit the item page for "Blue water bottle"
    And I approve the claim by "Alice"
    And I press "Confirm collection"
    And I press "Sign out"
    And I am signed in as "Bob"
    When I visit the item page for "Blue water bottle"
    Then I should see "Collected"
    And I should see "This item can no longer be claimed."
