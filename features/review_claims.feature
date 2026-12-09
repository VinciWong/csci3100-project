Feature: Facility staff review claims
  As facility staff in YIA
  I want to approve or reject claims
  So that each item goes back to its real owner

  Background:
    Given the following facilities exist:
      | name                     |
      | YIA                      |
      | University Library       |
    And "Ho" is staff at "YIA"
    And "Lam" is staff at "University Library"
    And "Ho" at "YIA" has logged a "Brown leather wallet" in category "Wallets & Cards"
    And "Bob" is a registered claimant
    And "Carol" is a registered claimant
    And "Bob" has claimed the "Brown leather wallet" with evidence "Transit card and a library receipt inside"
    And "Carol" has claimed the "Brown leather wallet" with evidence "I lost a brown wallet in LT1"

  Scenario: Approving a claim rejects the other open claims
    Given I am signed in as "Ho"
    When I visit the item page for "Brown leather wallet"
    Then I should see "Transit card and a library receipt inside"
    When I approve the claim by "Bob"
    Then I should see "Claim approved. Other open claims on this item were rejected."
    And the claim by "Bob" on "Brown leather wallet" should be "approved"
    And the claim by "Carol" on "Brown leather wallet" should be "rejected"
    When I press "Confirm collection"
    Then I should see "Collection confirmed"
    And the item "Brown leather wallet" should be "collected"

  Scenario: Rejecting every claim returns the item to available
    Given I am signed in as "Ho"
    When I visit the item page for "Brown leather wallet"
    And I reject the claim by "Bob"
    Then the item "Brown leather wallet" should be "claim pending"
    When I reject the claim by "Carol"
    Then I should see "The item is available again."
    And the item "Brown leather wallet" should be "available"

  Scenario: Collection cannot be confirmed before a claim is approved
    Given I am signed in as "Ho"
    When I visit the item page for "Brown leather wallet"
    Then I should not see "Confirm collection"

  Scenario: Staff of another facility cannot approve claims
    Given I am signed in as "Lam"
    When I try to approve the claim by "Bob" directly
    Then I should be denied access
    And the claim by "Bob" on "Brown leather wallet" should be "pending"

  Scenario: Staff of another facility cannot see the claims or private details
    Given I am signed in as "Lam"
    When I visit the item page for "Brown leather wallet"
    Then I should not see "Transit card and a library receipt inside"
    And I should not see "Private mark for Brown leather wallet"
