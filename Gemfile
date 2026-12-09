source "https://rubygems.org"

ruby ">= 3.2.0"

gem "rails", "~> 8.0.3"
gem "propshaft"
gem "puma", ">= 5.0"

# Authentication and authorization
gem "devise", "~> 4.9"
gem "pundit", "~> 2.4"

gem "tzinfo-data", platforms: %i[windows jruby]

group :development, :test do
  gem "sqlite3", ">= 2.1"
  gem "debug", platforms: %i[mri windows], require: "debug/prelude"
  gem "rspec-rails", "~> 7.1"
  gem "factory_bot_rails"
end

group :test do
  gem "cucumber-rails", "~> 3.1", require: false
  gem "database_cleaner-active_record"
  gem "capybara"
  gem "simplecov", require: false
  gem "rails-controller-testing"
end

group :production do
  gem "pg", "~> 1.5"
end
