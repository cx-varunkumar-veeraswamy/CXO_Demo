require 'minitest/autorun'
require 'rack'
require_relative 'app'

# Verifies that /eval no longer evaluates user-supplied code.
class EvalRouteTest < Minitest::Test
  def request_for(query)
    Rack::MockRequest.new(Sinatra::Application).get("/eval?c=#{Rack::Utils.escape(query)}")
  end

  def test_allowed_operation_version
    res = request_for("version")
    assert_equal 200, res.status
    assert_equal RUBY_VERSION, res.body
  end

  def test_allowed_operation_time
    res = request_for("time")
    assert_equal 200, res.status
    refute_empty res.body
  end

  def test_arbitrary_code_is_not_executed
    marker = "/tmp/eval_route_test_marker_#{Process.pid}"
    File.delete(marker) if File.exist?(marker)
    res = request_for("File.write('#{marker}', 'pwned')")
    assert_equal 400, res.status
    refute File.exist?(marker), "user-supplied code must not be evaluated"
  end

  def test_arithmetic_expression_is_not_evaluated
    res = request_for("1+1")
    assert_equal 400, res.status
    refute_equal "2", res.body
  end

  def test_missing_parameter_rejected
    res = Rack::MockRequest.new(Sinatra::Application).get("/eval")
    assert_equal 400, res.status
  end
end
