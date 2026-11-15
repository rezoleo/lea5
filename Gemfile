# frozen_string_literal: true

source 'https://rubygems.org'

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem 'rails', '~> 8.1.4.1'

# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem 'propshaft', '~> 1.3'

# Tailwind CSS, bundled as a standalone binary (no Node) [https://github.com/rails/tailwindcss-rails]
gem 'tailwindcss-rails', '~> 4.7'

# Use postgresql as the database for Active Record
gem 'pg', '~> 1.6'

# Use the Puma web server [https://github.com/puma/puma]
gem 'puma', '~> 8.0'

# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem 'importmap-rails', '~> 2.2'

# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem 'turbo-rails', '~> 2.0'

# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem 'stimulus-rails', '~> 1.3'

# Build JSON APIs with ease [https://github.com/rails/jbuilder]
gem 'jbuilder', '~> 2.13'

# Use Kredis to get higher-level data types in Redis [https://github.com/rails/kredis]
# gem "kredis"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
# gem "bcrypt", "~> 3.1.7"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem 'tzinfo-data', platforms: [:windows, :jruby]

# Reduces boot times through caching; required in config/boot.rb
gem 'bootsnap', require: false

gem 'ipaddress', '~> 0.8.3'

gem 'omniauth', '~> 2.1'
gem 'omniauth_openid_connect', '~> 0.8.0'
gem 'omniauth-rails_csrf_protection', '~> 2.0'

gem 'cancancan', '~> 3.6'

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
# gem "image_processing", "~> 1.2"

# Generate pdf files [https://github.com/gettalong/hexapdf]
gem 'hexapdf', '~> 1.4.0'

# Money management [https://github.com/RubyMoney/money-rails]
gem 'money-rails', '~> 3.0'

# Pagination [https://github.com/ddnexus/pagy]
gem 'pagy', '~> 43.6'

# Accounting management
gem 'chartkick', '~> 5.2'
gem 'csv', '~> 3.3'

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem 'debug', platforms: [:mri, :windows], require: 'debug/prelude'

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem 'brakeman', '~> 8.1', require: false
end

group :development do
  gem 'overcommit', '~> 0.68'

  # Add speed badges [https://github.com/MiniProfiler/rack-mini-profiler]
  gem 'rack-mini-profiler', '~> 4.0'

  gem 'rubocop', '~> 1.79'
  gem 'rubocop-capybara', '~> 2.22'
  gem 'rubocop-i18n', '~> 3.2'
  gem 'rubocop-minitest', '~> 0.38'
  gem 'rubocop-performance', '~> 1.25'
  gem 'rubocop-rails', '~> 2.32'
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem 'web-console', '~> 4.2'
end

group :test do
  # Use system testing [https://guides.rubyonrails.org/testing.html#system-testing]
  # Chrome 158 fix (https://github.com/teamcapybara/capybara/pull/2868), back to '~> 3.41' once released
  gem 'capybara', github: 'teamcapybara/capybara', ref: '2171fc39b83c8711bd7d9db84785e729f4c5f466'
  gem 'guard', '~> 2.19'
  gem 'guard-minitest', '~> 2.4'
  gem 'minitest', '~> 5.25'
  gem 'minitest-reporters', '~> 1.7'
  gem 'rails-controller-testing', '~> 1.0'
  gem 'selenium-webdriver'
  gem 'simplecov', '~> 0.22.0', require: false
  gem 'simplecov-cobertura', '~> 3.2', require: false
  gem 'webmock', '~> 3.23'
end
