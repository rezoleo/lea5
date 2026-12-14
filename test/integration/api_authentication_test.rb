# frozen_string_literal: true

require 'test_helper'

class ApiAuthenticationTest < ActionDispatch::IntegrationTest
  test 'every API route requires an API key' do
    api_routes = Rails.application.routes.routes.select { |route| route.path.spec.to_s.start_with?('/api/') }

    assert_not_empty api_routes

    api_routes.each do |route|
      controller = "#{route.defaults[:controller].camelize}Controller".constantize
      next unless controller.action_methods.include?(route.defaults[:action])

      path = route.format(route.required_parts.index_with('x'))
      process(route.verb.downcase.to_sym, path)

      assert_response :unauthorized, "#{route.verb} #{path}"
    end
  end

  test 'every API controller inherits from ApiApplicationController' do
    api_controllers = Rails.application.routes.routes
                           .select { |route| route.path.spec.to_s.start_with?('/api/') }
                           .map { |route| route.defaults[:controller] }.uniq

    assert_not_empty api_controllers
    api_controllers.each do |path|
      assert_operator "#{path.camelize}Controller".constantize, :<, Api::ApiApplicationController, path
    end
  end
end
