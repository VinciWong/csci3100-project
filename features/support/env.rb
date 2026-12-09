require "simplecov"
SimpleCov.command_name "Cucumber"

require "cucumber/rails"

# Let controllers' rescue_from (e.g. Pundit -> 403 page) behave as in production.
ActionController::Base.allow_rescue = false

begin
  DatabaseCleaner.strategy = :transaction
rescue NameError
  raise "You need to add database_cleaner-active_record to your Gemfile (in the :test group)."
end

Cucumber::Rails::Database.javascript_strategy = :truncation
