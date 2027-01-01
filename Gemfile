source 'https://rubygems.org'
ruby '3.4.4'

gem 'bootsnap'
gem 'rack-cors'
gem 'rails'

# A Ruby Web Server Built For Concurrency
gem 'puma', '~> 8.0'

# Pg is the Ruby interface to the PostgreSQL RDBMS
gem 'pg'

# A sophisticated and secure hash algorithm for
# hashing passwords.
gem 'bcrypt'

# Doorkeeper is an OAuth 2 provider for Rails and Grape.
gem 'doorkeeper'

# Simple, Fast, and Declarative Serialization Library for Ruby
gem 'blueprinter'

# Optimized JSON.
gem 'oj'

# Simple Rails app configuration
gem 'figaro'

# Responder?
gem 'responders'

# Parse emoji to strings
gem 'gemoji-parser'

# Image format and dimensions from file headers, for upload checks (no ImageMagick needed)
gem 'fastimage', '~> 2.4'
# Converts images in rake tasks run locally (events:fetch_series_images)
gem 'mini_magick'

# An awesome replacement for acts_as_nested_set and better_nested_set.
gem 'awesome_nested_set'

# Official AWS Ruby gem for Amazon Simple Storage Service (Amazon S3)
gem 'aws-sdk-s3'

# An email validator for Rails
gem 'email_validator'

# Resend is the email API for developers
gem 'resend'

# pg_search builds ActiveRecord named scopes that take advantage of PostgreSQL’s full text search
gem 'pg_search'

# A Ruby client library for Redis
gem 'redis'

# Simple, efficient background processing for Ruby
gem 'sidekiq', '~> 8.1'
# Runs the recurring jobs under :scheduler: in config/sidekiq.yml
gem 'sidekiq-scheduler', '~> 6.0'

# Pagination library
gem 'will_paginate', '~> 4.0'

# Migrate and update data alongside your database structure.
gem 'data_migrate'

# A ruby gem to allow the copying of ActiveRecord objects and their associated children, configurable with a DSL on the model
gem 'amoeba'

# Makes http fun again!
gem 'httparty'

# Verifies the ID tokens Google and Apple issue for social login
gem 'jwt', '~> 3.3'

# StringScanner provides for lexical scanning operations on a String.
gem 'strscan'

# New Relic Ruby Agent
gem 'newrelic_rpm'

# Parallel processing made simple and fast
gem 'parallel'

# The Sentry SDK for Rails
gem 'sentry-rails'
gem 'sentry-ruby'
gem 'sentry-sidekiq'
gem 'stackprof'

# Loaded in all environments: the granblue parsers call `ap` in debug/error
# branches that run via rake tasks and Sidekiq jobs in production.
gem 'amazing_print'

group :doc do
  gem 'apipie-rails'
  gem 'sdoc'
end

group :development, :test do
  gem 'brakeman', require: false
  gem 'bundler-audit', require: false
  gem 'dotenv-rails'
  gem 'prosopite'
  gem 'pry'
  gem 'rspec_junit_formatter'
  gem 'rspec-rails'
end

group :development do
  gem 'listen'
  gem 'pg_query'
  gem 'solargraph'
  gem 'spring'
  gem 'spring-commands-rspec'
end

group :tools do
  gem 'rubocop'
  gem 'rubocop-factory_bot'
  gem 'rubocop-performance'
  gem 'rubocop-rails'
  gem 'rubocop-rspec'
  gem 'rubocop-rspec_rails'
  gem 'squasher', '>= 0.6.0'
end

group :test do
  gem 'api_matchers'
  gem 'byebug'
  gem 'database_cleaner'
  gem 'factory_bot_rails'
  gem 'faker'
  gem 'rspec'
  gem 'shoulda-matchers'
  gem 'simplecov', require: false
  gem 'webmock', require: false
end

gem "rack-attack", "~> 6.8"

# Listed so the patched version is used and audited. Without it the app loads
# the older copy that comes with Ruby.
gem 'psych', '>= 5.5.4'
