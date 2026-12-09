# Shared SimpleCov config for RSpec and Cucumber. Results from both suites are
# merged into coverage/index.html (the last suite to run reports the combined number).
SimpleCov.start "rails" do
  enable_coverage :branch
  add_filter "/spec/"
  add_filter "/features/"
  add_filter "/config/"
  add_filter "/db/"
  add_group "Policies", "app/policies"
  merge_timeout 3600
end
