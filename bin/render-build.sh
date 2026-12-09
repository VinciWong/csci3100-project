#!/usr/bin/env bash
# Build script used by Render (see render.yaml)
set -o errexit

bundle install
bundle exec rails assets:precompile
bundle exec rails assets:clean
bundle exec rails db:migrate
# Seeding is idempotent (find_or_create_by!), so it is safe on every deploy.
bundle exec rails db:seed
